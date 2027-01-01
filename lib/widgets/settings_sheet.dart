import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:launch_r/models/custom_style.dart';
import 'package:launch_r/models/gesture_models.dart';
import 'package:launch_r/models/launcher_models.dart';
import 'package:launch_r/models/layout_models.dart';
import 'package:launch_r/providers/launcher_model.dart';
import 'package:launch_r/providers/launcher_settings.dart';
import 'package:launch_r/services/backup_service.dart';
import 'package:launch_r/services/launch_history.dart';
import 'package:launch_r/services/launcher_channel.dart';
import 'package:launch_r/theme/icon_shapes.dart';
import 'package:launch_r/theme/launch_r_theme.dart';
import 'package:launch_r/theme/motion.dart';
import 'package:launch_r/widgets/about_sheet.dart';
import 'package:launch_r/widgets/accent_picker_sheet.dart';
import 'package:launch_r/widgets/custom_style_sheets.dart';
import 'package:launch_r/widgets/drawer_preview.dart';
import 'package:launch_r/widgets/drawer_view.dart';
import 'package:launch_r/widgets/font_sheet.dart';
import 'package:launch_r/widgets/gesture_sheets.dart';
import 'package:launch_r/widgets/app_icon.dart';
import 'package:launch_r/widgets/hold_animator.dart';
import 'package:launch_r/widgets/home_preview.dart';
import 'package:launch_r/widgets/icon_pack_sheet.dart';
import 'package:launch_r/widgets/launch_r_sheet.dart';
import 'package:launch_r/widgets/tag_manager_sheet.dart';

/// Opens the main settings sheet.
void showLaunchRSettings(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    sheetAnimationStyle: Motion.routeStyle,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _SettingsSheet(),
  );
}

/// Opens the drawer settings page.
void showLaunchRDrawerSettings(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    sheetAnimationStyle: Motion.routeStyle,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _DrawerPage(),
  );
}

Future<bool?> _openPage(BuildContext context, Widget page) {
  return showModalBottomSheet<bool>(
    context: context,
    sheetAnimationStyle: Motion.routeStyle,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => page,
  );
}

const _rowPadding = EdgeInsets.symmetric(horizontal: 24);

class _SettingsPage extends StatelessWidget {
  const _SettingsPage({
    required this.title,
    required this.children,
    this.showBack = true,
  });

  final String title;
  final List<Widget> children;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    final t = LaunchRTheme.of(context);
    final titleText = Text(
      title,
      style: TextStyle(
        color: t.drawerText,
        fontSize: 22,
        fontWeight: FontWeight.w700,
      ),
    );

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.88,
      ),
      decoration: BoxDecoration(
        color: t.menuBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SheetHandle(),
            if (showBack)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 24, 0),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Back',
                      icon: Icon(Icons.arrow_back_rounded, color: t.drawerText),
                      onPressed: () {
                        unawaited(HapticFeedback.selectionClick());
                        Navigator.of(context).pop();
                      },
                    ),
                    Expanded(child: titleText),
                  ],
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
                child: titleText,
              ),
            Flexible(
              child: SheetScrollView(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: children,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Widget _subHeader(LaunchRTheme t, String text) => Padding(
  padding: const EdgeInsets.fromLTRB(24, 12, 24, 2),
  child: Text(
    text,
    style: TextStyle(
      color: t.drawerTextMuted,
      fontWeight: FontWeight.w600,
      fontSize: 12,
      letterSpacing: 0.4,
    ),
  ),
);

Widget _hint(LaunchRTheme t, String text) => Padding(
  padding: const EdgeInsets.fromLTRB(24, 2, 24, 6),
  child: Text(
    text,
    style: TextStyle(color: t.drawerTextMuted, fontSize: 12, height: 1.35),
  ),
);

Widget _switchRow(
  LaunchRTheme t, {
  required String title,
  required String subtitle,
  required bool value,
  required ValueChanged<bool>? onChanged,
}) => SwitchListTile(
  contentPadding: _rowPadding,
  title: Text(title, style: TextStyle(color: t.drawerText)),
  subtitle: Text(subtitle, style: TextStyle(color: t.drawerTextMuted)),
  value: value,
  onChanged: onChanged == null
      ? null
      : (v) {
          unawaited(HapticFeedback.selectionClick());
          onChanged(v);
        },
);

Widget _tile(
  LaunchRTheme t, {
  required String title,
  required VoidCallback? onTap,
  IconData? icon,
  String? subtitle,
  bool chevron = false,
}) => ListTile(
  contentPadding: _rowPadding,
  leading: icon == null ? null : Icon(icon, color: t.drawerText),
  title: Text(title, style: TextStyle(color: t.drawerText)),
  subtitle: subtitle == null
      ? null
      : Text(subtitle, style: TextStyle(color: t.drawerTextMuted)),
  trailing: chevron
      ? Icon(Icons.chevron_right_rounded, color: t.drawerTextMuted)
      : null,
  onTap: onTap == null
      ? null
      : () {
          unawaited(HapticFeedback.selectionClick());
          onTap();
        },
);

/// Top-level settings menu; each section below has its own page.
class _SettingsSheet extends StatelessWidget {
  const _SettingsSheet();

  @override
  Widget build(BuildContext context) {
    final t = LaunchRTheme.of(context);
    final s = context.watch<LauncherSettings>();
    final model = context.watch<LauncherModel>();

    Widget category({
      required IconData icon,
      required String title,
      required String subtitle,
      required Future<void> Function() onTap,
    }) => ListTile(
      contentPadding: _rowPadding,
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: t.accent.withValues(alpha: 0.16),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: t.accentText, size: 22),
      ),
      title: Text(
        title,
        style: TextStyle(color: t.drawerText, fontWeight: FontWeight.w600),
      ),
      subtitle: Text(subtitle, style: TextStyle(color: t.drawerTextMuted)),
      trailing: Icon(Icons.chevron_right_rounded, color: t.drawerTextMuted),
      onTap: () {
        unawaited(HapticFeedback.selectionClick());
        unawaited(onTap());
      },
    );

    final materialYou = s.materialYou && s.dynamicAvailable;
    final grid = '${model.homeCols}×${model.homeRows}';

    return _SettingsPage(
      title: 'Launcher settings',
      showBack: false,
      children: [
        category(
          icon: Icons.color_lens_outlined,
          title: 'Appearance',
          subtitle: materialYou
              ? '${s.appearance.label} · Material You · text, folders'
              : '${s.appearance.label} · text, folders, background',
          onTap: () async {
            final navigator = Navigator.of(context);
            final closeAll = await _openPage(context, const _AppearancePage());
            if (closeAll == true && navigator.mounted) navigator.pop();
          },
        ),
        category(
          icon: Icons.space_dashboard_outlined,
          title: 'Layout',
          subtitle: 'Home $grid · labels, pages, lock',
          onTap: () => _openPage(context, const _LayoutPage()),
        ),
        category(
          icon: Icons.keyboard_double_arrow_up_rounded,
          title: 'App drawer',
          subtitle:
              '${s.drawerCols} columns · '
              '${s.showDrawerLabels ? 'labels on' : 'labels off'} · swipes',
          onTap: () => _openPage(context, const _DrawerPage()),
        ),
        category(
          icon: Icons.interests_outlined,
          title: 'Icons',
          subtitle: s.iconPack == null
              ? '${s.iconShape.fullLabel} · System default'
              : '${s.iconShape.fullLabel} · ${s.iconPackLabel ?? s.iconPack!}',
          onTap: () => _openPage(context, const _IconsPage()),
        ),
        category(
          icon: Icons.search_rounded,
          title: 'Search',
          subtitle: 'Search bar, fuzzy search, tags, hidden apps, history',
          onTap: () => _openPage(context, const _SearchPage()),
        ),
        category(
          icon: Icons.swipe_rounded,
          title: 'Gestures',
          subtitle: 'Home screen swipes and double tap',
          onTap: () => _openPage(context, const _GesturesPage()),
        ),
        category(
          icon: Icons.tune_rounded,
          title: 'System',
          subtitle: 'Wallpaper, default home app, backup & restore, animations',
          onTap: () => _openPage(context, const _SystemPage()),
        ),
        const SizedBox(height: 4),
        ListTile(
          contentPadding: _rowPadding,
          leading: SizedBox(
            width: 40,
            height: 40,
            child: Center(
              child: Icon(
                Icons.info_outline_rounded,
                color: t.drawerText,
                size: 22,
              ),
            ),
          ),
          title: Text('About', style: TextStyle(color: t.drawerText)),
          onTap: () {
            unawaited(HapticFeedback.selectionClick());
            showLaunchRAbout(context);
          },
        ),
      ],
    );
  }
}

