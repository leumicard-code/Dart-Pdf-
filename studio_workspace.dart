import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wx_dart/wx_dart.dart';
import '../core/reader_models.dart';
import '../core/studio_themes.dart';
import 'pdf_tab_view.dart';
import 'reader_controller.dart';
import 'text_markdown_view.dart';

/// Native Flutter bridge hosted directly inside wx_dart's WxAdaptiveFrame!
/// Renders the Studio Code Editor-inspired flat-card toolbar, tab strip,
/// sidebar, search bar, and Google PDFium (pdfrx) + MD + TXT viewers.
class StudioWorkspaceWindow extends WxNativeWindow {
  final ReaderController controller;
  final bool showDesktopMenuBar;
  final VoidCallback onQuit;
  final VoidCallback onShowShortcuts;
  final VoidCallback onShowAbout;

  StudioWorkspaceWindow(
    WxWindow parent, {
    required this.controller,
    required this.showDesktopMenuBar,
    required this.onQuit,
    required this.onShowShortcuts,
    required this.onShowAbout,
  }) : super(parent, -1);

  @override
  Widget buildWidget(BuildContext context) {
    return _StudioWorkspaceWidget(
      controller: controller,
      showDesktopMenuBar: showDesktopMenuBar,
      onQuit: onQuit,
      onShowShortcuts: onShowShortcuts,
      onShowAbout: onShowAbout,
    );
  }
}

class _StudioWorkspaceWidget extends StatefulWidget {
  final ReaderController controller;
  final bool showDesktopMenuBar;
  final VoidCallback onQuit;
  final VoidCallback onShowShortcuts;
  final VoidCallback onShowAbout;

  const _StudioWorkspaceWidget({
    required this.controller,
    required this.showDesktopMenuBar,
    required this.onQuit,
    required this.onShowShortcuts,
    required this.onShowAbout,
  });

  @override
  State<_StudioWorkspaceWidget> createState() => _StudioWorkspaceWidgetState();
}

class _StudioWorkspaceWidgetState extends State<_StudioWorkspaceWidget> {
  final TextEditingController _searchCtrl = TextEditingController();
  final TextEditingController _pageCtrl = TextEditingController();
  final FocusNode _searchFocus = FocusNode();

  ReaderController get ctrl => widget.controller;

  @override
  void initState() {
    super.initState();
    ctrl.addListener(_onChanged);
  }

