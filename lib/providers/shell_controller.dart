import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:launch_r/models/launcher_models.dart';
import 'package:launch_r/theme/motion.dart';

/// Which folder is open, and where its icon was (for the zoom animation).
class OpenFolder {
  final Zone zone;
  final String fid;

  final Rect? from;
  const OpenFolder(this.zone, this.fid, {this.from});
}

/// Temporary UI state: drawer, open folder, menu, widget resize and drag-and-drop.
class ShellController extends ChangeNotifier {
  ShellController({required TickerProvider vsync})
    : drawer = AnimationController(vsync: vsync);

  final AnimationController drawer;

  int lastDrawerPage = 0;

  void _syncDrawerDurations() {
    drawer.duration = Motion.slow;
    drawer.reverseDuration = Motion.drawerClose;
  }

  final ValueNotifier<int> searchRequest = ValueNotifier<int>(0);

  void requestSearch() => searchRequest.value++;

  OpenFolder? folder;
  bool renameRequested = false;
  DragData? drag;

  final ValueNotifier<Offset?> widgetDragPos = ValueNotifier<Offset?>(null);

  final ValueNotifier<Offset?> dragPos = ValueNotifier<Offset?>(null);

  /// True once a drag that started in a folder moves outside it.
  bool leftFolder = false;

  /// True when a folder was opened by hovering over it during a drag.
  bool folderPeek = false;

  Rect? _peekOrigin;
  bool _peekEntered = false;
  Timer? _peekStray;

  /// True once a drawer drag has closed the drawer to drop on home.
  bool dragToHome = false;

  bool inHomeBand = false;

  double homeBandTop = double.infinity;

  Timer? _dwell;

  bool menuOpen = false;

  int? resizingWid;

  bool get isResizing => resizingWid != null;

  void startResize(int wid) {
    if (resizingWid == wid) return;
    resizingWid = wid;
    notifyListeners();
  }

  void endResize() {
    if (resizingWid == null) return;
    resizingWid = null;
    notifyListeners();
  }

  /// Height of the bottom zone that sends a drawer drag to home.
  static double bandHeight(double navBottom) => math.max(56, navBottom + 40);

  final GlobalKey folderPanelKey = GlobalKey();

  bool get drawerOpen => drawer.value > 0.5;

  void openDrawer() {
    _syncDrawerDurations();
    unawaited(drawer.animateTo(1, curve: Motion.standard));
  }

  /// Opens the drawer, then focuses the search box.
  void openDrawerWithSearch() {
    if (drawer.value >= 0.99) {
      requestSearch();
      return;
    }
    _syncDrawerDurations();
    unawaited(
      drawer.animateTo(1, curve: Motion.standard).whenComplete(() {
        if (drawer.value >= 0.99) requestSearch();
      }),
    );
  }

  void closeDrawer() {
    FocusManager.instance.primaryFocus?.unfocus();
    _syncDrawerDurations();
    unawaited(drawer.animateBack(0, curve: Motion.exit));
  }

  void openMenu() {
    if (menuOpen) return;
    menuOpen = true;
    notifyListeners();
  }

  void closeMenu() {
    if (!menuOpen) return;
    menuOpen = false;
    notifyListeners();
  }

  bool folderClosing = false;

  /// "peek" means opened by hovering a dragged item over the folder.
  void openFolder(
    Zone zone,
    String fid, {
    bool rename = false,
    Rect? from,
    bool peek = false,
  }) {
    FocusManager.instance.primaryFocus?.unfocus();
    folder = OpenFolder(zone, fid, from: from);
    folderClosing = false;
    renameRequested = rename;
    _resetPeek();
    folderPeek = peek;
    _peekOrigin = peek ? from : null;
    unawaited(
      peek ? HapticFeedback.mediumImpact() : HapticFeedback.selectionClick(),
    );
    notifyListeners();
  }

  void _resetPeek() {
    folderPeek = false;
    _peekOrigin = null;
    _peekEntered = false;
    _peekStray?.cancel();
    _peekStray = null;
  }

  /// Starts the close animation; finishCloseFolder() clears the state afterwards.
  void closeFolder() {
    if (folder == null || folderClosing) return;
    folderClosing = true;
    unawaited(HapticFeedback.selectionClick());
    notifyListeners();
  }

  void finishCloseFolder() {
    if (folder == null) return;
    folder = null;
    folderClosing = false;
    renameRequested = false;
    _resetPeek();
    if (drag == null) leftFolder = false;
    notifyListeners();
  }