List<Widget> _textSection(
  BuildContext context,
  LaunchRTheme t,
  LauncherSettings s,
) {
  return [
    _tile(
      t,
      icon: Icons.text_fields_rounded,
      title: 'Font',
      subtitle: s.fontLabel,
      chevron: true,
      onTap: () => showFontPicker(context),
    ),
    Padding(
      padding: _rowPadding,
      child: SizedBox(
        height: 40,
        child: Row(
          children: [
            Expanded(
              child: Text('Text size', style: TextStyle(color: t.drawerText)),
            ),
            Text(
              '${(s.textScale * 100).round()}%',
              style: TextStyle(color: t.drawerTextMuted),
            ),
            SizedBox(
              width: 40,
              child: (s.textScale - 1.0).abs() > 0.001
                  ? IconButton(
                      tooltip: 'Reset text size',
                      visualDensity: VisualDensity.compact,
                      icon: Icon(
                        Icons.restart_alt_rounded,
                        color: t.drawerTextMuted,
                      ),
                      onPressed: () {
                        unawaited(HapticFeedback.selectionClick());
                        s.setTextScale(1.0);
                      },
                    )
                  : null,
            ),
          ],
        ),
      ),
    ),
    Slider(
      value: s.textScale,
      min: LauncherSettings.minTextScale,
      max: LauncherSettings.maxTextScale,
      divisions: 9,
      activeColor: t.accent,
      label: '${(s.textScale * 100).round()}%',
      onChanged: (v) {
        HapticFeedback.selectionClick();
        unawaited(s.setTextScale(v));
      },
    ),
    _switchRow(
      t,
      title: 'Bold text',
      subtitle: 'Makes labels and menus easier to read',
      value: s.boldText,
      onChanged: s.setBoldText,
    ),
  ];
}

class _AppearancePage extends StatelessWidget {
  const _AppearancePage();

