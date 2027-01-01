package com.resurrect.launch_r

import android.app.Activity
import android.appwidget.AppWidgetHost
import android.appwidget.AppWidgetHostView
import android.appwidget.AppWidgetManager
import android.content.Context
import android.os.Build
import android.os.Bundle
import android.util.SizeF
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.view.ViewTreeObserver
import android.widget.TextView
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMessageCodec
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory

// Creates the native views that show widgets inside Flutter.
class LaunchRWidgetFactory(
    private val activity: Activity,
    private val host: AppWidgetHost,
    private val manager: AppWidgetManager,
    private val messenger: BinaryMessenger,
) : PlatformViewFactory(StandardMessageCodec.INSTANCE) {

    companion object {
        private const val VIEW_TYPE = "com.resurrect.launch_r/widget"
        private const val AXIS_VERTICAL = 1
        private const val AXIS_HORIZONTAL = 2

        private fun scrollAxes(v: View): Int {
            var m = 0
            if (v.canScrollVertically(-1) || v.canScrollVertically(1)) m = m or AXIS_VERTICAL
            if (v.canScrollHorizontally(-1) || v.canScrollHorizontally(1)) m = m or AXIS_HORIZONTAL
            if (v is ViewGroup) {
                var i = 0
                while (i < v.childCount && m != (AXIS_VERTICAL or AXIS_HORIZONTAL)) {
                    m = m or scrollAxes(v.getChildAt(i))
                    i++
                }
            }
            return m
        }
    }

    private fun trackScrollAxes(view: View, viewId: Int): () -> Unit {
        val channel = MethodChannel(messenger, "$VIEW_TYPE/$viewId")
        var last = -1
        channel.setMethodCallHandler { call, result ->
            if (call.method == "getScrollAxes") result.success(scrollAxes(view))
            else result.notImplemented()
        }
        val layoutListener = ViewTreeObserver.OnGlobalLayoutListener {
            val axes = scrollAxes(view)
            if (axes != last) {
                last = axes
                channel.invokeMethod("scrollAxes", axes)
            }
        }
        val attachListener = object : View.OnAttachStateChangeListener {
            override fun onViewAttachedToWindow(v: View) {
                v.viewTreeObserver.addOnGlobalLayoutListener(layoutListener)
                layoutListener.onGlobalLayout()
            }

            override fun onViewDetachedFromWindow(v: View) {
                val vto = v.viewTreeObserver
                if (vto.isAlive) vto.removeOnGlobalLayoutListener(layoutListener)
            }
        }
        view.addOnAttachStateChangeListener(attachListener)
        if (view.isAttachedToWindow) attachListener.onViewAttachedToWindow(view)

        return {
            view.removeOnAttachStateChangeListener(attachListener)
            val vto = view.viewTreeObserver
            if (vto.isAlive) vto.removeOnGlobalLayoutListener(layoutListener)
            channel.setMethodCallHandler(null)
        }
    }

    override fun create(context: Context, viewId: Int, args: Any?): PlatformView {
        val id = ((args as? Map<*, *>)?.get("id") as? Number)?.toInt() ?: -1
        val info = if (id >= 0) manager.getAppWidgetInfo(id) else null

        var cleanup: () -> Unit = {}

        val view: View = if (info == null) {
            TextView(activity).apply {
                text = "Widget unavailable"
                gravity = Gravity.CENTER
                setTextColor(0xCCFFFFFF.toInt())
                setBackgroundColor(0x33000000)
            }
        } else {
            host.createView(activity, id, info).also { hv ->
                hv.addOnLayoutChangeListener { v, l, t, r, b, oldL, oldT, oldR, oldB ->
                    val w = r - l
                    val h = b - t
                    if (w == oldR - oldL && h == oldB - oldT) return@addOnLayoutChangeListener
                    val d = v.resources.displayMetrics.density
                    val wd = (w / d).toInt()
                    val hd = (h / d).toInt()
                    val hostView = v as? AppWidgetHostView ?: return@addOnLayoutChangeListener
                    hostView.updateAppWidgetSize(Bundle(), wd, hd, wd, hd)
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                        hostView.updateAppWidgetSize(
                            Bundle(),
                            listOf(SizeF(wd.toFloat(), hd.toFloat())),
                        )
                    }
                }
                cleanup = trackScrollAxes(hv, viewId)
            }
        }

        return object : PlatformView {
            override fun getView(): View = view
            override fun dispose() {
                cleanup()
            }
        }
    }
}
