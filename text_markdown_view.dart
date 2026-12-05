import 'package:material_ui/material_ui.dart';
import '../core/reader_models.dart';
import '../core/studio_themes.dart';
import 'reader_controller.dart';

/// Studio-themed Markdown & Plain Text document viewer with line numbers,
/// Hebrew RTL / English LTR auto-alignment, and live search highlighting.
class TextOrMarkdownTabView extends StatelessWidget {
  final ReaderTab tab;
  final ReaderController controller;

  const TextOrMarkdownTabView({
    super.key,
    required this.tab,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    final theme = controller.theme;
    if (tab.kind == DocumentKind.markdown && !tab.showRawMarkdown) {
      return _buildRenderedMarkdown(theme);
    }
    return _buildLineNumberedText(theme);
  }

  Widget _buildLineNumberedText(StudioTheme theme) {
    final lines = tab.textContent.replaceAll('\r\n', '\n').split('\n');
    final query = controller.searchQuery;
    final fontSize = tab.fontSize;

    return Container(
      color: theme.bg,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 12),
        itemCount: lines.length,
        itemBuilder: (context, index) {
          final line = lines[index];
          final isRtl = ReaderHelpers.containsHebrew(line);
          return Container(
            padding: const EdgeInsets.symmetric(vertical: 1.5),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 56,
                  padding: const EdgeInsets.only(right: 12),
                  alignment: Alignment.topRight,
                  child: Text(
                    '${index + 1}',
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: fontSize - 1.5,
                      height: 1.55,
                      color: theme.mutedFg,
                    ),
                  ),
                ),
                Container(
                  width: 1,
                  height: fontSize * 1.55,
                  color: theme.borderColor,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Directionality(
                    textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
                    child: Padding(
                      padding: const EdgeInsets.only(right: 18),
                      child: SelectableText.rich(
                        _highlightText(
                          line.isEmpty ? ' ' : line,
                          query,
                          TextStyle(
                            fontFamily: 'monospace',
                            fontSize: fontSize,
                            height: 1.55,
                            color: theme.textFg,
                          ),
                          theme,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildRenderedMarkdown(StudioTheme theme) {
    final lines = tab.textContent.replaceAll('\r\n', '\n').split('\n');
    final query = controller.searchQuery;
    final fontSize = tab.fontSize;
    final blocks = <Widget>[];
    bool inCode = false;
    final codeBuf = <String>[];

    for (final rawLine in lines) {
      final trimmed = rawLine.trim();

      if (trimmed.startsWith('```')) {
        if (!inCode) {
          inCode = true;
          codeBuf.clear();
        } else {
          inCode = false;
          blocks.add(_codeBlock(codeBuf.join('\n'), theme, fontSize, query));
        }
        continue;
      }

      if (inCode) {
        codeBuf.add(rawLine);
        continue;
      }

      if (trimmed.isEmpty) {
        blocks.add(const SizedBox(height: 10));
        continue;
      }

      if (RegExp(r'^(-{3,}|\*{3,}|_{3,})$').hasMatch(trimmed)) {
        blocks.add(Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Divider(color: theme.borderColor, height: 1),
        ));
        continue;
      }

      final isRtl = ReaderHelpers.containsHebrew(rawLine);
      final dir = isRtl ? TextDirection.rtl : TextDirection.ltr;

      // Heading
      final hMatch = RegExp(r'^(#{1,3})\s+(.*)$').firstMatch(trimmed);
      if (hMatch != null) {
        final level = hMatch.group(1)!.length;
        final mult = level == 1 ? 1.65 : (level == 2 ? 1.35 : 1.15);
        blocks.add(
          Directionality(
            textDirection: dir,
            child: Padding(
              padding: const EdgeInsets.only(top: 14, bottom: 6),
              child: SelectableText.rich(
                _highlightText(
                  _stripSimpleInline(hMatch.group(2)!),
                  query,
                  TextStyle(
                    fontSize: fontSize * mult,
                    fontWeight: FontWeight.w700,
                    color: level == 1 ? theme.accent : theme.textFg,
                  ),
                  theme,
                ),
              ),
            ),
          ),
        );
        continue;
      }

      // Blockquote
      if (trimmed.startsWith('> ')) {
        blocks.add(
          Directionality(
            textDirection: dir,
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 5),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: theme.activePillBg.withValues(alpha: 0.45),
                border: Border(
                  left: isRtl
                      ? BorderSide.none
                      : BorderSide(color: theme.accent, width: 3.5),
                  right: isRtl
                      ? BorderSide(color: theme.accent, width: 3.5)
                      : BorderSide.none,
                ),
              ),
              child: SelectableText.rich(
                _highlightText(
                  _stripSimpleInline(trimmed.substring(2)),
                  query,
                  TextStyle(
                    fontSize: fontSize,
                    fontStyle: FontStyle.italic,
                    color: theme.mutedFg,
                  ),
                  theme,
                ),
              ),
            ),
          ),
        );
        continue;
      }

      // Checklist
      final checkMatch =
          RegExp(r'^[-*]\s+\[([ xX])\]\s+(.*)$').firstMatch(trimmed);
      if (checkMatch != null) {
        final done = checkMatch.group(1)!.toLowerCase() == 'x';
        blocks.add(
          Directionality(
            textDirection: dir,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    done
                        ? Icons.check_box_rounded
                        : Icons.check_box_outline_blank_rounded,
                    size: fontSize + 4,
                    color: done ? theme.accent : theme.mutedFg,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: SelectableText.rich(
                      _highlightText(
                        _stripSimpleInline(checkMatch.group(2)!),
                        query,
                        TextStyle(
                          fontSize: fontSize,
                          color: done ? theme.mutedFg : theme.textFg,
                          decoration: done ? TextDecoration.lineThrough : null,
                        ),
                        theme,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        continue;
      }

      // Bullet / Numbered list
      final ulMatch = RegExp(r'^[-*+]\s+(.*)$').firstMatch(trimmed);
      if (ulMatch != null) {
        blocks.add(
          Directionality(
            textDirection: dir,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '•  ',
                    style: TextStyle(
                      fontSize: fontSize,
                      fontWeight: FontWeight.bold,
                      color: theme.accent,
                    ),
                  ),
                  Expanded(
                    child: SelectableText.rich(
                      _highlightText(
                        _stripSimpleInline(ulMatch.group(1)!),
                        query,
                        TextStyle(fontSize: fontSize, color: theme.textFg, height: 1.55),
                        theme,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        continue;
      }

      final olMatch = RegExp(r'^(\d+\.)\s+(.*)$').firstMatch(trimmed);
      if (olMatch != null) {
        blocks.add(
          Directionality(
            textDirection: dir,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${olMatch.group(1)}  ',
                    style: TextStyle(
                      fontSize: fontSize,
                      fontWeight: FontWeight.w700,
                      color: theme.accent,
                    ),
                  ),
                  Expanded(
                    child: SelectableText.rich(
                      _highlightText(
                        _stripSimpleInline(olMatch.group(2)!),
                        query,
                        TextStyle(fontSize: fontSize, color: theme.textFg, height: 1.55),
                        theme,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        continue;
      }

      // Standard paragraph
      blocks.add(
        Directionality(
          textDirection: dir,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: SelectableText.rich(
              _highlightText(
                _stripSimpleInline(rawLine),
                query,
                TextStyle(fontSize: fontSize, color: theme.textFg, height: 1.6),
                theme,
              ),
            ),
          ),
        ),
      );
    }

    if (inCode && codeBuf.isNotEmpty) {
      blocks.add(_codeBlock(codeBuf.join('\n'), theme, fontSize, query));
    }

    return Container(
      color: theme.bg,
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 880),
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
          children: blocks,
        ),
      ),
    );
  }

  Widget _codeBlock(
    String code,
    StudioTheme theme,
    double fontSize,
    String query,
  ) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: theme.gutterBg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: theme.borderColor),
        ),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SelectableText.rich(
            _highlightText(
              code,
              query,
              TextStyle(
                fontFamily: 'monospace',
                fontSize: (fontSize - 1).clamp(11, 24),
                color: theme.textFg,
                height: 1.5,
              ),
              theme,
            ),
          ),
        ),
      ),
    );
  }

  String _stripSimpleInline(String s) {
    return s
        .replaceAllMapped(RegExp(r'\*\*([^*]+)\*\*'), (m) => m.group(1)!)
        .replaceAllMapped(RegExp(r'\*([^*]+)\*'), (m) => m.group(1)!)
        .replaceAllMapped(RegExp(r'`([^`]+)`'), (m) => m.group(1)!);
  }

  TextSpan _highlightText(
    String text,
    String query,
    TextStyle baseStyle,
    StudioTheme theme,
  ) {
    if (query.trim().isEmpty) {
      return TextSpan(text: text, style: baseStyle);
    }
    final regex = RegExp(RegExp.escape(query), caseSensitive: false);
    final matches = regex.allMatches(text).toList();
    if (matches.isEmpty) {
      return TextSpan(text: text, style: baseStyle);
    }
    final spans = <TextSpan>[];
    int last = 0;
    for (final m in matches) {
      if (m.start > last) {
        spans.add(TextSpan(text: text.substring(last, m.start)));
      }
      spans.add(TextSpan(
        text: text.substring(m.start, m.end),
        style: TextStyle(
          backgroundColor: Colors.amber.withValues(alpha: 0.55),
          color: Colors.black,
          fontWeight: FontWeight.w700,
        ),
      ));
      last = m.end;
    }
    if (last < text.length) {
      spans.add(TextSpan(text: text.substring(last)));
    }
    return TextSpan(style: baseStyle, children: spans);
  }
}