  @override
  Widget build(BuildContext context) {
    final t = LaunchRTheme.of(context);
    final s = context.watch<LauncherSettings>();
    final materialYou = s.materialYou && s.dynamicAvailable;

    return _SettingsPage(
      title: 'Appearance',
      children: [
        _subHeader(t, 'THEME'),
        RadioGroup<AppearanceMode>(
          groupValue: s.appearance,
          onChanged: (m) {
            if (m == null) return;
            HapticFeedback.selectionClick();
            unawaited(s.setAppearance(m));
          },
          child: Column(
            children: [
              for (final m in AppearanceMode.values)
                RadioListTile<AppearanceMode>(
                  value: m,
                  activeColor: t.accent,
                  fillColor: WidgetStateProperty.resolveWith(
                    (states) => states.contains(WidgetState.selected)
                        ? t.accent
                        : t.drawerTextMuted,
                  ),
                  contentPadding: _rowPadding,
                  title: Text(m.label, style: TextStyle(color: t.drawerText)),
                ),
            ],
          ),
        ),
        _subHeader(t, 'COLORS'),
        if (s.dynamicAvailable || s.materialYou)
          _switchRow(
            t,
            title: 'Material You',
            subtitle: 'Use your wallpaper accent color',
            value: s.materialYou,
            onChanged: (v) {
              unawaited(s.setMaterialYou(v));
            },
          ),
        ListTile(
          enabled: !materialYou,
          contentPadding: _rowPadding,
          leading: Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: t.accent,
              shape: BoxShape.circle,
              border: Border.all(color: t.drawerTextMuted, width: 1),
              boxShadow: [
                BoxShadow(
                  color: t.accent.withValues(alpha: 0.45),
                  blurRadius: 8,
                ),
              ],
            ),
          ),
          title: Text(
            'Accent color',
            style: TextStyle(
              color: materialYou ? t.drawerTextMuted : t.drawerText,
            ),
          ),
          subtitle: Text(
            materialYou
                ? 'Following your wallpaper'
                : s.customAccent == null
                ? 'Orange (default)'
                : '#${hexOfColor(s.customAccent!)}',
            style: TextStyle(color: t.drawerTextMuted),
          ),
          trailing: materialYou
              ? null
              : Icon(Icons.chevron_right_rounded, color: t.drawerTextMuted),
          onTap: materialYou
              ? null
              : () async {
                  unawaited(HapticFeedback.selectionClick());
                  final navigator = Navigator.of(context);
                  final changed = await showAccentPicker(context);
                  if (changed && navigator.mounted) navigator.pop(true);
                },
        ),
        _subHeader(t, 'TEXT'),
        ..._textSection(context, t, s),
        _subHeader(t, 'HOME SCREEN DISPLAY'),
        _switchRow(
          t,
          title: 'Dark home text',
          subtitle: 'For light wallpapers',
          value: s.darkHomeText,
          onChanged: s.setDarkHomeText,
        ),
        _switchRow(
          t,
          title: 'Hide status bar',
          subtitle:
              'Hide the clock, battery and signal icons on the home screen',
          value: s.hideStatusBar,
          onChanged: s.setHideStatusBar,
        ),
        _subHeader(t, 'FOLDERS'),
        _switchRow(
          t,
          title: 'Match folder popup color',
          subtitle: s.solidHomeFolders
              ? 'Home screen and app drawer folders use the open folder color'
              : 'Home folders are see-through over your wallpaper',
          value: s.solidHomeFolders,
          onChanged: s.setSolidHomeFolders,
        ),
        _switchRow(
          t,
          title: 'See-through drawer folders',
          subtitle: s.solidHomeFolders
              ? 'Turn off "Match folder popup color" to use this'
              : (s.homeLookDrawerFolders
                    ? 'App drawer folders look like home screen folders'
                    : 'App drawer folders use the folder popup color'),
          value: s.homeLookDrawerFolders && !s.solidHomeFolders,
          onChanged: s.solidHomeFolders ? null : s.setHomeLookDrawerFolders,
        ),
        _subHeader(t, 'BACKGROUND'),
        _switchRow(
          t,
          title: 'Fix black flash on app close',
          subtitle: s.ownBackground
              ? 'Using your own background instead of the system wallpaper'
              : 'Draws its own background from an image you pick instead of the system wallpaper',
          value: s.ownBackground,
          onChanged: s.setOwnBackground,
        ),
        if (s.ownBackground) ...[
          _tile(
            t,
            icon: Icons.wallpaper_rounded,
            title: 'Choose background image',
            subtitle: s.backgroundPath == null
                ? 'None selected'
                : 'Custom image',
            onTap: () async {
              final path = await LauncherChannel.instance.pickBackground();
              if (path != null) await s.setBackgroundPath(path);
            },
          ),
          if (s.backgroundPath != null)
            _tile(
              t,
              icon: Icons.delete_outline_rounded,
              title: 'Remove background image',
              onTap: () => s.setBackgroundPath(null),
            ),
        ],
      ],
    );
  }
}

class _LayoutPage extends StatelessWidget {
  const _LayoutPage();

  @override
  Widget build(BuildContext context) {
    final t = LaunchRTheme.of(context);
    final s = context.watch<LauncherSettings>();
    final model = context.watch<LauncherModel>();

    return _SettingsPage(
      title: 'Layout',
      children: [
        _subHeader(t, 'HOME GRID'),
        const _HomeGridEditor(),
        _hint(
          t,
          'Icon size and shape are in Icons. '
          'Folder colors are in Appearance.',
        ),
        _subHeader(t, 'LABELS'),
        _switchRow(
          t,
          title: 'Home screen labels',
          subtitle: 'Show app names under icons on the home screen',
          value: s.showHomeLabels,
          onChanged: s.setShowHomeLabels,
        ),
        _switchRow(
          t,
          title: 'Dock labels',
          subtitle: 'Show app names under the dock icons',
          value: s.showDockLabels,
          onChanged: s.setShowDockLabels,
        ),
        _subHeader(t, 'PAGES'),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 6, 24, 0),
          child: Text(
            'Page indicator',
            style: TextStyle(color: t.drawerText, fontSize: 16),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 4),
          child: Wrap(
            spacing: 8,
            children: [
              for (final style in PageIndicatorStyle.values)
                ChoiceChip(
                  label: Text(style.label),
                  selected: s.pageIndicator == style,
                  onSelected: (_) => s.setPageIndicator(style),
                ),
            ],
          ),
        ),
        _hint(
          t,
          'Home screen only. Tap the dots or line to jump to a page. '
          'The app drawer has its own option in App drawer.',
        ),
        _switchRow(
          t,
          title: 'Loop home screen pages',
          subtitle:
              'Home screen only: swiping past the last home page wraps '
              'around to the first. The app drawer has its own option',
          value: s.loopPages,
          onChanged: s.setLoopPages,
        ),
        _subHeader(t, 'BEHAVIOR'),
        _switchRow(
          t,
          title: 'Lock layout',
          subtitle:
              'Prevent dragging and rearranging on the home screen and '
              'in the app drawer',
          value: s.lockLayout,
          onChanged: s.setLockLayout,
        ),
        _switchRow(
          t,
          title: 'Add new apps to home',
          subtitle: model.autoAddNew
              ? 'Newly installed apps are placed on your home screen'
              : 'New apps only appear in the app drawer',
          value: model.autoAddNew,
          onChanged: model.setAutoAddNew,
        ),
      ],
    );
  }
}

class _DrawerPage extends StatelessWidget {
  const _DrawerPage();

