import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:launch_r/models/custom_style.dart';
import 'package:launch_r/models/launcher_models.dart';
import 'package:launch_r/providers/launcher_model.dart';
import 'package:launch_r/providers/launcher_settings.dart';
import 'package:launch_r/theme/icon_shapes.dart';
import 'package:launch_r/theme/launch_r_theme.dart';
import 'package:launch_r/theme/motion.dart';
import 'package:launch_r/widgets/hold_animator.dart';
import 'package:launch_r/widgets/launch_r_sheet.dart';

void showCustomShapeEditor(BuildContext context) =>
    _show(context, const _ShapeEditor());

void showCustomHoldEditor(BuildContext context) =>
    _show(context, const _HoldEditor());

void _show(BuildContext context, Widget sheet) {
  unawaited(
    showModalBottomSheet<void>(
      context: context,
      sheetAnimationStyle: Motion.routeStyle,
      isScrollControlled: true,
      // Dragging down would fight with the sliders.
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (_) => sheet,
    ),
  );
}

/// Edits a draft. Icons are only re-rendered on Save, because that is slow.
class _ShapeEditor extends StatefulWidget {
  const _ShapeEditor();

  @override
  State<_ShapeEditor> createState() => _ShapeEditorState();
}

class _ShapeEditorState extends State<_ShapeEditor> {
  late CustomShape _draft = context.read<LauncherSettings>().customShape;

  void _save() {
    final s = context.read<LauncherSettings>();
    final model = context.read<LauncherModel>();
    unawaited(s.setCustomShape(_draft));
    unawaited(s.setIconShape(IconShape.custom));
    model.applyIconShape(IconShape.custom, _draft);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final t = LaunchRTheme.of(context);
    return LaunchRSheet(
      title: 'Custom shape',
      size: SheetSize.tall,
      scrollable: true,
      child: Column(
        children: [
          SizedBox(
            width: 96,
            height: 96,
            child: ClipPath(
              clipper: _DraftClipper(_draft),
              child: ColoredBox(color: t.accent),
            ),
          ),
          const SizedBox(height: 12),
          _slider(
            t,
            'Corners',
            _draft.sides.toDouble(),
            (v) => _draft.copyWith(sides: v.round()),
            min: 3,
            max: 12,
            divisions: 9,
          ),
          _slider(
            t,
            'Roundness',
            _draft.roundness,
            (v) => _draft.copyWith(roundness: v),
          ),
          _slider(
            t,
            'Star depth',
            _draft.depth,
            (v) => _draft.copyWith(depth: v),
            max: CustomShape.maxDepth,
          ),
          _slider(
            t,
            'Rotation',
            _draft.rotation,
            (v) => _draft.copyWith(rotation: v),
            max: 180,
            divisions: 36,
          ),
          _saveButton(t, _save),
        ],
      ),
    );
  }

  Widget _slider(
    LaunchRTheme t,
    String label,
    double value,
    CustomShape Function(double) change, {
    double min = 0,
    double max = 1,
    int? divisions,
  }) => _LabelledSlider(
    label: label,
    value: value,
    min: min,
    max: max,
    divisions: divisions,
    onChanged: (v) => setState(() => _draft = change(v)),
  );
}

class _HoldEditor extends StatefulWidget {
  const _HoldEditor();

  @override
  State<_HoldEditor> createState() => _HoldEditorState();
}

class _HoldEditorState extends State<_HoldEditor> {
  late CustomHold _draft = context.read<LauncherSettings>().customHold;

  void _save() {
    final s = context.read<LauncherSettings>();
    unawaited(s.setCustomHold(_draft));
    unawaited(s.setHoldAnimation(HoldAnimation.custom));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final t = LaunchRTheme.of(context);
    final shape = context.read<LauncherSettings>().iconShape;
    return LaunchRSheet(
      title: 'Custom animation',
      size: SheetSize.tall,
      scrollable: true,
      child: Column(
        children: [
          SizedBox(
            width: 104,
            height: 104,
            child: Center(
              child: HoldAnimator(
                style: HoldAnimation.custom,
                custom: _draft,
                child: SizedBox(
                  width: 72,
                  height: 72,
                  child: ClipPath(
                    clipper: IconShapeClipper(shape),
                    child: ColoredBox(color: t.accent),
                  ),
                ),
              ),
            ),
          ),
          if (Motion.reduced)
            Text(
              'Reduce animations is on, so the preview stays still.',
              style: TextStyle(color: t.drawerTextMuted, fontSize: 13),
            ),
          _slider('Swing', _draft.swing, (v) => _draft.copyWith(swing: v)),
          _slider('Wiggle', _draft.wiggle, (v) => _draft.copyWith(wiggle: v)),
          _slider('Pulse', _draft.pulse, (v) => _draft.copyWith(pulse: v)),
          _slider('Bounce', _draft.bounce, (v) => _draft.copyWith(bounce: v)),
          _slider('Tilt', _draft.tilt, (v) => _draft.copyWith(tilt: v)),
          // Shown as speed, so the slider runs opposite to the period.
          _LabelledSlider(
            label: 'Speed',
            value:
                (CustomHold.maxPeriodMs - _draft.periodMs) /
                (CustomHold.maxPeriodMs - CustomHold.minPeriodMs),
            onChanged: (v) => setState(() {
              const range = CustomHold.maxPeriodMs - CustomHold.minPeriodMs;
              _draft = _draft.copyWith(
                periodMs: (CustomHold.maxPeriodMs - v * range).round(),
              );
            }),
          ),
          _saveButton(t, _save),
        ],
      ),
    );
  }

  Widget _slider(
    String label,
    double value,
    CustomHold Function(double) change,
  ) => _LabelledSlider(
    label: label,
    value: value,
    onChanged: (v) => setState(() => _draft = change(v)),
  );
}

class _LabelledSlider extends StatelessWidget {
  const _LabelledSlider({
    required this.label,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 1,
    this.divisions,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final int? divisions;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = LaunchRTheme.of(context);
    return Row(
      children: [
        SizedBox(
          width: 88,
          child: Text(label, style: TextStyle(color: t.drawerText)),
        ),
        Expanded(
          child: Slider(
            value: value,
            min: min,
            max: max,
            divisions: divisions,
            activeColor: t.accent,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}

Widget _saveButton(LaunchRTheme t, VoidCallback onPressed) => Padding(
  padding: const EdgeInsets.only(top: 12),
  child: SizedBox(
    width: double.infinity,
    child: FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: t.accent,
        foregroundColor: t.onAccent,
      ),
      child: const Text('Save and use'),
    ),
  ),
);

class _DraftClipper extends CustomClipper<Path> {
  const _DraftClipper(this.shape);
  final CustomShape shape;

  @override
  Path getClip(Size size) => pathFromPoints(shape.points(), size);

  @override
  bool shouldReclip(_DraftClipper old) => old.shape != shape;
}