  @override
  void dispose() {
    ctrl.removeListener(_onChanged);
    _searchCtrl.dispose();
    _pageCtrl.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _onChanged() {
    if (!mounted) return;
    final tab = ctrl.activeTab;
    if (tab != null && tab.kind == DocumentKind.pdf) {
      final pageTxt = '${tab.currentPage}';
      if (_pageCtrl.text != pageTxt) {
        _pageCtrl.text = pageTxt;
      }
    }
    setState(() {});
  }

  void _openThemePickerDialog(BuildContext context) {
    final theme = ctrl.theme;
    showDialog<void>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: theme.gutterBg,
          title: Text(
            'Studio Themes (${StudioTheme.all.length})',
            style: TextStyle(color: theme.textFg, fontWeight: FontWeight.bold),
          ),
          content: SizedBox(
            width: 420,
            height: 440,
            child: ListView.builder(
              itemCount: StudioTheme.all.length,
              itemBuilder: (context, idx) {
                final t = StudioTheme.all[idx];
                final selected = idx == ctrl.themeIndex;
                return InkWell(
                  onTap: () {
                    ctrl.setTheme(idx);
                    Navigator.pop(ctx);
                  },
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 3),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(
                      color: selected ? t.activePillBg : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: selected ? t.accent : theme.borderColor,
                        width: selected ? 1.5 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: t.bg,
                            shape: BoxShape.circle,
                            border: Border.all(color: t.accent, width: 3),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            t.name,
                            style: TextStyle(
                              color: theme.textFg,
                              fontWeight: selected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: t.isDark
                                ? Colors.black26
                                : Colors.amber.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            t.isDark ? 'Dark' : 'Light',
                            style: TextStyle(
                              fontSize: 10.5,
                              color: theme.mutedFg,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Close', style: TextStyle(color: theme.accent)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = ctrl.theme;
    final tab = ctrl.activeTab;
    final isNarrow = MediaQuery.of(context).size.width < 700;

    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.keyO, control: true):
            ctrl.pickAndOpenFiles,
        const SingleActivator(LogicalKeyboardKey.keyW, control: true):
            ctrl.closeActiveTab,
        const SingleActivator(LogicalKeyboardKey.keyF, control: true): () {
          ctrl.toggleSearchBar(force: true);
          _searchFocus.requestFocus();
        },
        const SingleActivator(LogicalKeyboardKey.f3): ctrl.nextSearchMatch,
        const SingleActivator(LogicalKeyboardKey.f3, shift: true):
            ctrl.prevSearchMatch,
        const SingleActivator(LogicalKeyboardKey.equal, control: true):
            ctrl.zoomIn,
        const SingleActivator(LogicalKeyboardKey.minus, control: true):
            ctrl.zoomOut,
        const SingleActivator(LogicalKeyboardKey.digit0, control: true):
            ctrl.resetZoom,
        const SingleActivator(LogicalKeyboardKey.keyB, control: true):
            ctrl.toggleSidebar,
        const SingleActivator(LogicalKeyboardKey.tab, control: true):
            ctrl.nextTab,
        const SingleActivator(LogicalKeyboardKey.pageDown): ctrl.nextPage,
        const SingleActivator(LogicalKeyboardKey.pageUp): ctrl.prevPage,
        const SingleActivator(LogicalKeyboardKey.home, control: true):
            ctrl.firstPage,
        const SingleActivator(LogicalKeyboardKey.end, control: true):
            ctrl.lastPage,
        const SingleActivator(LogicalKeyboardKey.escape): () {
          if (ctrl.showSearchBar) ctrl.toggleSearchBar(force: false);
        },
      },
      child: Focus(
        autofocus: true,
        child: Container(
          color: theme.bg,
          child: Column(
            children: [
              // 0. KDE-STYLE HOVER-SWITCHING DESKTOP MENU BAR (1-click + glide!)
              if (widget.showDesktopMenuBar) _buildHoverMenuBar(theme),

              // 1. STUDIO CARD TOOLBAR (Matches Studio Code Editor GTK4 screenshot!)
              _buildStudioToolbar(context, theme, tab),

              // 2. TAB BAR (PDF + MD + TXT tabs + '+' button)
              _buildTabBar(theme),

              // 3. COLLAPSIBLE INLINE SEARCH BAR
              if (ctrl.showSearchBar) _buildSearchBar(theme, tab),

              // 4. MAIN BODY: Collapsible Sidebar + Active Document Canvas
              Expanded(
                child: Row(
                  children: [
                    if (ctrl.showSidebar && !isNarrow)
                      StudioSidebar(controller: ctrl),
                    Expanded(
                      child: tab == null
                          ? _buildWelcomeScreen(theme)
                          : _buildActiveTabBody(tab),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==================== STUDIO FLAT-CARD TOOLBAR ====================

  Widget _buildStudioToolbar(
    BuildContext context,
    StudioTheme theme,
    ReaderTab? tab,
  ) {
    final isPdf = tab?.kind == DocumentKind.pdf;
    final isMd = tab?.kind == DocumentKind.markdown;
    final zoomLabel = tab == null
        ? '100%'
        : (isPdf ? '${tab.zoomPercent.round()}%' : '${tab.fontSize.round()}px');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: theme.gutterBg,
        border: Border(bottom: BorderSide(color: theme.borderColor)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _studioToolCard(
              theme: theme,
              icon: Icons.folder_open_rounded,
              label: 'Open',
              tooltip: 'Open PDF / MD / TXT (Ctrl+O)',
              onTap: ctrl.pickAndOpenFiles,
            ),
            _toolSep(theme),
            _studioToolCard(
              theme: theme,
              icon: Icons.chevron_left_rounded,
              label: 'Prev',
              tooltip: 'Previous Page (PgUp)',
              enabled: isPdf && tab!.currentPage > 1,
              onTap: ctrl.prevPage,
            ),
            if (isPdf) _pageJumpBox(theme, tab!),
            _studioToolCard(
              theme: theme,
              icon: Icons.chevron_right_rounded,
              label: 'Next',
              tooltip: 'Next Page (PgDn)',
              enabled: isPdf && tab!.totalPages > 0 && tab.currentPage < tab.totalPages,
              onTap: ctrl.nextPage,
            ),
            _toolSep(theme),
            _studioToolCard(
              theme: theme,
              icon: Icons.search_rounded,
              label: 'Find',
              tooltip: 'Find in Document (Ctrl+F)',
              active: ctrl.showSearchBar,
              onTap: () {
                ctrl.toggleSearchBar();
                if (ctrl.showSearchBar) _searchFocus.requestFocus();
              },
            ),
            _toolSep(theme),
            _studioToolCard(
              theme: theme,
              icon: Icons.zoom_out_rounded,
              label: 'Zoom -',
              tooltip: 'Zoom Out (Ctrl+-)',
              enabled: tab != null,
              onTap: ctrl.zoomOut,
            ),
            InkWell(
              onTap: tab != null ? ctrl.resetZoom : null,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 4),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: theme.cardBg,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: theme.borderColor),
                ),
                child: Text(
                  zoomLabel,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: theme.textFg,
                  ),
                ),
              ),
            ),
            _studioToolCard(
              theme: theme,
              icon: Icons.zoom_in_rounded,
              label: 'Zoom +',
              tooltip: 'Zoom In (Ctrl+=)',
              enabled: tab != null,
              onTap: ctrl.zoomIn,
            ),
            _toolSep(theme),
            if (isPdf)
              _studioToolCard(
                theme: theme,
                icon: switch (ctrl.layoutMode) {
                  PdfLayoutMode.continuous => Icons.view_agenda_outlined,
                  PdfLayoutMode.bookSpread => Icons.menu_book_rounded,
                  PdfLayoutMode.horizontal => Icons.view_carousel_outlined,
                },
                label: ctrl.layoutMode.label,
                tooltip: 'Cycle PDF Layout: Scroll / 2-Page Book / Single',
                active: ctrl.layoutMode == PdfLayoutMode.bookSpread,
                onTap: ctrl.cycleLayoutMode,
              ),
            if (isMd)
              _studioToolCard(
                theme: theme,
                icon: tab!.showRawMarkdown
                    ? Icons.visibility_outlined
                    : Icons.code_rounded,
                label: tab.showRawMarkdown ? 'Preview' : 'Source',
                tooltip: 'Toggle Rendered Markdown / Raw Source',
                active: tab.showRawMarkdown,
                onTap: ctrl.toggleRawMarkdown,
              ),
            _studioToolCard(
              theme: theme,
              icon: Icons.view_sidebar_outlined,
              label: 'Sidebar',
              tooltip: 'Toggle Thumbnails & Outline Sidebar (Ctrl+B)',
              active: ctrl.showSidebar,
              onTap: ctrl.toggleSidebar,
            ),
            if (isPdf)
              _studioToolCard(
                theme: theme,
                icon: switch (ctrl.paperMode) {
                  PaperReadingMode.normal => Icons.wb_sunny_outlined,
                  PaperReadingMode.night => Icons.dark_mode_rounded,
                  PaperReadingMode.sepia => Icons.auto_stories_rounded,
                },
                label: ctrl.paperMode == PaperReadingMode.normal
                    ? 'Paper'
                    : (ctrl.paperMode == PaperReadingMode.night
                        ? 'Night'
                        : 'Sepia'),
                tooltip: 'PDF Eye-Care Filter: Original / Night Paper / Warm Sepia',
                active: ctrl.paperMode != PaperReadingMode.normal,
                onTap: ctrl.cyclePaperMode,
              ),
            _studioToolCard(
              theme: theme,
              icon: Icons.palette_outlined,
              label: 'Theme',
              tooltip: 'Choose from 24 Studio Themes (${theme.name})',
              onTap: () => _openThemePickerDialog(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pageJumpBox(StudioTheme theme, ReaderTab tab) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: theme.cardBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: theme.borderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 36,
            height: 24,
            child: TextField(
              controller: _pageCtrl,
              textAlign: TextAlign.center,
              keyboardType: TextInputType.number,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: theme.textFg,
              ),
              decoration: const InputDecoration(
                isDense: true,
                filled: false,
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(vertical: 4),
              ),
              onSubmitted: (val) {
                final num = int.tryParse(val.trim());
                if (num != null) ctrl.goToPage(num);
              },
            ),
          ),
          Text(
            '/ ${tab.totalPages}',
            style: TextStyle(fontSize: 12, color: theme.mutedFg),
          ),
        ],
      ),
    );
  }

  Widget _studioToolCard({
    required StudioTheme theme,
    required IconData icon,
    required String label,
    required String tooltip,
    required VoidCallback onTap,
    bool enabled = true,
    bool active = false,
  }) {
    final fg = !enabled
        ? theme.mutedFg.withValues(alpha: 0.4)
        : (active ? theme.accent : theme.textFg);
    return Tooltip(
      message: tooltip,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2.5),
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(9),
          child: Container(
            constraints: const BoxConstraints(minWidth: 52),
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
            decoration: BoxDecoration(
              color: active ? theme.activePillBg : Colors.transparent,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(
                color: active ? theme.accent : Colors.transparent,
                width: 1.2,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 18, color: fg),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                    color: fg,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _toolSep(StudioTheme theme) {
    return Container(
      width: 1,
      height: 28,
      margin: const EdgeInsets.symmetric(horizontal: 6),
      color: theme.borderColor,
    );
  }

  // ==================== STUDIO TAB STRIP ====================

  Widget _buildTabBar(StudioTheme theme) {
    return Container(
      height: 36,
      width: double.infinity,
      decoration: BoxDecoration(
        color: theme.tabBarBg,
        border: Border(bottom: BorderSide(color: theme.borderColor)),
      ),
      child: Row(
        children: [
          Expanded(
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(left: 6, top: 4),
              itemCount: ctrl.tabs.length,
              itemBuilder: (context, idx) {
                final t = ctrl.tabs[idx];
                final active = idx == ctrl.activeTabIndex;
                final iconColor = t.kind == DocumentKind.pdf
                    ? Colors.redAccent
                    : (t.kind == DocumentKind.markdown
                        ? theme.accent
                        : theme.mutedFg);
                return GestureDetector(
                  onTap: () => ctrl.selectTab(idx),
                  child: Container(
                    margin: const EdgeInsets.only(right: 4),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: active ? theme.bg : Colors.transparent,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(8),
                        topRight: Radius.circular(8),
                      ),
                      border: Border(
                        top: BorderSide(
                          color: active ? theme.accent : Colors.transparent,
                          width: 2,
                        ),
                        left: BorderSide(
                          color: active ? theme.borderColor : Colors.transparent,
                        ),
                        right: BorderSide(
                          color: active ? theme.borderColor : Colors.transparent,
                        ),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          t.kind == DocumentKind.pdf
                              ? Icons.picture_as_pdf_rounded
                              : (t.kind == DocumentKind.markdown
                                  ? Icons.article_rounded
                                  : Icons.description_outlined),
                          size: 14,
                          color: iconColor,
                        ),
                        const SizedBox(width: 6),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 180),
                          child: Text(
                            t.fileName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight:
                                  active ? FontWeight.w700 : FontWeight.w500,
                              color: active ? theme.accent : theme.mutedFg,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        InkWell(
                          onTap: () => ctrl.closeTab(idx),
                          borderRadius: BorderRadius.circular(10),
                          child: Icon(
                            Icons.close_rounded,
                            size: 14,
                            color: theme.mutedFg,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          Tooltip(
            message: 'Open File in New Tab (Ctrl+O)',
            child: InkWell(
              onTap: ctrl.pickAndOpenFiles,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: Icon(Icons.add_rounded, size: 18, color: theme.textFg),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==================== INLINE SEARCH BAR ====================

  Widget _buildSearchBar(StudioTheme theme, ReaderTab? tab) {
    String matchText = '';
    if (ctrl.searchQuery.isNotEmpty && tab != null) {
      if (tab.kind == DocumentKind.pdf && tab.pdfSearcher != null) {
        final s = tab.pdfSearcher!;
        final cur = s.currentIndex != null ? s.currentIndex! + 1 : 0;
        matchText = s.isSearching
            ? 'Searching... (${s.matches.length})'
            : '$cur / ${s.matches.length}';
      } else {
        final count = ReaderHelpers.countTextMatches(
          tab.textContent,
          ctrl.searchQuery,
        );
        matchText = '$count matches';
      }
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: theme.gutterBg,
        border: Border(bottom: BorderSide(color: theme.borderColor)),
      ),
      child: Row(
        children: [
          Icon(Icons.search_rounded, size: 18, color: theme.accent),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _searchCtrl,
              focusNode: _searchFocus,
              style: TextStyle(fontSize: 13, color: theme.textFg),
              onChanged: ctrl.updateSearchQuery,
              onSubmitted: (_) => ctrl.nextSearchMatch(),
              decoration: InputDecoration(
                isDense: true,
                filled: false,
                hintText: 'Find in document (English or עברית)...',
                hintStyle: TextStyle(color: theme.mutedFg, fontSize: 13),
                border: InputBorder.none,
              ),
            ),
          ),
          if (matchText.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                matchText,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: theme.accent,
                ),
              ),
            ),
          if (tab?.kind == DocumentKind.pdf) ...[
            IconButton(
              visualDensity: VisualDensity.compact,
              icon: Icon(Icons.keyboard_arrow_up_rounded, color: theme.textFg),
              tooltip: 'Previous Match (Shift+F3)',
              onPressed: ctrl.prevSearchMatch,
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              icon: Icon(Icons.keyboard_arrow_down_rounded, color: theme.textFg),
              tooltip: 'Next Match (F3)',
              onPressed: ctrl.nextSearchMatch,
            ),
          ],
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: Icon(Icons.close_rounded, size: 18, color: theme.mutedFg),
            tooltip: 'Close Search (Esc)',
            onPressed: () {
              _searchCtrl.clear();
              ctrl.toggleSearchBar(force: false);
            },
          ),
        ],
      ),
    );
  }

  // ==================== ACTIVE TAB VIEW ====================

  Widget _buildActiveTabBody(ReaderTab tab) {
    if (tab.kind == DocumentKind.pdf) {
      return RepaintBoundary(
        child: PdfTabView(tab: tab, controller: ctrl),
      );
    }
    return TextOrMarkdownTabView(tab: tab, controller: ctrl);
  }

  // ==================== KDE-STYLE HOVER-SWITCHING MENU BAR ====================

  Widget _buildHoverMenuBar(StudioTheme theme) {
    final menuStyle = MenuStyle(
      backgroundColor: WidgetStatePropertyAll(theme.gutterBg),
      surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
      elevation: const WidgetStatePropertyAll(6),
      side: WidgetStatePropertyAll(BorderSide(color: theme.borderColor)),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: theme.gutterBg,
        border: Border(bottom: BorderSide(color: theme.borderColor)),
      ),
      child: MenuBar(
        style: MenuStyle(
          backgroundColor: const WidgetStatePropertyAll(Colors.transparent),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          elevation: const WidgetStatePropertyAll(0),
          padding: const WidgetStatePropertyAll(EdgeInsets.zero),
        ),
        children: [
          _menuGroup(theme, menuStyle, 'File', [
            _menuItem(theme, 'Open Document...', 'Ctrl+O', ctrl.pickAndOpenFiles),
            _menuItem(theme, 'Close Tab', 'Ctrl+W', ctrl.closeActiveTab),
            Divider(height: 1, color: theme.borderColor),
            _menuItem(theme, 'Quit', 'Ctrl+Q', widget.onQuit),
          ]),
          _menuGroup(theme, menuStyle, 'Edit', [
            _menuItem(theme, 'Find in Document...', 'Ctrl+F', () {
              ctrl.toggleSearchBar(force: true);
              _searchFocus.requestFocus();
            }),
            _menuItem(theme, 'Next Match', 'F3', ctrl.nextSearchMatch),
            _menuItem(theme, 'Previous Match', 'Shift+F3', ctrl.prevSearchMatch),
          ]),
          _menuGroup(theme, menuStyle, 'View', [
            _menuItem(theme, 'Toggle Sidebar', 'Ctrl+B', ctrl.toggleSidebar),
            _menuItem(theme, 'Sidebar: Page Thumbnails', '',
                () => ctrl.setSidebarTab(SidebarTab.thumbnails)),
            _menuItem(theme, 'Sidebar: Outline / Bookmarks', '',
                () => ctrl.setSidebarTab(SidebarTab.outline)),
            Divider(height: 1, color: theme.borderColor),
            _menuItem(theme, 'PDF: Continuous Scroll', '',
                () => ctrl.setLayoutMode(PdfLayoutMode.continuous)),
            _menuItem(theme, 'PDF: 2-Page Book Spread', '',
                () => ctrl.setLayoutMode(PdfLayoutMode.bookSpread)),
            _menuItem(theme, 'PDF: Horizontal Single', '',
                () => ctrl.setLayoutMode(PdfLayoutMode.horizontal)),
            Divider(height: 1, color: theme.borderColor),
            _menuItem(theme, 'PDF Paper: Original', '',
                () => ctrl.setPaperMode(PaperReadingMode.normal)),
            _menuItem(theme, 'PDF Paper: Night Dark Mode', '',
                () => ctrl.setPaperMode(PaperReadingMode.night)),
            _menuItem(theme, 'PDF Paper: Warm Sepia', '',
                () => ctrl.setPaperMode(PaperReadingMode.sepia)),
            Divider(height: 1, color: theme.borderColor),
            _menuItem(theme, 'Zoom In', 'Ctrl++', ctrl.zoomIn),
            _menuItem(theme, 'Zoom Out', 'Ctrl+-', ctrl.zoomOut),
            _menuItem(theme, 'Reset Zoom (100%)', 'Ctrl+0', ctrl.resetZoom),
            Divider(height: 1, color: theme.borderColor),
            _menuItem(theme, 'Toggle Markdown Source / Preview', '',
                ctrl.toggleRawMarkdown),
          ]),
          _menuGroup(theme, menuStyle, 'Go', [
            _menuItem(theme, 'First Page', 'Ctrl+Home', ctrl.firstPage),
            _menuItem(theme, 'Previous Page', 'PgUp', ctrl.prevPage),
            _menuItem(theme, 'Next Page', 'PgDn', ctrl.nextPage),
            _menuItem(theme, 'Last Page', 'Ctrl+End', ctrl.lastPage),
            Divider(height: 1, color: theme.borderColor),
            _menuItem(theme, 'Next Tab', 'Ctrl+Tab', ctrl.nextTab),
          ]),
          _menuGroup(
            theme,
            menuStyle,
            'Themes (${StudioTheme.all.length})',
            [
              for (int i = 0; i < StudioTheme.all.length; i++)
                MenuItemButton(
                  onPressed: () => ctrl.setTheme(i),
                  leadingIcon: Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: StudioTheme.all[i].bg,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: StudioTheme.all[i].accent,
                        width: 2.5,
                      ),
                    ),
                  ),
                  trailingIcon: i == ctrl.themeIndex
                      ? Icon(Icons.check_rounded, size: 15, color: theme.accent)
                      : Text(
                          StudioTheme.all[i].isDark ? 'Dark' : 'Light',
                          style: TextStyle(fontSize: 10.5, color: theme.mutedFg),
                        ),
                  child: Text(
                    StudioTheme.all[i].name,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: i == ctrl.themeIndex
                          ? FontWeight.w700
                          : FontWeight.w400,
                      color: theme.textFg,
                    ),
                  ),
                ),
            ],
          ),
          _menuGroup(theme, menuStyle, 'Help', [
            _menuItem(theme, 'Keyboard Shortcuts', '',
                () => _showStudioShortcutsDialog(context)),
            _menuItem(theme, 'About Studio Reader', '',
                () => _showStudioAboutDialog(context)),
          ]),
        ],
      ),
    );
  }

  SubmenuButton _menuGroup(
    StudioTheme theme,
    MenuStyle menuStyle,
    String label,
    List<Widget> items,
  ) {
    return SubmenuButton(
      menuStyle: menuStyle,
      menuChildren: items,
      style: ButtonStyle(
        foregroundColor: WidgetStatePropertyAll(theme.textFg),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 11, vertical: 5),
        ),
        minimumSize: const WidgetStatePropertyAll(Size(0, 30)),
        visualDensity: VisualDensity.compact,
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: theme.textFg,
        ),
      ),
    );
  }

  MenuItemButton _menuItem(
    StudioTheme theme,
    String label,
    String shortcut,
    VoidCallback onPressed,
  ) {
    return MenuItemButton(
      onPressed: onPressed,
      trailingIcon: shortcut.isEmpty
          ? null
          : Text(
              shortcut,
              style: TextStyle(fontSize: 11, color: theme.mutedFg),
            ),
      child: Text(
        label,
        style: TextStyle(fontSize: 12.5, color: theme.textFg),
      ),
    );
  }

  // ==================== WELCOME SCREEN ====================

  Widget _buildWelcomeScreen(StudioTheme theme) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: theme.activePillBg,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: theme.accent, width: 1.5),
                ),
                child: Icon(
                  Icons.auto_stories_rounded,
                  size: 38,
                  color: theme.accent,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Studio Document Reader',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: theme.textFg,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Modern wxDart + Google PDFium Reader for PDF, Markdown & Plain Text',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13.5, color: theme.mutedFg),
              ),
              const SizedBox(height: 22),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: theme.accent,
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: ctrl.pickAndOpenFiles,
                icon: const Icon(Icons.folder_open_rounded),
                label: const Text(
                  'Open PDF, Markdown or Text File (Ctrl+O)',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  _featureBadge(theme, 'Google PDFium Engine'),
                  _featureBadge(theme, '24 Studio Themes'),
                  _featureBadge(theme, 'Multi-Tab PDF + MD + TXT'),
                  _featureBadge(theme, 'Night & Sepia Paper Mode'),
                  _featureBadge(theme, 'Full-Text Search & Outline'),
                ],
              ),
              if (ctrl.recentFiles.isNotEmpty) ...[
                const SizedBox(height: 24),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Recent Documents',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: theme.mutedFg,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  constraints: const BoxConstraints(maxHeight: 190),
                  decoration: BoxDecoration(
                    color: theme.cardBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: theme.borderColor),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: ctrl.recentFiles.take(5).length,
                    separatorBuilder: (_, _) =>
                        Divider(height: 1, color: theme.borderColor),
                    itemBuilder: (context, idx) {
                      final path = ctrl.recentFiles[idx];
                      final name = ReaderHelpers.fileNameFromPath(path);
                      final isPdf = DocumentKind.fromPath(path) == DocumentKind.pdf;
                      return InkWell(
                        onTap: () => ctrl.openFile(path),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                          child: Row(
                            children: [
                              Icon(
                                isPdf
                                    ? Icons.picture_as_pdf_rounded
                                    : Icons.description_outlined,
                                size: 18,
                                color: isPdf ? Colors.redAccent : theme.accent,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: theme.textFg,
                                      ),
                                    ),
                                    Text(
                                      path,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: theme.mutedFg,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _featureBadge(StudioTheme theme, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: theme.cardBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: theme.borderColor),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 11.5, color: theme.mutedFg),
      ),
    );
  }

  void _showStudioAboutDialog(BuildContext context) {
    final theme = ctrl.theme;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.gutterBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: theme.borderColor),
        ),
        title: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: theme.activePillBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: theme.accent),
              ),
              child: Icon(Icons.auto_stories_rounded, color: theme.accent),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Studio Reader',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: theme.textFg,
                  ),
                ),
                Text(
                  'Version 1.1.0',
                  style: TextStyle(fontSize: 12, color: theme.accent),
                ),
              ],
            ),
          ],
        ),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '©️ Shay-Kadosh 2026(Google-Antigravity)',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: theme.textFg,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Modern cross-platform document reader built with wx_dart + Flutter & Google PDFium (pdfrx).',
                style: TextStyle(fontSize: 13, color: theme.mutedFg, height: 1.45),
              ),
              const SizedBox(height: 12),
              Divider(color: theme.borderColor, height: 1),
              const SizedBox(height: 12),
              Text(
                '• Multi-tab PDF, Markdown (.md) & Plain Text (.txt)\n'
                '• 24 Studio Themes matching Studio Code Editor\n'
                '• Full-text search, text selection & clickable outline\n'
                '• Page thumbnails, 2-page book spread & Night/Sepia paper modes',
                style: TextStyle(fontSize: 12.5, color: theme.textFg, height: 1.55),
              ),
            ],
          ),
        ),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: theme.accent,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showStudioShortcutsDialog(BuildContext context) {
    final theme = ctrl.theme;
    const rows = [
      ('Ctrl + O', 'Open PDF / Markdown / Text'),
      ('Ctrl + W', 'Close current tab'),
      ('Ctrl + Tab', 'Switch to next tab'),
      ('Ctrl + F', 'Find in document'),
      ('F3 / Shift+F3', 'Next / Previous search match'),
      ('Ctrl + + / - / 0', 'Zoom in / Zoom out / Reset 100%'),
      ('Ctrl + B', 'Toggle Thumbnails & Outline sidebar'),
      ('PgUp / PgDn', 'Previous / Next PDF page'),
      ('Ctrl + Home / End', 'First / Last PDF page'),
    ];
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.gutterBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: theme.borderColor),
        ),
        title: Text(
          'Keyboard Shortcuts',
          style: TextStyle(fontWeight: FontWeight.w700, color: theme.textFg),
        ),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (key, desc) in rows)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Container(
                        width: 132,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: theme.cardBg,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: theme.borderColor),
                        ),
                        child: Text(
                          key,
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: theme.accent,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          desc,
                          style: TextStyle(fontSize: 12.5, color: theme.textFg),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: theme.accent,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