  @override
  Widget build(BuildContext context) {
    final t = LaunchRTheme.of(context);
    final s = context.watch<LauncherSettings>();
    final model = context.watch<LauncherModel>();

    return _SettingsPage(
      title: 'App drawer',
      children: [
        _subHeader(t, 'APP DRAWER GRID'),
        const _DrawerPreviewCard(),
        _StepperRow(
          label: 'Columns',
          value: s.drawerCols,
          min: GridLimits.minDrawerCols,
          max: GridLimits.maxDrawerCols,
          onChanged: s.setDrawerCols,
        ),
        _hint(
          t,
          'Icon size and shape are in Icons. '
          'Folder colors are in Appearance.',
        ),
        _subHeader(t, 'LABELS'),
        _switchRow(
          t,
          title: 'App labels',
          subtitle: 'Show app names under icons in the app drawer',
          value: s.showDrawerLabels,
          onChanged: s.setShowDrawerLabels,
        ),
        _subHeader(t, 'PAGES'),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 6, 24, 0),
          child: Text(
            'Page indicator',
            style: TextStyle(color: t.drawerText, fontSize: 16),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 4),
          child: Wrap(
            spacing: 8,
            children: [
              for (final style in PageIndicatorStyle.values)
                ChoiceChip(
                  label: Text(style.label),
                  selected: s.drawerPageIndicator == style,
                  onSelected: (_) => s.setDrawerPageIndicator(style),
                ),
            ],
          ),
        ),
        _hint(
          t,
          'App drawer only. Doesn’t affect the home screen, which has '
          'its own option in Layout.',
        ),
        _switchRow(
          t,
          title: 'Loop app drawer pages',
          subtitle:
              'App drawer only: swiping past the last page wraps around '
              'to the first. Doesn’t affect the home screen, which has its '
              'own option in Layout',
          value: s.loopDrawerPages,
          onChanged: s.setLoopDrawerPages,
        ),
        _switchRow(
          t,
          title: 'Remember last page',
          subtitle: s.rememberDrawerPage
              ? 'The app drawer opens on the page you were last on'
              : 'The app drawer always opens on the first page',
          value: s.rememberDrawerPage,
          onChanged: s.setRememberDrawerPage,
        ),
        _subHeader(t, 'ORGANIZING'),
        _switchRow(
          t,
          title: 'Remember app positions',
          subtitle: model.drawerFree
              ? 'The app drawer keeps empty spots where you leave them'
              : 'Apps always fill in from the start',
          value: model.drawerFree,
          onChanged: model.setDrawerFree,
        ),
        if (model.drawerHasGaps)
          _tile(
            t,
            icon: Icons.auto_fix_high_rounded,
            title: 'Tidy up apps',
            subtitle: 'Close the empty spots in the app drawer',
            onTap: model.tidyDrawer,
          ),
        _subHeader(t, 'TAG BAR'),
        _switchRow(
          t,
          title: 'Tag bar',
          subtitle:
              'Show your tags as quick filters in the app drawer. '
              'Tap a tag to see only its apps',
          value: s.tagBar,
          onChanged: s.setTagBar,
        ),
        if (s.tagBar) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 6, 24, 0),
            child: Text(
              'Tag bar position',
              style: TextStyle(color: t.drawerText, fontSize: 16),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 4),
            child: Wrap(
              spacing: 8,
              children: [
                for (final pos in TagBarPosition.values)
                  ChoiceChip(
                    label: Text(pos.label),
                    selected: s.tagBarPosition == pos,
                    onSelected: (_) => s.setTagBarPosition(pos),
                  ),
              ],
            ),
          ),
          _hint(
            t,
            'Tags are created and managed in Search. The bar appears once '
            'at least one app has a tag, and hides while you search.',
          ),
        ],
        _subHeader(t, 'SWIPES'),
        _switchRow(
          t,
          title: 'Swipe up again to go home',
          subtitle:
              'Swiping up on the open app drawer closes it and returns to the home screen',
          value: s.swipeUpHome,
          onChanged: s.setSwipeUpHome,
        ),
        _switchRow(
          t,
          title: 'Swipe up again to search',
          subtitle:
              'Swiping up on the open app drawer opens the keyboard so you can search',
          value: s.swipeUpSearch,
          onChanged: s.setSwipeUpSearch,
        ),
      ],
    );
  }
}

class _DrawerPreviewCard extends StatelessWidget {
  const _DrawerPreviewCard();

  @override
  Widget build(BuildContext context) {
    final t = LaunchRTheme.of(context);
    final s = context.watch<LauncherSettings>();
    final model = context.watch<LauncherModel>();

    final device = MediaQueryData.fromView(View.of(context));
    final screen = device.size;
    final rows = drawerRowsForScreen(
      screenHeight: screen.height,
      topInset: device.padding.top,
      bottomInset: device.viewPadding.bottom,
      labels: s.showDrawerLabels,
      indicator: s.drawerPageIndicator,
    );
    final cols = s.drawerCols;
    final items = model.drawerSlots;
    final perPage = cols * rows;
    final pages = items.isEmpty ? 1 : (items.length / perPage).ceil();

    final aspect = (screen.width / screen.height).clamp(0.4, 0.6).toDouble();
    final previewH = (screen.height * 0.38).clamp(240.0, 360.0).toDouble();
    final previewW = previewH * aspect;

    final homeLook = s.homeLookDrawerFolders && !s.solidHomeFolders;
    final folderBg = homeLook
        ? (s.darkHomeText ? const Color(0x33000000) : const Color(0x59FFFFFF))
        : t.folderPanelBg;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        Center(
          child: Container(
            width: previewW + 16,
            height: previewH + 16,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF15171B),
              borderRadius: BorderRadius.circular(26),
              border: Border.all(
                color: t.drawerTextMuted.withValues(alpha: 0.5),
                width: 1.5,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: DrawerPagePreview(
                items: items,
                cols: cols,
                rows: rows,
                deviceWidth: screen.width,
                topInset: device.padding.top,
                bottomInset: device.viewPadding.bottom,
                showLabels: s.showDrawerLabels,
                iconScale: s.iconScale,
                indicator: s.drawerPageIndicator,
                showVoice: s.showVoiceButton,
                loop: s.loopDrawerPages,
                folderBg: folderBg,
                folderBase: homeLook ? null : t.popupBg,
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
          child: Center(
            child: Text(
              '$cols columns × $rows rows · '
              '$pages ${pages == 1 ? 'page' : 'pages'}',
              style: TextStyle(color: t.drawerTextMuted, fontSize: 12.5),
            ),
          ),
        ),
      ],
    );
  }
}

