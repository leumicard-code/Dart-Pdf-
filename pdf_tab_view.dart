import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/reader_models.dart';
import '../core/studio_themes.dart';
import 'reader_controller.dart';

class PdfTabView extends StatelessWidget {
  final ReaderTab tab;
  final ReaderController controller;

  const PdfTabView({
    super.key,
    required this.tab,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    final theme = controller.theme;
    final layoutStrategy = switch (controller.layoutMode) {
      PdfLayoutMode.continuous => const SequentialPagesLayout(
          scrollDirection: Axis.vertical,
          spacing: 14,
          margin: 16,
        ),
      PdfLayoutMode.bookSpread => const FacingPagesLayout(
          margin: 14,
          coverPage: true,
        ),
      PdfLayoutMode.horizontal => const SequentialPagesLayout(
          scrollDirection: Axis.horizontal,
          spacing: 16,
          margin: 16,
        ),
    };

    return PdfViewer.file(
      tab.filePath,
      key: ValueKey('${tab.id}_${controller.layoutMode.name}'),
      controller: tab.pdfController,
      initialPageNumber: tab.currentPage.clamp(1, 999999),
      params: PdfViewerParams(
        backgroundColor: theme.bg,
        layoutStrategy: layoutStrategy,
        scrollByMouseWheel: 0.45,
        limitRenderingCache: false,
        pageImageColorFilter: controller.paperMode.colorFilter,
        matchTextColor: Colors.amber.withValues(alpha: 0.45),
        activeMatchTextColor: Colors.deepOrange.withValues(alpha: 0.65),
        pageDropShadow: BoxShadow(
          color: Colors.black.withValues(alpha: theme.isDark ? 0.45 : 0.16),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
        textSelectionParams: const PdfTextSelectionParams(
          enableSelectionHandles: true,
        ),
        linkHandlerParams: PdfLinkHandlerParams(
          onLinkTap: (link) {
            if (link.url != null) {
              launchUrl(link.url!, mode: LaunchMode.externalApplication);
            } else if (link.dest != null) {
              tab.pdfController?.goToDest(link.dest);
            }
          },
        ),
        pagePaintCallbacks: [
          if (tab.pdfSearcher != null)
            tab.pdfSearcher!.pageTextMatchPaintCallback,
        ],
        onViewerReady: (document, pdfCtrl) {
          controller.onPdfReady(tab, document);
        },
        onPageChanged: (pageNumber) {
          controller.onPdfPageChanged(tab, pageNumber);
        },
        viewerOverlayBuilder: (context, size, handleLinkTap) => [
          PdfViewerScrollThumb(
            controller: tab.pdfController!,
            orientation: ScrollbarOrientation.right,
            thumbSize: const Size(44, 26),
            thumbBuilder: (context, thumbSize, pageNumber, pdfCtrl) =>
                Container(
              decoration: BoxDecoration(
                color: theme.accent,
                borderRadius: BorderRadius.circular(13),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.25),
                    blurRadius: 4,
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: Text(
                '${pageNumber ?? 1}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Collapsible left sidebar showing PDF Thumbnails & Outline/Bookmarks (or MD Headings).
class StudioSidebar extends StatelessWidget {
  final ReaderController controller;

  const StudioSidebar({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final theme = controller.theme;
    final tab = controller.activeTab;

    return Container(
      width: 224,
      decoration: BoxDecoration(
        color: theme.gutterBg,
        border: Border(right: BorderSide(color: theme.borderColor)),
      ),
      child: Column(
        children: [
          // Sidebar header switcher
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: theme.borderColor)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _segButton(
                    theme: theme,
                    icon: Icons.grid_view_rounded,
                    label: tab?.kind == DocumentKind.pdf ? 'Pages' : 'Files',
                    active: controller.sidebarTab == SidebarTab.thumbnails,
                    onTap: () => controller.setSidebarTab(SidebarTab.thumbnails),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _segButton(
                    theme: theme,
                    icon: Icons.toc_rounded,
                    label: 'Outline',
                    active: controller.sidebarTab == SidebarTab.outline,
                    onTap: () => controller.setSidebarTab(SidebarTab.outline),
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: _buildSidebarContent(context, theme, tab),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebarContent(
    BuildContext context,
    StudioTheme theme,
    ReaderTab? tab,
  ) {
    if (tab == null) {
      return _buildRecentList(theme);
    }

    if (tab.kind == DocumentKind.pdf) {
      if (controller.sidebarTab == SidebarTab.thumbnails) {
        return _buildPdfThumbnails(theme, tab);
      } else {
        return _buildPdfOutline(theme, tab);
      }
    }

    if (tab.kind == DocumentKind.markdown &&
        controller.sidebarTab == SidebarTab.outline) {
      return _buildMarkdownOutline(theme, tab);
    }

    return _buildRecentList(theme);
  }

  Widget _buildPdfThumbnails(StudioTheme theme, ReaderTab tab) {
    final doc = tab.pdfDocument;
    if (doc == null || tab.totalPages == 0) {
      return Center(
        child: Text(
          'Loading pages...',
          style: TextStyle(color: theme.mutedFg, fontSize: 12),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(10),
      itemCount: tab.totalPages,
      itemBuilder: (context, index) {
        final pageNo = index + 1;
        final isCurrent = pageNo == tab.currentPage;
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: InkWell(
            onTap: () => controller.goToPage(pageNo),
            borderRadius: BorderRadius.circular(8),
            child: Column(
              children: [
                Container(
                  height: 170,
                  width: 132,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: isCurrent ? theme.activePillBg : theme.cardBg,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isCurrent ? theme.accent : theme.borderColor,
                      width: isCurrent ? 2 : 1,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: PdfPageView(
                    document: doc,
                    pageNumber: pageNo,
                    maximumDpi: 64,
                    alignment: Alignment.center,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$pageNo',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w500,
                    color: isCurrent ? theme.accent : theme.mutedFg,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildPdfOutline(StudioTheme theme, ReaderTab tab) {
    if (tab.pdfOutline.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            'No bookmarks / outline embedded in this PDF.',
            textAlign: TextAlign.center,
            style: TextStyle(color: theme.mutedFg, fontSize: 12),
          ),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      children: _flattenOutlineWidgets(theme, tab, tab.pdfOutline, 0),
    );
  }

  List<Widget> _flattenOutlineWidgets(
    StudioTheme theme,
    ReaderTab tab,
    List<PdfOutlineNode> nodes,
    int depth,
  ) {
    final out = <Widget>[];
    for (final node in nodes) {
      final isRtl = ReaderHelpers.containsHebrew(node.title);
      out.add(
        InkWell(
          onTap: () {
            if (node.dest != null) {
              tab.pdfController?.goToDest(node.dest);
            }
          },
          borderRadius: BorderRadius.circular(6),
          child: Padding(
            padding: EdgeInsets.fromLTRB(8.0 + depth * 12.0, 6, 8, 6),
            child: Row(
              children: [
                Icon(
                  node.children.isNotEmpty
                      ? Icons.bookmark_rounded
                      : Icons.subdirectory_arrow_right_rounded,
                  size: 14,
                  color: theme.accent,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Directionality(
                    textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
                    child: Text(
                      node.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: depth == 0 ? FontWeight.w600 : FontWeight.w400,
                        color: theme.textFg,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      if (node.children.isNotEmpty && depth < 3) {
        out.addAll(_flattenOutlineWidgets(theme, tab, node.children, depth + 1));
      }
    }
    return out;
  }

  Widget _buildMarkdownOutline(StudioTheme theme, ReaderTab tab) {
    if (tab.mdHeadings.isEmpty) {
      return Center(
        child: Text(
          'No # headings in document.',
          style: TextStyle(color: theme.mutedFg, fontSize: 12),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: tab.mdHeadings.length,
      itemBuilder: (context, i) {
        final h = tab.mdHeadings[i];
        final isRtl = ReaderHelpers.containsHebrew(h.title);
        return Padding(
          padding: EdgeInsets.fromLTRB((h.level - 1) * 10.0, 4, 4, 4),
          child: Row(
            children: [
              Text(
                '#' * h.level,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: theme.accent,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Directionality(
                  textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
                  child: Text(
                    h.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: theme.textFg),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildRecentList(StudioTheme theme) {
    if (controller.recentFiles.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            'No recent files yet.\nOpen a PDF, MD, or TXT file.',
            textAlign: TextAlign.center,
            style: TextStyle(color: theme.mutedFg, fontSize: 12),
          ),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: controller.recentFiles.length,
      itemBuilder: (context, i) {
        final path = controller.recentFiles[i];
        final name = ReaderHelpers.fileNameFromPath(path);
        final kind = DocumentKind.fromPath(path);
        return InkWell(
          onTap: () => controller.openFile(path),
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
            child: Row(
              children: [
                Icon(
                  kind == DocumentKind.pdf
                      ? Icons.picture_as_pdf_rounded
                      : (kind == DocumentKind.markdown
                          ? Icons.article_rounded
                          : Icons.description_outlined),
                  size: 16,
                  color: kind == DocumentKind.pdf
                      ? Colors.redAccent
                      : theme.accent,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: theme.textFg),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _segButton({
    required StudioTheme theme,
    required IconData icon,
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 6),
        decoration: BoxDecoration(
          color: active ? theme.activePillBg : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: active ? theme.accent : theme.borderColor,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 14, color: active ? theme.accent : theme.mutedFg),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: active ? theme.accent : theme.textFg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
