import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';
import '../core/reader_models.dart';
import '../core/studio_themes.dart';

class ReaderController extends ChangeNotifier {
  final List<ReaderTab> tabs = [];
  int activeTabIndex = -1;

  int themeIndex = StudioTheme.defaultIndex;
  PdfLayoutMode layoutMode = PdfLayoutMode.continuous;
  PaperReadingMode paperMode = PaperReadingMode.normal;
  bool showSidebar = true;
  SidebarTab sidebarTab = SidebarTab.thumbnails;
  bool showSearchBar = false;
  String searchQuery = '';
  List<String> recentFiles = [];

  VoidCallback? onChromeSync;
  void Function(String msg)? onToast;

  StudioTheme get theme => StudioTheme.byIndex(themeIndex);

  ReaderTab? get activeTab =>
      (activeTabIndex >= 0 && activeTabIndex < tabs.length)
          ? tabs[activeTabIndex]
          : null;

  Future<void> init(List<String> initialPaths) async {
    themeIndex = await ReaderPrefs.loadThemeIndex();
    recentFiles = await ReaderPrefs.loadRecentFiles();
    notifyListeners();
    onChromeSync?.call();

    for (final path in initialPaths) {
      if (path.trim().isNotEmpty && File(path).existsSync()) {
        await openFile(path);
      }
    }
  }

  void setTheme(int idx) {
    themeIndex = idx % StudioTheme.all.length;
    ReaderPrefs.saveThemeIndex(themeIndex);
    notifyListeners();
    onChromeSync?.call();
  }

  void cycleTheme() => setTheme((themeIndex + 1) % StudioTheme.all.length);

  void toggleSidebar() {
    showSidebar = !showSidebar;
    notifyListeners();
  }

  void setSidebarTab(SidebarTab tab) {
    sidebarTab = tab;
    if (!showSidebar) showSidebar = true;
    notifyListeners();
  }

  void setLayoutMode(PdfLayoutMode mode) {
    layoutMode = mode;
    notifyListeners();
    onChromeSync?.call();
  }

  void cycleLayoutMode() {
    final next = (layoutMode.index + 1) % PdfLayoutMode.values.length;
    setLayoutMode(PdfLayoutMode.values[next]);
  }

  void setPaperMode(PaperReadingMode mode) {
    paperMode = mode;
    notifyListeners();
    onChromeSync?.call();
  }

  void cyclePaperMode() {
    final next = (paperMode.index + 1) % PaperReadingMode.values.length;
    setPaperMode(PaperReadingMode.values[next]);
  }

  void toggleSearchBar({bool? force}) {
    showSearchBar = force ?? !showSearchBar;
    if (!showSearchBar) {
      clearSearch();
    } else {
      notifyListeners();
    }
  }

  void selectTab(int index) {
    if (index < 0 || index >= tabs.length) return;
    activeTabIndex = index;
    notifyListeners();
    onChromeSync?.call();
  }

  void nextTab() {
    if (tabs.length <= 1) return;
    selectTab((activeTabIndex + 1) % tabs.length);
  }

  void closeTab(int index) {
    if (index < 0 || index >= tabs.length) return;
    final removed = tabs.removeAt(index);
    removed.dispose();
    if (tabs.isEmpty) {
      activeTabIndex = -1;
    } else if (activeTabIndex >= tabs.length) {
      activeTabIndex = tabs.length - 1;
    }
    notifyListeners();
    onChromeSync?.call();
  }

  void closeActiveTab() {
    if (activeTabIndex >= 0) closeTab(activeTabIndex);
  }