class _StepperRow extends StatelessWidget {
  const _StepperRow({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = LaunchRTheme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 2, 12, 2),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(color: t.drawerText, fontSize: 16),
            ),
          ),
          IconButton(
            tooltip: 'Decrease $label',
            icon: const Icon(Icons.remove_circle_outline_rounded),
            color: t.drawerText,
            disabledColor: t.drawerTextMuted.withValues(alpha: 0.4),
            onPressed: value > min
                ? () {
                    unawaited(HapticFeedback.selectionClick());
                    onChanged(value - 1);
                  }
                : null,
          ),
          SizedBox(
            width: 28,
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: t.drawerText,
                fontSize: 17,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Increase $label',
            icon: const Icon(Icons.add_circle_outline_rounded),
            color: t.drawerText,
            disabledColor: t.drawerTextMuted.withValues(alpha: 0.4),
            onPressed: value < max
                ? () {
                    unawaited(HapticFeedback.selectionClick());
                    onChanged(value + 1);
                  }
                : null,
          ),
        ],
      ),
    );
  }
}

class _HomeGridEditor extends StatefulWidget {
  const _HomeGridEditor();

  @override
  State<_HomeGridEditor> createState() => _HomeGridEditorState();
}

class _HomeGridEditorState extends State<_HomeGridEditor> {
  static const _warn = Color(0xFFFFB74D);

  late int _cols;
  late int _rows;
  @override
  void initState() {
    super.initState();
    final model = context.read<LauncherModel>();
    _cols = model.homeCols;
    _rows = model.homeRows;
  }

  void _setGrid({int? cols, int? rows}) {
    setState(() {
      _cols = cols ?? _cols;
      _rows = rows ?? _rows;
    });
  }

  String _plural(int n, String one, [String? many]) =>
      '$n ${n == 1 ? one : (many ?? '${one}s')}';

  @override
  Widget build(BuildContext context) {
    final t = LaunchRTheme.of(context);
    final model = context.watch<LauncherModel>();
    final settings = context.watch<LauncherSettings>();
    final changed = _cols != model.homeCols || _rows != model.homeRows;

    final plan = changed ? model.planHomeGrid(_cols, _rows) : null;
    final pages = plan?.pages ?? model.home;
    final dock = plan?.dock ?? model.dock;
    final marked = plan?.movedIds ?? const <String>{};
    final lost = plan?.lostWidgets.length ?? 0;
    final resized = plan?.resizedWidgets ?? 0;

    final screen = MediaQuery.sizeOf(context);
    final aspect = (screen.width / screen.height).clamp(0.4, 0.6).toDouble();
    final previewH = (screen.height * 0.38).clamp(240.0, 360.0).toDouble();
    final previewW = previewH * aspect;

    final notes = <(String, Color)>[
      if (!changed)
        (
          'Current grid: ${model.homeCols}×${model.homeRows}'
              ' · ${_plural(model.home.length, 'page')}',
          t.drawerTextMuted,
        )
      else ...[
        (
          '${_plural(model.home.length, 'page')} -> ${pages.length}',
          t.drawerTextMuted,
        ),
        if (marked.isNotEmpty)
          (
            '${_plural(marked.length, 'item')} outlined will move to another page',
            t.accentText,
          ),
        if (resized > 0)
          (
            '${_plural(resized, 'widget')} will shrink to fit',
            t.drawerTextMuted,
          ),
        if (lost > 0)
          ('${_plural(lost, 'widget')} won’t fit and will be removed', _warn),
      ],
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        Center(
          child: Container(
            width: previewW + 16,
            height: previewH + 16,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF15171B),
              borderRadius: BorderRadius.circular(26),
              border: Border.all(
                color: changed
                    ? t.accent
                    : t.drawerTextMuted.withValues(alpha: 0.5),
                width: changed ? 2 : 1.5,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(4, 8, 4, 4),
                child: HomePagesPreview(
                  pages: pages,
                  dock: dock,
                  cols: changed ? _cols : model.homeCols,
                  rows: changed ? _rows : model.homeRows,
                  highlightIds: marked,
                  highlightColor: t.accent,
                  showLabels: settings.showHomeLabels,
                  showDockLabels: settings.showDockLabels,
                  indicator: settings.pageIndicator,
                  loop: settings.loopPages,
                  defaultPage: model.defaultPage,
                  animationTag: '$changed',
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        _StepperRow(
          label: 'Columns',
          value: _cols,
          min: GridLimits.minHomeCols,
          max: GridLimits.maxHomeCols,
          onChanged: (v) => _setGrid(cols: v),
        ),
        _StepperRow(
          label: 'Rows',
          value: _rows,
          min: GridLimits.minHomeRows,
          max: GridLimits.maxHomeRows,
          onChanged: (v) => _setGrid(rows: v),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final (text, color) in notes)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: Text(
                          text,
                          style: TextStyle(
                            color: color,
                            fontSize: 12.5,
                            height: 1.35,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              FilledButton(
                onPressed: changed
                    ? () {
                        unawaited(HapticFeedback.mediumImpact());
                        model.setHomeGrid(_cols, _rows);
                      }
                    : null,
                child: const Text('Apply'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
      ],
    );
  }
}

class _IconsPage extends StatelessWidget {
  const _IconsPage();

  @override
  Widget build(BuildContext context) {
    final t = LaunchRTheme.of(context);
    final s = context.watch<LauncherSettings>();
    final model = context.watch<LauncherModel>();
    final ch = LauncherChannel.instance;

    return _SettingsPage(
      title: 'Icons',
      children: [
        _tile(
          t,
          icon: Icons.palette_outlined,
          title: 'Icon pack',
          subtitle: s.iconPack == null
              ? 'System default'
              : (s.iconPackLabel ?? s.iconPack!),
          chevron: true,
          onTap: () => showIconPackPicker(context),
        ),
        _subHeader(t, 'ICON SHAPE'),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 10, 24, 10),
          child: Wrap(
            spacing: 16,
            runSpacing: 14,
            children: [
              for (final shape in IconShape.values)
                _ShapeChoice(
                  shape: shape,
                  selected: s.iconShape == shape,
                  onTap: () {
                    // Custom opens its editor, which applies it on Save.
                    if (shape == IconShape.custom) {
                      showCustomShapeEditor(context);
                      return;
                    }
                    unawaited(s.setIconShape(shape));
                    model.applyIconShape(shape, s.customShape);
                  },
                ),
            ],
          ),
        ),
        _subHeader(t, 'HOLD ANIMATION'),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 10, 24, 10),
          child: Wrap(
            spacing: 16,
            runSpacing: 14,
            children: [
              for (final a in HoldAnimation.values)
                _HoldAnimChoice(
                  animation: a,
                  shape: s.iconShape,
                  selected: s.holdAnimation == a,
                  custom: s.customHold,
                  onTap: () {
                    if (a == HoldAnimation.custom) {
                      showCustomHoldEditor(context);
                      return;
                    }
                    unawaited(s.setHoldAnimation(a));
                  },
                ),
            ],
          ),
        ),
        Padding(
          padding: _rowPadding,
          child: SizedBox(
            height: 40,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Icon size',
                    style: TextStyle(color: t.drawerText),
                  ),
                ),
                Text(
                  '${(s.iconScale * 100).round()}%',
                  style: TextStyle(color: t.drawerTextMuted),
                ),
                SizedBox(
                  width: 40,
                  child: (s.iconScale - 1.0).abs() > 0.001
                      ? IconButton(
                          tooltip: 'Reset icon size',
                          visualDensity: VisualDensity.compact,
                          icon: Icon(
                            Icons.restart_alt_rounded,
                            color: t.drawerTextMuted,
                          ),
                          onPressed: () {
                            unawaited(HapticFeedback.selectionClick());
                            s.setIconScale(1.0);
                          },
                        )
                      : null,
                ),
              ],
            ),
          ),
        ),
        Slider(
          value: s.iconScale,
          min: LauncherSettings.minIconScale,
          max: LauncherSettings.maxIconScale,
          divisions: 9,
          activeColor: t.accent,
          label: '${(s.iconScale * 100).round()}%',
          onChanged: (v) {
            HapticFeedback.selectionClick();
            unawaited(s.setIconScale(v));
          },
        ),
        _switchRow(
          t,
          title: 'Themed icons',
          subtitle: s.themedIcons
              ? 'Icons are tinted to match your theme'
              : 'Use each app\'s own colors',
          value: s.themedIcons,
          onChanged: s.setThemedIcons,
        ),
        _switchRow(
          t,
          title: 'Icon badges',
          subtitle: model.notificationAccess
              ? 'Shows notification counts on icons'
              : 'Needs notification access',
          value: s.showBadges,
          onChanged: (v) {
            s.setShowBadges(v);
            if (v && !model.notificationAccess) {
              ch.openNotificationAccessSettings();
            }
          },
        ),
      ],
    );
  }
}

