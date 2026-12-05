import 'package:material_ui/material_ui.dart';
import 'package:wx_dart/wx_dart.dart';

enum PaperReadingMode {
  normal('Original'),
  night('Night Paper'),
  sepia('Warm Sepia');

  final String label;
  const PaperReadingMode(this.label);

  ColorFilter? get colorFilter {
    switch (this) {
      case PaperReadingMode.normal:
        return null;
      case PaperReadingMode.night:
        // Soft inverted dark-paper reading filter (keeps contrast comfortable on eyes)
        return const ColorFilter.matrix(<double>[
          -0.88, 0, 0, 0, 238,
          0, -0.88, 0, 0, 240,
          0, 0, -0.86, 0, 246,
          0, 0, 0, 1, 0,
        ]);
      case PaperReadingMode.sepia:
        // Warm paper sepia tint
        return const ColorFilter.matrix(<double>[
          0.95, 0.04, 0.01, 0, 6,
          0.02, 0.90, 0.02, 0, 2,
          0.00, 0.02, 0.78, 0, -4,
          0, 0, 0, 1, 0,
        ]);
    }
  }
}

/// Exact 24 Studio Themes ported from Studio Code Editor (themes.rs).
class StudioTheme {
  final String name;
  final Color bg;
  final Color gutterBg;
  final Color textFg;
  final Color tabBarBg;
  final Color statusBg;
  final Color accent;
  final bool isDark;

  const StudioTheme({
    required this.name,
    required this.bg,
    required this.gutterBg,
    required this.textFg,
    required this.tabBarBg,
    required this.statusBg,
    required this.accent,
    required this.isDark,
  });

  Color get borderColor => isDark
      ? Colors.white.withValues(alpha: 0.11)
      : Colors.black.withValues(alpha: 0.11);

  Color get mutedFg => textFg.withValues(alpha: 0.65);

  Color get cardBg => isDark
      ? Color.lerp(gutterBg, Colors.white, 0.04)!
      : Color.lerp(bg, Colors.white, 0.65)!;

  Color get activePillBg => accent.withValues(alpha: isDark ? 0.24 : 0.16);

  WxColour get wxAccent => WxColour(
        (accent.r * 255).round(),
        (accent.g * 255).round(),
        (accent.b * 255).round(),
      );

  static const int defaultIndex = 5; // Catppuccin Latte (matches screenshot!)

