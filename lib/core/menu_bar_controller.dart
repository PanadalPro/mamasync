import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:tray_manager/tray_manager.dart';
import 'package:window_manager/window_manager.dart';

/// Drives the menu bar icon (macOS) / system tray icon (Windows).
///
/// MamaSync has no Dock/taskbar presence and starts with no visible window.
/// The settings window only appears when the user clicks the icon, and
/// closing that window hides it instead of quitting the app. The same Dart
/// code implements this behavior on both platforms.
class MenuBarController with TrayListener, WindowListener {
  MenuBarController({this.onQuit});

  static const _quitMenuItemKey = 'quit';

  /// Called right before the app terminates, so callers can flush
  /// in-flight work (e.g. a debounced workspace commit) before it's cut off.
  final Future<void> Function()? onQuit;

  Future<void> initialize() async {
    await windowManager.ensureInitialized();
    await windowManager.waitUntilReadyToShow(
      const WindowOptions(
        size: Size(900, 600),
        center: true,
        skipTaskbar: true,
      ),
      () => windowManager.hide(),
    );
    await windowManager.setPreventClose(true);
    windowManager.addListener(this);

    // On macOS the icon is a black-on-transparent template image: with
    // isTemplate, AppKit auto-tints it for light/dark menu bars and the
    // pressed state. Windows has no such mechanism, so its .ico is the
    // full-color app icon instead, which stays visible on any taskbar theme.
    //
    // iconSize is the on-screen point size in the menu bar, independent of
    // the source image's own resolution/padding — bumped a bit past the
    // 18pt default since this glyph has enough fine detail that it needs
    // the extra room to read clearly.
    await trayManager.setIcon(
      Platform.isWindows
          ? 'assets/tray/tray_icon.ico'
          : 'assets/tray/tray_icon.png',
      isTemplate: !Platform.isWindows,
      iconSize: 20,
    );
    await trayManager.setToolTip('MamaSync');
    await trayManager.setContextMenu(
      Menu(
        items: [MenuItem(key: _quitMenuItemKey, label: 'Quit MamaSync')],
      ),
    );
    trayManager.addListener(this);
  }

  void dispose() {
    trayManager.removeListener(this);
    windowManager.removeListener(this);
  }

  @override
  void onTrayIconMouseDown() {
    _showSettingsWindow();
  }

  @override
  void onTrayIconRightMouseDown() {
    trayManager.popUpContextMenu();
  }

  @override
  void onTrayMenuItemClick(MenuItem menuItem) {
    if (menuItem.key == _quitMenuItemKey) {
      _quit();
    }
  }

  Future<void> _quit() async {
    await onQuit?.call();
    exit(0);
  }

  @override
  void onWindowClose() {
    windowManager.hide();
  }

  Future<void> _showSettingsWindow() async {
    await windowManager.show();
    await windowManager.focus();
  }
}