class _HiddenAppsPage extends StatelessWidget {
  const _HiddenAppsPage();

  @override
  Widget build(BuildContext context) {
    final t = LaunchRTheme.of(context);
    final model = context.watch<LauncherModel>();
    final apps = model.hiddenApps;

    return _SettingsPage(
      title: 'Hidden apps',
      children: [
        _hint(
          t,
          'Tip: start a search with "${LauncherModel.hiddenSearchPrefix}" '
          'to include hidden apps. For example, '
          '"${LauncherModel.hiddenSearchPrefix}bank" searches everything, '
          'and a lone "${LauncherModel.hiddenSearchPrefix}" lists every '
          'hidden app.',
        ),
        if (apps.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            child: Text(
              'No hidden apps. Long-press an app and choose Hide app.',
              style: TextStyle(color: t.drawerTextMuted, fontSize: 15),
            ),
          )
        else
          for (final app in apps)
            ListTile(
              contentPadding: _rowPadding,
              leading: AppIconImage(pkg: app.package, size: 40),
              title: Text(app.label, style: TextStyle(color: t.drawerText)),
              trailing: TextButton(
                style: TextButton.styleFrom(foregroundColor: t.accentText),
                onPressed: () => model.unhideApp(app.package),
                child: const Text('Unhide'),
              ),
            ),
      ],
    );
  }
}

class _SearchPage extends StatelessWidget {
  const _SearchPage();

