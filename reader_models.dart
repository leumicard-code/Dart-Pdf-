import 'package:pdfrx/pdfrx.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum DocumentKind {
  pdf('PDF'),
  markdown('Markdown'),
  text('Plain Text');

  final String label;
  const DocumentKind(this.label);

  static DocumentKind fromPath(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.pdf')) return DocumentKind.pdf;
    if (lower.endsWith('.md') || lower.endsWith('.markdown')) {
      return DocumentKind.markdown;
    }
    return DocumentKind.text;
  }
}

enum PdfLayoutMode {
  continuous('Scroll'),
  bookSpread('Book'),
  horizontal('Single');

  final String label;
  const PdfLayoutMode(this.label);
}

enum SidebarTab { thumbnails, outline }

class MarkdownHeading {
  final int level;
  final String title;
  final int lineNumber;

  const MarkdownHeading({
    required this.level,
    required this.title,
    required this.lineNumber,
  });
}

class ReaderTab {
  final String id;
  final String filePath;
  final String fileName;
  final DocumentKind kind;

  // PDF state
  final PdfViewerController? pdfController;
  PdfTextSearcher? pdfSearcher;
  PdfDocument? pdfDocument;
  List<PdfOutlineNode> pdfOutline = const [];
  int currentPage = 1;
  int totalPages = 0;
  double zoomPercent = 100.0;

  // Markdown / TXT state
  String textContent;
  bool showRawMarkdown = false;
  bool wordWrap = true;
  double fontSize = 15.0;
  List<MarkdownHeading> mdHeadings = const [];

  ReaderTab({
    required this.id,
    required this.filePath,
    required this.fileName,
    required this.kind,
    this.pdfController,
    this.textContent = '',
  }) {
    if (kind == DocumentKind.markdown) {
      mdHeadings = ReaderHelpers.extractMarkdownHeadings(textContent);
    }
  }

  void dispose() {
    pdfSearcher?.dispose();
  }
}

class ReaderHelpers {
  static final RegExp _hebrewRegex = RegExp(r'[\u0590-\u05FF]');

  static bool containsHebrew(String text) => _hebrewRegex.hasMatch(text);

  static String fileNameFromPath(String path) {
    final normalized = path.replaceAll('\\', '/');
    final idx = normalized.lastIndexOf('/');
    return idx >= 0 ? normalized.substring(idx + 1) : normalized;
  }

  static List<MarkdownHeading> extractMarkdownHeadings(String markdown) {
    final lines = markdown.replaceAll('\r\n', '\n').split('\n');
    final headings = <MarkdownHeading>[];
    bool inCode = false;
    for (int i = 0; i < lines.length; i++) {
      final t = lines[i].trim();
      if (t.startsWith('```')) {
        inCode = !inCode;
        continue;
      }
      if (inCode) continue;
      final m = RegExp(r'^(#{1,3})\s+(.*)$').firstMatch(t);
      if (m != null) {
        headings.add(MarkdownHeading(
          level: m.group(1)!.length,
          title: m.group(2)!.trim(),
          lineNumber: i + 1,
        ));
      }
    }
    return headings;
  }

  static int countTextMatches(String source, String query,
      {bool caseSensitive = false}) {
    if (query.isEmpty) return 0;
    final regex = RegExp(RegExp.escape(query), caseSensitive: caseSensitive);
    return regex.allMatches(source).length;
  }
}

class ReaderPrefs {
  static const _kThemeIdx = 'studio_reader_theme_idx';
  static const _kRecentFiles = 'studio_reader_recent_files';

  static Future<int> loadThemeIndex() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getInt(_kThemeIdx) ?? 5; // Catppuccin Latte
    } catch (_) {
      return 5;
    }
  }

  static Future<void> saveThemeIndex(int idx) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kThemeIdx, idx);
    } catch (_) {}
  }

  static Future<List<String>> loadRecentFiles() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getStringList(_kRecentFiles) ?? const [];
    } catch (_) {
      return const [];
    }
  }

  static Future<List<String>> recordRecentFile(String path) async {
    final existing = (await loadRecentFiles()).toList();
    existing.remove(path);
    existing.insert(0, path);
    final trimmed = existing.take(12).toList();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_kRecentFiles, trimmed);
    } catch (_) {}
    return trimmed;
  }
}