  Future<void> pickAndOpenFiles() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        dialogTitle: 'Open PDF, Markdown, or Text Document',
        allowMultiple: true,
        type: FileType.custom,
        allowedExtensions: [
          'pdf',
          'md',
          'markdown',
          'txt',
          'log',
          'json',
          'yaml',
          'yml',
          'rs',
          'dart',
          'py',
          'sh',
        ],
      );
      if (result == null) return;
      for (final file in result.files) {
        if (file.path != null) {
          await openFile(file.path!);
        }
      }
    } catch (e) {
      onToast?.call('Failed to open picker: $e');
    }
  }

  Future<void> openFile(String rawPath) async {
    final file = File(rawPath);
    if (!await file.exists()) {
      onToast?.call('File not found: $rawPath');
      return;
    }
    final absPath = file.absolute.path;

    // Focus existing tab if already open
    final existingIdx = tabs.indexWhere((t) => t.filePath == absPath);
    if (existingIdx >= 0) {
      selectTab(existingIdx);
      return;
    }

    final kind = DocumentKind.fromPath(absPath);
    final name = ReaderHelpers.fileNameFromPath(absPath);
    final id = '${DateTime.now().microsecondsSinceEpoch}_$name';

    late final ReaderTab tab;
    if (kind == DocumentKind.pdf) {
      final pdfCtrl = PdfViewerController();
      tab = ReaderTab(
        id: id,
        filePath: absPath,
        fileName: name,
        kind: DocumentKind.pdf,
        pdfController: pdfCtrl,
      );
      tab.pdfSearcher = PdfTextSearcher(pdfCtrl)
        ..addListener(() {
          notifyListeners();
          onChromeSync?.call();
        });
    } else {
      final content = await file.readAsString();
      tab = ReaderTab(
        id: id,
        filePath: absPath,
        fileName: name,
        kind: kind,
        textContent: content,
      );
    }

    tabs.add(tab);
    activeTabIndex = tabs.length - 1;
    recentFiles = await ReaderPrefs.recordRecentFile(absPath);
    notifyListeners();
    onChromeSync?.call();
  }

  // ==================== PDF / DOCUMENT NAVIGATION & ZOOM ====================

  void onPdfReady(ReaderTab tab, PdfDocument doc) {
    tab.pdfDocument = doc;
    tab.totalPages = doc.pages.length;
    tab.currentPage = tab.pdfController?.pageNumber ?? 1;
    tab.zoomPercent = ((tab.pdfController?.currentZoom ?? 1.0) * 100.0);
    doc.loadOutline().then((nodes) {
      tab.pdfOutline = nodes;
      notifyListeners();
    }).catchError((_) {});
    notifyListeners();
    onChromeSync?.call();
  }

  void onPdfPageChanged(ReaderTab tab, int? page) {
    if (page == null) return;
    tab.currentPage = page;
    tab.zoomPercent = ((tab.pdfController?.currentZoom ?? 1.0) * 100.0);
    notifyListeners();
    onChromeSync?.call();
  }

  void goToPage(int pageNumber) {
    final tab = activeTab;
    if (tab == null || tab.kind != DocumentKind.pdf) return;
    final ctrl = tab.pdfController;
    if (ctrl == null || !ctrl.isReady || tab.totalPages <= 0) return;
    final clamped = pageNumber.clamp(1, tab.totalPages);
    ctrl.goToPage(pageNumber: clamped);
  }

  void prevPage() {
    final tab = activeTab;
    if (tab == null || tab.kind != DocumentKind.pdf) return;
    goToPage(tab.currentPage - 1);
  }

  void nextPage() {
    final tab = activeTab;
    if (tab == null || tab.kind != DocumentKind.pdf) return;
    goToPage(tab.currentPage + 1);
  }

  void firstPage() => goToPage(1);

  void lastPage() {
    final tab = activeTab;
    if (tab != null && tab.totalPages > 0) goToPage(tab.totalPages);
  }

  void zoomIn() {
    final tab = activeTab;
    if (tab == null) return;
    if (tab.kind == DocumentKind.pdf) {
      final ctrl = tab.pdfController;
      if (ctrl != null && ctrl.isReady) {
        ctrl.zoomUp().then((_) {
          tab.zoomPercent = (ctrl.currentZoom * 100.0).clamp(25.0, 500.0);
          notifyListeners();
          onChromeSync?.call();
        });
      }
    } else {
      tab.fontSize = (tab.fontSize + 1.5).clamp(10.0, 34.0);
      tab.zoomPercent = (tab.fontSize / 15.0) * 100.0;
      notifyListeners();
      onChromeSync?.call();
    }
  }

  void zoomOut() {
    final tab = activeTab;
    if (tab == null) return;
    if (tab.kind == DocumentKind.pdf) {
      final ctrl = tab.pdfController;
      if (ctrl != null && ctrl.isReady) {
        ctrl.zoomDown().then((_) {
          tab.zoomPercent = (ctrl.currentZoom * 100.0).clamp(25.0, 500.0);
          notifyListeners();
          onChromeSync?.call();
        });
      }
    } else {
      tab.fontSize = (tab.fontSize - 1.5).clamp(10.0, 34.0);
      tab.zoomPercent = (tab.fontSize / 15.0) * 100.0;
      notifyListeners();
      onChromeSync?.call();
    }
  }

  void resetZoom() {
    final tab = activeTab;
    if (tab == null) return;
    if (tab.kind == DocumentKind.pdf) {
      final ctrl = tab.pdfController;
      if (ctrl != null && ctrl.isReady) {
        ctrl.setZoom(ctrl.centerPosition, 1.0).then((_) {
          tab.zoomPercent = 100.0;
          notifyListeners();
          onChromeSync?.call();
        });
      }
    } else {
      tab.fontSize = 15.0;
      tab.zoomPercent = 100.0;
      notifyListeners();
      onChromeSync?.call();
    }
  }

  void toggleRawMarkdown() {
    final tab = activeTab;
    if (tab == null || tab.kind != DocumentKind.markdown) return;
    tab.showRawMarkdown = !tab.showRawMarkdown;
    notifyListeners();
  }

  void toggleWordWrap() {
    final tab = activeTab;
    if (tab == null || tab.kind == DocumentKind.pdf) return;
    tab.wordWrap = !tab.wordWrap;
    notifyListeners();
  }

  // ==================== SEARCH ====================

  void updateSearchQuery(String query) {
    searchQuery = query;
    final tab = activeTab;
    if (tab != null && tab.kind == DocumentKind.pdf) {
      if (query.trim().isEmpty) {
        tab.pdfSearcher?.resetTextSearch();
      } else {
        tab.pdfSearcher?.startTextSearch(query, caseInsensitive: true);
      }
    }
    notifyListeners();
    onChromeSync?.call();
  }

  void nextSearchMatch() {
    final tab = activeTab;
    if (tab != null && tab.kind == DocumentKind.pdf) {
      tab.pdfSearcher?.goToNextMatch();
    }
  }

  void prevSearchMatch() {
    final tab = activeTab;
    if (tab != null && tab.kind == DocumentKind.pdf) {
      tab.pdfSearcher?.goToPrevMatch();
    }
  }

  void clearSearch() {
    searchQuery = '';
    for (final tab in tabs) {
      tab.pdfSearcher?.resetTextSearch();
    }
    notifyListeners();
    onChromeSync?.call();
  }

  String statusLeftSummary() {
    final tab = activeTab;
    if (tab == null) return 'Ready — Open a PDF, Markdown (.md), or Text (.txt) file';
    if (searchQuery.isNotEmpty && tab.kind == DocumentKind.pdf) {
      final s = tab.pdfSearcher;
      if (s != null) {
        final cur = s.currentIndex != null ? s.currentIndex! + 1 : 0;
        return 'Search "$searchQuery": $cur / ${s.matches.length} matches  •  ${tab.filePath}';
      }
    }
    return tab.filePath;
  }

  String statusRightSummary() {
    final tab = activeTab;
    final themeName = theme.name;
    if (tab == null) return 'Studio Reader  •  $themeName';
    if (tab.kind == DocumentKind.pdf) {
      final pageStr = tab.totalPages > 0
          ? 'Page ${tab.currentPage} / ${tab.totalPages}'
          : 'Loading PDF...';
      return '$pageStr  •  PDF (${paperMode.label})  •  $themeName  •  ${tab.zoomPercent.round()}%';
    }
    final lines = '\n'.allMatches(tab.textContent).length + 1;
    return '$lines lines  •  ${tab.kind.label}  •  $themeName  •  ${tab.fontSize.round()}px';
  }
}