  @override
  Widget build(BuildContext context) {
    final t = LaunchRTheme.of(context);
    final s = context.watch<LauncherSettings>();
    final model = context.watch<LauncherModel>();
    final history = context.watch<LaunchHistory>();

    return _SettingsPage(
      title: 'Search',
      children: [
        _switchRow(
          t,
          title: 'Fuzzy search',
          subtitle: s.fuzzySearch
              ? 'Finds apps despite typos and abbreviations'
              : 'Only names that start with or contain your text',
          value: s.fuzzySearch,
          onChanged: s.setFuzzySearch,
        ),
        _switchRow(
          t,
          title: 'Search package names',
          subtitle: s.searchPackageNames
              ? 'Also matches an app\'s package ID, like "com.resurrect"'
              : 'Only app names and tags are searched',
          value: s.searchPackageNames,
          onChanged: s.setSearchPackageNames,
        ),
        _tile(
          t,
          icon: Icons.sell_outlined,
          title: 'Tags',
          subtitle: model.tagCounts.isEmpty
              ? 'None yet'
              : '${model.tagCounts.length} '
                    '${model.tagCounts.length == 1 ? 'tag' : 'tags'}',
          chevron: true,
          onTap: () => showTagManager(context),
        ),
        _subHeader(t, 'SEARCH BAR'),
        _switchRow(
          t,
          title: 'Search on open',
          subtitle: 'Opens the keyboard when the app drawer opens',
          value: s.drawerAutoSearch,
          onChanged: s.setDrawerAutoSearch,
        ),
        _switchRow(
          t,
          title: 'Suggestions & recent searches',
          subtitle: s.drawerSuggestions
              ? 'Shows your usual apps and past searches when you tap the search bar'
              : 'Search bar stays empty until you type',
          value: s.drawerSuggestions,
          onChanged: s.setDrawerSuggestions,
        ),
        _switchRow(
          t,
          title: 'Voice search button',
          subtitle: 'Shows a mic in the search bar',
          value: s.showVoiceButton,
          onChanged: s.setShowVoiceButton,
        ),
        _switchRow(
          t,
          title: 'Clear button',
          subtitle: 'Shows an ✕ in the search bar once you type',
          value: s.showClearButton,
          onChanged: s.setShowClearButton,
        ),
        _subHeader(t, 'HIDDEN APPS'),
        _tile(
          t,
          icon: Icons.visibility_off_outlined,
          title: 'Hidden apps',
          subtitle: model.hiddenCount == 0
              ? 'None'
              : '${model.hiddenCount} hidden',
          chevron: true,
          onTap: () => _openPage(context, const _HiddenAppsPage()),
        ),
        _subHeader(t, 'HISTORY'),
        _tile(
          t,
          icon: Icons.history_rounded,
          title: 'Clear history now',
          subtitle: history.isEmpty
              ? 'Nothing to clear'
              : 'Forget recent searches and suggested apps',
          onTap: history.isEmpty ? null : () => _confirmClearHistory(context),
        ),
      ],
    );
  }

  Future<void> _confirmClearHistory(BuildContext context) async {
    final history = context.read<LaunchHistory>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear history?'),
        content: const Text(
          'This removes your recent searches and resets the apps suggested '
          'in the search bar. Your tags and settings are not affected.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (ok == true) history.clearAll();
  }
}

class _GesturesPage extends StatelessWidget {
  const _GesturesPage();

  @override
  Widget build(BuildContext context) {
    final t = LaunchRTheme.of(context);
    final s = context.watch<LauncherSettings>();

    return _SettingsPage(
      title: 'Gestures',
      children: [
        _subHeader(t, 'HOME SCREEN'),
        for (final side in GestureSide.values)
          _tile(
            t,
            icon: side == GestureSide.left
                ? Icons.arrow_back_rounded
                : Icons.arrow_forward_rounded,
            title: side.label,
            subtitle: s.gestureFor(side).summary,
            chevron: true,
            onTap: () => showGesturePicker(context, side),
          ),
        _hint(
          t,
          'Swipe left works on your last home page and swipe right on '
          'your first, when there is no page left to swipe to.',
        ),
        _switchRow(
          t,
          title: 'Double tap to lock',
          subtitle:
              'Double tap an empty spot on the home screen to turn the screen off. '
              'Needs the Launch-R accessibility service and Android 9 or newer',
          value: s.doubleTapLock,
          onChanged: (v) async {
            await s.setDoubleTapLock(v);
            if (!v) return;
            final ok = await LauncherChannel.instance.hasRecentsAccess();
            if (!ok && context.mounted) {
              await explainAccessibilityAccess(
                context,
                title: 'Allow double tap to lock',
                doWhat: 'lock the screen',
                usedFor: 'lock your screen',
              );
            }
          },
        ),
        Padding(
          padding: _rowPadding,
          child: SizedBox(
            height: 40,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Gesture sensitivity',
                    style: TextStyle(color: t.drawerText),
                  ),
                ),
                Text(
                  '${(s.gestureSensitivity * 100).round()}%',
                  style: TextStyle(color: t.drawerTextMuted),
                ),
                SizedBox(
                  width: 40,
                  child: (s.gestureSensitivity - 1.0).abs() > 0.001
                      ? IconButton(
                          tooltip: 'Reset sensitivity',
                          visualDensity: VisualDensity.compact,
                          icon: Icon(
                            Icons.restart_alt_rounded,
                            color: t.drawerTextMuted,
                          ),
                          onPressed: () {
                            unawaited(HapticFeedback.selectionClick());
                            s.setGestureSensitivity(1.0);
                          },
                        )
                      : null,
                ),
              ],
            ),
          ),
        ),
        Slider(
          value: s.gestureSensitivity,
          min: LauncherSettings.minGestureSensitivity,
          max: LauncherSettings.maxGestureSensitivity,
          divisions: 10,
          activeColor: t.accent,
          label: '${(s.gestureSensitivity * 100).round()}%',
          onChanged: (v) {
            HapticFeedback.selectionClick();
            unawaited(s.setGestureSensitivity(v));
          },
        ),
        _hint(
          t,
          'Higher means a shorter, lighter swipe triggers the gesture. '
          'Lower means you need to swipe further or faster.',
        ),
        _subHeader(t, 'APP DRAWER'),
        _tile(
          t,
          icon: Icons.swipe_vertical_rounded,
          title: 'Swipes in the app drawer',
          subtitle: s.swipeUpHome
              ? 'Swipe up again goes home'
              : s.swipeUpSearch
              ? 'Swipe up again opens search'
              : 'Off',
          chevron: true,
          onTap: () => _openPage(context, const _DrawerPage()),
        ),
      ],
    );
  }
}

class _SystemPage extends StatelessWidget {
  const _SystemPage();

