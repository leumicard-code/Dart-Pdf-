import 'package:wx_dart/wx_dart.dart';
import '../core/reader_models.dart';
import '../core/studio_themes.dart';
import 'reader_controller.dart';
import 'studio_workspace.dart';

// Mobile AppBar / Drawer command IDs
const int idFileOpen = 2001;
const int idFileCloseTab = 2002;
const int idEditFind = 2101;
const int idViewSidebar = 2201;
const int idViewScroll = 2204;
const int idViewBook = 2205;
const int idViewPaperNight = 2211;
const int idHelpAbout = 2402;
const int idThemeBase = 3000;

/// Main adaptive wxDart frame:
/// - Desktop: Uses fast hover-switching Studio MenuBar inside workspace + wxDart WxStatusBar
/// - Mobile: Uses wxDart WxAppBar + Drawer with full SafeArea
class StudioReaderFrame extends WxAdaptiveFrame {
  final ReaderController controller = ReaderController();
  late final StudioWorkspaceWindow _workspace;

  int _lastAppliedThemeIndex = -1;
  String _lastTitle = '';
  String _lastLeftStatus = '';
  String _lastRightStatus = '';

  StudioReaderFrame(WxFrame? parent, {List<String> initialPaths = const []})
      : super(parent, -1, 'Studio Reader', size: WxSize(1280, 820)) {
    if (wxTheApp.isTouch()) {
      _buildMobileMenuBarAndAppBar();
    } else {
      createStatusBar(number: 2);
    }

    final sizer = WxColumn();
    _workspace = StudioWorkspaceWindow(
      this,
      controller: controller,
      showDesktopMenuBar: !wxTheApp.isTouch(),
      onQuit: () => destroy(),
      onShowShortcuts: _showShortcutsDialog,
      onShowAbout: _showAboutDialog,
    );
    sizer.add(_workspace, proportion: 1, flag: wxEXPAND);
    setSizer(sizer);

    controller.onChromeSync = _syncChrome;
    controller.onToast = (msg) => showInfoBar(msg, duration: 2000);

    bindCloseWindowEvent((_) => destroy());
    _syncChrome();
    controller.init(initialPaths);
  }

  void _buildMobileMenuBarAndAppBar() {
    final menuBar = WxMenuBar();
    final fileMenu = WxMenu();
    fileMenu.appendItem(idFileOpen, 'Open Document...');
    fileMenu.appendItem(idFileCloseTab, 'Close Tab');
    menuBar.append(fileMenu, 'File');

    final viewMenu = WxMenu();
    viewMenu.appendItem(idViewScroll, 'PDF: Continuous Scroll');
    viewMenu.appendItem(idViewBook, 'PDF: 2-Page Book');
    viewMenu.appendItem(idViewPaperNight, 'Toggle Night Paper');
    menuBar.append(viewMenu, 'View');

    final themesMenu = WxMenu();
    for (int i = 0; i < StudioTheme.all.length; i++) {
      themesMenu.appendItem(idThemeBase + i, StudioTheme.all[i].name);
    }
    menuBar.append(themesMenu, 'Themes (${StudioTheme.all.length})');

    final helpMenu = WxMenu();
    helpMenu.appendItem(idHelpAbout, 'About Studio Reader');
    menuBar.append(helpMenu, 'Help');

    setMenuBar(menuBar);

    final appBar = createAppBar('Studio Reader');
    appBar.addTool(
      idFileOpen,
      'Open',
      WxBitmapBundle.fromMaterialIcon(
        WxMaterialIcon.folder_open,
        const WxSize(22, 22),
      ),
      shortHelp: 'Open PDF / MD / TXT',
    );
    appBar.addTool(
      idEditFind,
      'Find',
      WxBitmapBundle.fromMaterialIcon(
        WxMaterialIcon.search,
        const WxSize(22, 22),
      ),
      shortHelp: 'Search',
    );
    appBar.realize();
    setDrawerTitle('Studio Reader');
    setDrawerFromStandardMenuBar(useMenuBar: true, startMenu: 0);

    bindMenuEvent((_) => controller.pickAndOpenFiles(), idFileOpen);
    bindMenuEvent((_) => controller.closeActiveTab(), idFileCloseTab);
    bindMenuEvent((_) => controller.toggleSearchBar(force: true), idEditFind);
    bindMenuEvent(
        (_) => controller.setLayoutMode(PdfLayoutMode.continuous), idViewScroll);
    bindMenuEvent(
        (_) => controller.setLayoutMode(PdfLayoutMode.bookSpread), idViewBook);
    bindMenuEvent((_) => controller.cyclePaperMode(), idViewPaperNight);
    bindMenuEvent((_) => _showAboutDialog(), idHelpAbout);
    for (int i = 0; i < StudioTheme.all.length; i++) {
      final idx = i;
      bindMenuEvent((_) => controller.setTheme(idx), idThemeBase + i);
    }
  }

  void _showShortcutsDialog() {
    final dlg = WxMessageDialog(
      this,
      'Ctrl+O  —  Open PDF / MD / TXT\n'
      'Ctrl+W  —  Close Current Tab\n'
      'Ctrl+Tab  —  Switch Tab\n'
      'Ctrl+F  —  Find in Document\n'
      'F3 / Shift+F3  —  Next / Prev Match\n'
      'Ctrl++ / Ctrl+- / Ctrl+0  —  Zoom In / Out / Reset\n'
      'Ctrl+B  —  Toggle Thumbnails & Outline Sidebar\n'
      'PgUp / PgDn  —  Previous / Next Page\n'
      'Ctrl+Home / Ctrl+End  —  First / Last Page',
      caption: 'Keyboard Shortcuts',
    );
    dlg.showModal(null);
  }

  void _showAboutDialog() {
    final dlg = WxMessageDialog(
      this,
      'Studio Reader v1.1.0\n'
      'Built with wx_dart (WxAdaptiveFrame + WxNativeWindow) & Google PDFium (pdfrx).\n\n'
      '• Multi-tab viewer for PDF, Markdown (.md), and Plain Text (.txt)\n'
      '• 24 Studio Themes matching Studio Code Editor\n'
      '• Instant KDE-style hover menus, full-text search, thumbnails, outline & Night/Sepia paper modes',
      caption: 'About Studio Reader',
    );
    dlg.showModal(null);
  }

  /// Performance-critical: ONLY rebuild wxTheApp theme when themeIndex changes!
  void _syncChrome() {
    if (_lastAppliedThemeIndex != controller.themeIndex) {
      _lastAppliedThemeIndex = controller.themeIndex;
      final t = controller.theme;
      wxTheApp.setAppearance(t.isDark ? wxAPPEARANCE_DARK : wxAPPEARANCE_LIGHT);
      wxTheApp.setAccentColour(t.wxAccent);
    }

    final tab = controller.activeTab;
    final title =
        tab == null ? 'Studio Reader' : '${tab.fileName} — Studio Reader';
    if (title != _lastTitle) {
      _lastTitle = title;
      setTitle(title);
    }

    if (!wxTheApp.isTouch()) {
      final left = controller.statusLeftSummary();
      final right = controller.statusRightSummary();
      if (left != _lastLeftStatus) {
        _lastLeftStatus = left;
        setStatusText(left, number: 0);
      }
      if (right != _lastRightStatus) {
        _lastRightStatus = right;
        setStatusText(right, number: 1);
      }
    }
  }
}