  String? _droppedSlot;
  String? _droppedItem;
  DateTime _droppedAt = DateTime.fromMillisecondsSinceEpoch(0);

  void markDropped(String? slot, String itemId) {
    _droppedSlot = slot;
    _droppedItem = itemId;
    _droppedAt = DateTime.now();
  }

  /// Tells a newly built cell that it was just dropped on, so it can animate.
  bool takeDropped(String? slot, String itemId) {
    final hit =
        (slot != null && _droppedSlot == slot) || _droppedItem == itemId;
    if (!hit) return false;
    _droppedSlot = null;
    _droppedItem = null;
    return DateTime.now().difference(_droppedAt) <
        const Duration(milliseconds: 800);
  }

  void dragStart(DragData d) {
    drag = d;
    resizingWid = null;
    leftFolder = false;
    dragToHome = false;
    widgetDragPos.value = null;
    dragPos.value = null;
    _setInBand(false, notify: false);
    notifyListeners();
  }

  /// Tracks a drag: leaving a folder, or nearing the bottom to move to home.
  void dragMove(DragData d, Offset pos) {
    dragPos.value = pos;
    if (d.item is WidgetItem) widgetDragPos.value = pos;
    _trackFolderExit(d, pos);
    _trackHomeBand(d, pos);
  }

  /// Closes a peeked folder when the drag leaves it, or never reaches it.
  void _trackPeekExit(Offset pos) {
    if (!folderPeek || folder == null || folderClosing) return;
    final box = folderPanelKey.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.attached) return;
    final panel = (box.localToGlobal(Offset.zero) & box.size).inflate(8);
    if (panel.contains(pos)) {
      _peekEntered = true;
      _peekStray?.cancel();
      _peekStray = null;
      return;
    }
    if (_peekEntered) {
      closeFolder();
      return;
    }
    final origin = _peekOrigin;
    if (origin != null && origin.inflate(24).contains(pos)) {
      _peekStray?.cancel();
      _peekStray = null;
    } else {
      _peekStray ??= Timer(const Duration(milliseconds: 700), () {
        _peekStray = null;
        if (folderPeek && !_peekEntered) closeFolder();
      });
    }
  }

  void _trackFolderExit(DragData d, Offset pos) {
    if (folderPeek) {
      _trackPeekExit(pos);
      return;
    }
    if (d.fromFolder == null || leftFolder) return;
    final box = folderPanelKey.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.attached) return;
    final rect = box.localToGlobal(Offset.zero) & box.size;
    if (!rect.contains(pos)) {
      leftFolder = true;
      notifyListeners();
    }
  }

  void _trackHomeBand(DragData d, Offset pos) {
    if (d.zone != Zone.drawer || dragToHome) return;
    final eligible = d.fromFolder == null || leftFolder;
    _setInBand(eligible && pos.dy >= homeBandTop);
  }

  /// Staying in the bottom zone for 350 ms switches to home.
  void _setInBand(bool v, {bool notify = true}) {
    if (v == inHomeBand) return;
    inHomeBand = v;
    _dwell?.cancel();
    _dwell = v ? Timer(const Duration(milliseconds: 350), enterHomeDrop) : null;
    if (notify) notifyListeners();
  }

  /// Closes the drawer mid-drag so the item can be placed on the home screen.
  void enterHomeDrop() {
    final d = drag;
    if (d == null || d.zone != Zone.drawer || dragToHome) return;
    _dwell?.cancel();
    _dwell = null;
    inHomeBand = false;
    dragToHome = true;
    unawaited(HapticFeedback.selectionClick());
    FocusManager.instance.primaryFocus?.unfocus();
    unawaited(
      drawer.animateBack(0, duration: Motion.base, curve: Motion.standard),
    );
    notifyListeners();
  }

  /// Resets all drag state.
  void dragEnd() {
    final wasOut = leftFolder;
    _dwell?.cancel();
    _dwell = null;
    inHomeBand = false;
    dragToHome = false;
    drag = null;
    widgetDragPos.value = null;
    dragPos.value = null;
    leftFolder = false;
    _peekStray?.cancel();
    _peekStray = null;
    folderPeek = false;
    _peekOrigin = null;
    _peekEntered = false;
    if (wasOut) {
      folder = null;
      folderClosing = false;
      renameRequested = false;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _dwell?.cancel();
    _peekStray?.cancel();
    widgetDragPos.dispose();
    dragPos.dispose();
    searchRequest.dispose();
    drawer.dispose();
    super.dispose();
  }
}