  @override
  Widget build(BuildContext context) {
    final t = LaunchRTheme.of(context);
    final s = context.watch<LauncherSettings>();
    final ch = LauncherChannel.instance;

    return _SettingsPage(
      title: 'System',
      children: [
        _tile(
          t,
          icon: Icons.wallpaper_rounded,
          title: 'Change wallpaper',
          onTap: ch.openWallpaperPicker,
        ),
        _tile(
          t,
          icon: Icons.home_rounded,
          title: 'Default home app',
          onTap: ch.openHomeSettings,
        ),
        _subHeader(t, 'BACKUP & RESTORE'),
        const _BackupSection(),
        _subHeader(t, 'PERFORMANCE'),
        _switchRow(
          t,
          title: 'Reduce animations',
          subtitle:
              'Skip transitions and the folder blur. Helps on slower devices',
          value: s.reduceAnimations,
          onChanged: s.setReduceAnimations,
        ),
        _switchRow(
          t,
          title: 'Legacy renderer',
          subtitle:
              'Turns off Flutter’s Impeller renderer. Try this if animations '
              'stutter, especially with widgets. Needs a restart',
          value: s.legacyRenderer,
          onChanged: (v) {
            unawaited(s.setLegacyRenderer(v));
            final messenger = ScaffoldMessenger.of(context);
            messenger
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(
                  content: const Text('Restart Launch-R to apply this'),
                  action: SnackBarAction(
                    label: 'Restart',
                    onPressed: () => unawaited(ch.restartApp()),
                  ),
                ),
              );
          },
        ),
      ],
    );
  }
}

class _BackupSection extends StatefulWidget {
  const _BackupSection();

  @override
  State<_BackupSection> createState() => _BackupSectionState();
}

class _BackupSectionState extends State<_BackupSection> {
  bool _busy = false;

  String _date(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${d.year}-${two(d.month)}-${two(d.day)}';
  }

  Future<void> _backUp() async {
    if (_busy) return;
    final model = context.read<LauncherModel>();
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    String? message;
    try {
      final json = await BackupService.create(model: model);
      final saved = await LauncherChannel.instance.saveBackup(
        BackupService.suggestedFileName(),
        json,
      );
      if (saved) message = 'Backup saved';
    } on PlatformException {
      message = 'Couldn’t save the backup file';
    } catch (_) {
      message = 'Couldn’t create the backup';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (message != null) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _restore() async {
    if (_busy) return;
    final settings = context.read<LauncherSettings>();
    final model = context.read<LauncherModel>();
    final history = context.read<LaunchHistory>();
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    String? message;
    try {
      final raw = await LauncherChannel.instance.pickBackup();
      if (raw == null) return;
      final backup = BackupService.parse(raw);
      if (!mounted) return;
      final ok = await _confirmRestore(backup);
      if (ok != true) return;
      await BackupService.restore(
        backup,
        settings: settings,
        model: model,
        history: history,
      );
      message = 'Backup restored';
    } on BackupException catch (e) {
      message = e.message;
    } on PlatformException {
      message = 'Couldn’t read that file';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  Future<bool?> _confirmRestore(LauncherBackup backup) {
    final date = backup.created;
    final version = backup.appVersion;
    final origin = [
      if (date != null) _date(date),
      if (version != null) 'v$version',
    ].join(' · ');
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Restore this backup?'),
        content: Text(
          '${origin.isEmpty ? '' : 'Backup from $origin.\n\n'}'
          'This replaces your current settings, home screen, dock, folders, '
          'tags and history with the ones in the file. Widgets aren’t '
          'included and will need to be added again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Restore'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = LaunchRTheme.of(context);
    return Column(
      children: [
        _tile(
          t,
          icon: Icons.upload_file_rounded,
          title: 'Back up settings',
          subtitle: 'Save your settings and layout to a file',
          onTap: _busy ? null : _backUp,
        ),
        _tile(
          t,
          icon: Icons.settings_backup_restore_rounded,
          title: 'Restore from backup',
          subtitle: 'Load a file made by Launch-R',
          onTap: _busy ? null : _restore,
        ),
        _hint(
          t,
          'Backups include settings, home screen and dock layout, folders, '
          'tags, hidden apps and history. Widgets, pinned shortcuts, your '
          'custom font and your background image are not included.',
        ),
      ],
    );
  }
}

class _ShapeChoice extends StatelessWidget {
  const _ShapeChoice({
    required this.shape,
    required this.selected,
    required this.onTap,
  });

  final IconShape shape;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = LaunchRTheme.of(context);
    return Semantics(
      button: true,
      selected: selected,
      label: shape == IconShape.system
          ? 'System icon shape'
          : '${shape.label} icons',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          unawaited(HapticFeedback.selectionClick());
          onTap();
        },
        child: SizedBox(
          width: 56,
          child: Column(
            children: [
              SizedBox(
                width: 48,
                height: 48,
                child: ClipPath(
                  clipper: IconShapeClipper(shape),
                  child: ColoredBox(
                    color: selected ? t.accent : t.folderBgDrawer,
                    child: selected
                        ? Icon(Icons.check_rounded, color: t.onAccent, size: 22)
                        : null,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                shape.label,
                maxLines: 1,
                style: TextStyle(
                  color: selected ? t.drawerText : t.drawerTextMuted,
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HoldAnimChoice extends StatelessWidget {
  const _HoldAnimChoice({
    required this.animation,
    required this.shape,
    required this.custom,
    required this.selected,
    required this.onTap,
  });

  final HoldAnimation animation;
  final IconShape shape;
  final CustomHold custom;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = LaunchRTheme.of(context);
    return Semantics(
      button: true,
      selected: selected,
      label: '${animation.label} hold animation',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          unawaited(HapticFeedback.selectionClick());
          onTap();
        },
        child: SizedBox(
          width: 56,
          child: Column(
            children: [
              SizedBox(
                width: 56,
                height: 56,
                child: Center(
                  child: HoldAnimator(
                    style: animation,
                    custom: custom,
                    intensity: 0.8,
                    child: SizedBox(
                      width: 44,
                      height: 44,
                      child: ClipPath(
                        clipper: IconShapeClipper(shape),
                        child: ColoredBox(
                          color: selected ? t.accent : t.folderBgDrawer,
                          child: selected
                              ? Icon(
                                  Icons.check_rounded,
                                  color: t.onAccent,
                                  size: 20,
                                )
                              : null,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                animation.label,
                maxLines: 1,
                style: TextStyle(
                  color: selected ? t.drawerText : t.drawerTextMuted,
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