  static const List<StudioTheme> all = [
    StudioTheme(
      name: 'Tokyo Night',
      bg: Color.fromRGBO(26, 27, 38, 1),
      gutterBg: Color.fromRGBO(22, 22, 30, 1),
      textFg: Color.fromRGBO(192, 202, 245, 1),
      tabBarBg: Color.fromRGBO(19, 20, 28, 1),
      statusBg: Color.fromRGBO(22, 22, 30, 1),
      accent: Color.fromRGBO(122, 162, 247, 1),
      isDark: true,
    ),
    StudioTheme(
      name: 'Dracula',
      bg: Color.fromRGBO(40, 42, 54, 1),
      gutterBg: Color.fromRGBO(33, 34, 44, 1),
      textFg: Color.fromRGBO(248, 248, 242, 1),
      tabBarBg: Color.fromRGBO(25, 26, 34, 1),
      statusBg: Color.fromRGBO(33, 34, 44, 1),
      accent: Color.fromRGBO(189, 147, 249, 1),
      isDark: true,
    ),
    StudioTheme(
      name: 'Catppuccin Mocha',
      bg: Color.fromRGBO(30, 30, 46, 1),
      gutterBg: Color.fromRGBO(24, 24, 37, 1),
      textFg: Color.fromRGBO(205, 214, 244, 1),
      tabBarBg: Color.fromRGBO(17, 17, 27, 1),
      statusBg: Color.fromRGBO(24, 24, 37, 1),
      accent: Color.fromRGBO(203, 166, 247, 1),
      isDark: true,
    ),
    StudioTheme(
      name: 'Catppuccin Macchiato',
      bg: Color.fromRGBO(36, 39, 58, 1),
      gutterBg: Color.fromRGBO(30, 32, 48, 1),
      textFg: Color.fromRGBO(202, 211, 245, 1),
      tabBarBg: Color.fromRGBO(24, 25, 38, 1),
      statusBg: Color.fromRGBO(30, 32, 48, 1),
      accent: Color.fromRGBO(198, 160, 246, 1),
      isDark: true,
    ),
    StudioTheme(
      name: 'Catppuccin Frappe',
      bg: Color.fromRGBO(48, 52, 70, 1),
      gutterBg: Color.fromRGBO(41, 44, 60, 1),
      textFg: Color.fromRGBO(198, 208, 245, 1),
      tabBarBg: Color.fromRGBO(35, 38, 52, 1),
      statusBg: Color.fromRGBO(41, 44, 60, 1),
      accent: Color.fromRGBO(202, 158, 230, 1),
      isDark: true,
    ),
    StudioTheme(
      name: 'Catppuccin Latte',
      bg: Color.fromRGBO(239, 241, 245, 1),
      gutterBg: Color.fromRGBO(230, 233, 239, 1),
      textFg: Color.fromRGBO(76, 79, 105, 1),
      tabBarBg: Color.fromRGBO(220, 224, 232, 1),
      statusBg: Color.fromRGBO(230, 233, 239, 1),
      accent: Color.fromRGBO(136, 57, 239, 1),
      isDark: false,
    ),
    StudioTheme(
      name: 'Nord',
      bg: Color.fromRGBO(46, 52, 64, 1),
      gutterBg: Color.fromRGBO(39, 44, 54, 1),
      textFg: Color.fromRGBO(216, 222, 233, 1),
      tabBarBg: Color.fromRGBO(34, 39, 48, 1),
      statusBg: Color.fromRGBO(39, 44, 54, 1),
      accent: Color.fromRGBO(136, 192, 208, 1),
      isDark: true,
    ),
    StudioTheme(
      name: 'Gruvbox Dark',
      bg: Color.fromRGBO(40, 40, 40, 1),
      gutterBg: Color.fromRGBO(29, 32, 33, 1),
      textFg: Color.fromRGBO(235, 219, 178, 1),
      tabBarBg: Color.fromRGBO(24, 26, 27, 1),
      statusBg: Color.fromRGBO(29, 32, 33, 1),
      accent: Color.fromRGBO(254, 128, 25, 1),
      isDark: true,
    ),
    StudioTheme(
      name: 'Gruvbox Light',
      bg: Color.fromRGBO(251, 241, 199, 1),
      gutterBg: Color.fromRGBO(242, 229, 188, 1),
      textFg: Color.fromRGBO(60, 56, 54, 1),
      tabBarBg: Color.fromRGBO(235, 219, 178, 1),
      statusBg: Color.fromRGBO(242, 229, 188, 1),
      accent: Color.fromRGBO(175, 58, 3, 1),
      isDark: false,
    ),
    StudioTheme(
      name: 'Solarized Dark',
      bg: Color.fromRGBO(0, 43, 54, 1),
      gutterBg: Color.fromRGBO(7, 54, 66, 1),
      textFg: Color.fromRGBO(147, 161, 161, 1),
      tabBarBg: Color.fromRGBO(0, 33, 42, 1),
      statusBg: Color.fromRGBO(7, 54, 66, 1),
      accent: Color.fromRGBO(38, 139, 210, 1),
      isDark: true,
    ),
    StudioTheme(
      name: 'Solarized Light',
      bg: Color.fromRGBO(253, 246, 227, 1),
      gutterBg: Color.fromRGBO(238, 232, 213, 1),
      textFg: Color.fromRGBO(88, 110, 117, 1),
      tabBarBg: Color.fromRGBO(230, 223, 202, 1),
      statusBg: Color.fromRGBO(238, 232, 213, 1),
      accent: Color.fromRGBO(38, 139, 210, 1),
      isDark: false,
    ),
    StudioTheme(
      name: 'GitHub Dark',
      bg: Color.fromRGBO(13, 17, 23, 1),
      gutterBg: Color.fromRGBO(9, 13, 19, 1),
      textFg: Color.fromRGBO(201, 209, 217, 1),
      tabBarBg: Color.fromRGBO(6, 9, 15, 1),
      statusBg: Color.fromRGBO(9, 13, 19, 1),
      accent: Color.fromRGBO(88, 166, 255, 1),
      isDark: true,
    ),
    StudioTheme(
      name: 'GitHub Light',
      bg: Color.fromRGBO(255, 255, 255, 1),
      gutterBg: Color.fromRGBO(246, 248, 250, 1),
      textFg: Color.fromRGBO(31, 35, 40, 1),
      tabBarBg: Color.fromRGBO(238, 241, 244, 1),
      statusBg: Color.fromRGBO(246, 248, 250, 1),
      accent: Color.fromRGBO(9, 105, 218, 1),
      isDark: false,
    ),
    StudioTheme(
      name: 'One Dark Pro',
      bg: Color.fromRGBO(40, 44, 52, 1),
      gutterBg: Color.fromRGBO(33, 37, 43, 1),
      textFg: Color.fromRGBO(171, 178, 191, 1),
      tabBarBg: Color.fromRGBO(28, 31, 36, 1),
      statusBg: Color.fromRGBO(33, 37, 43, 1),
      accent: Color.fromRGBO(97, 175, 239, 1),
      isDark: true,
    ),
    StudioTheme(
      name: 'Monokai Pro',
      bg: Color.fromRGBO(39, 40, 34, 1),
      gutterBg: Color.fromRGBO(31, 32, 27, 1),
      textFg: Color.fromRGBO(248, 248, 242, 1),
      tabBarBg: Color.fromRGBO(25, 26, 22, 1),
      statusBg: Color.fromRGBO(31, 32, 27, 1),
      accent: Color.fromRGBO(166, 226, 46, 1),
      isDark: true,
    ),
    StudioTheme(
      name: 'Cyberpunk Neon',
      bg: Color.fromRGBO(13, 12, 29, 1),
      gutterBg: Color.fromRGBO(9, 8, 22, 1),
      textFg: Color.fromRGBO(230, 245, 255, 1),
      tabBarBg: Color.fromRGBO(7, 6, 16, 1),
      statusBg: Color.fromRGBO(15, 12, 34, 1),
      accent: Color.fromRGBO(0, 240, 255, 1),
      isDark: true,
    ),
    StudioTheme(
      name: 'Matrix Emerald',
      bg: Color.fromRGBO(11, 21, 16, 1),
      gutterBg: Color.fromRGBO(8, 16, 12, 1),
      textFg: Color.fromRGBO(209, 250, 229, 1),
      tabBarBg: Color.fromRGBO(6, 12, 9, 1),
      statusBg: Color.fromRGBO(8, 16, 12, 1),
      accent: Color.fromRGBO(16, 185, 129, 1),
      isDark: true,
    ),
    StudioTheme(
      name: 'Kanagawa Wave',
      bg: Color.fromRGBO(31, 31, 40, 1),
      gutterBg: Color.fromRGBO(22, 22, 29, 1),
      textFg: Color.fromRGBO(220, 215, 186, 1),
      tabBarBg: Color.fromRGBO(18, 18, 24, 1),
      statusBg: Color.fromRGBO(22, 22, 29, 1),
      accent: Color.fromRGBO(126, 156, 216, 1),
      isDark: true,
    ),
    StudioTheme(
      name: 'Rose Pine',
      bg: Color.fromRGBO(25, 23, 36, 1),
      gutterBg: Color.fromRGBO(31, 29, 46, 1),
      textFg: Color.fromRGBO(224, 222, 244, 1),
      tabBarBg: Color.fromRGBO(20, 18, 30, 1),
      statusBg: Color.fromRGBO(31, 29, 46, 1),
      accent: Color.fromRGBO(196, 167, 231, 1),
      isDark: true,
    ),
    StudioTheme(
      name: 'Rose Pine Dawn',
      bg: Color.fromRGBO(250, 244, 237, 1),
      gutterBg: Color.fromRGBO(242, 233, 222, 1),
      textFg: Color.fromRGBO(87, 82, 121, 1),
      tabBarBg: Color.fromRGBO(236, 226, 214, 1),
      statusBg: Color.fromRGBO(242, 233, 222, 1),
      accent: Color.fromRGBO(144, 122, 169, 1),
      isDark: false,
    ),
    StudioTheme(
      name: 'Nightfox',
      bg: Color.fromRGBO(25, 35, 48, 1),
      gutterBg: Color.fromRGBO(19, 26, 36, 1),
      textFg: Color.fromRGBO(205, 206, 207, 1),
      tabBarBg: Color.fromRGBO(15, 21, 29, 1),
      statusBg: Color.fromRGBO(19, 26, 36, 1),
      accent: Color.fromRGBO(130, 170, 255, 1),
      isDark: true,
    ),
    StudioTheme(
      name: 'Ayu Mirage',
      bg: Color.fromRGBO(31, 36, 48, 1),
      gutterBg: Color.fromRGBO(23, 27, 36, 1),
      textFg: Color.fromRGBO(204, 202, 194, 1),
      tabBarBg: Color.fromRGBO(19, 23, 31, 1),
      statusBg: Color.fromRGBO(23, 27, 36, 1),
      accent: Color.fromRGBO(255, 204, 102, 1),
      isDark: true,
    ),
    StudioTheme(
      name: 'Everforest Dark',
      bg: Color.fromRGBO(45, 53, 59, 1),
      gutterBg: Color.fromRGBO(35, 42, 46, 1),
      textFg: Color.fromRGBO(211, 198, 170, 1),
      tabBarBg: Color.fromRGBO(30, 36, 40, 1),
      statusBg: Color.fromRGBO(35, 42, 46, 1),
      accent: Color.fromRGBO(167, 192, 128, 1),
      isDark: true,
    ),
    StudioTheme(
      name: 'Oxocarbon Dark',
      bg: Color.fromRGBO(22, 22, 22, 1),
      gutterBg: Color.fromRGBO(15, 15, 15, 1),
      textFg: Color.fromRGBO(242, 244, 248, 1),
      tabBarBg: Color.fromRGBO(11, 11, 11, 1),
      statusBg: Color.fromRGBO(15, 15, 15, 1),
      accent: Color.fromRGBO(255, 126, 182, 1),
      isDark: true,
    ),
  ];

  static StudioTheme byIndex(int idx) => all[idx % all.length];
}
