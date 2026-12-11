import 'package:flutter/material.dart';

import 'models.dart';

class AppColors {
  static const bg = Color(0xFF0B0B0E);
  static const surface = Color(0xFF141418);
  static const surfaceHigh = Color(0xFF1D1D23);
  static const lightBg = Color(0xFFF5F3F7);
  static const lightSurface = Color(0xFFFDFCFD);
  static const lightSurfaceHigh = Color(0xFFEAE6EE);
  static const brand = Color(0xFFB8A1E3);
}

const _serifFamily = 'Georgia';
const _serifFallback = ['serif', 'Noto Serif', 'Times New Roman'];

TextStyle serif(
  double size, {
  FontWeight weight = FontWeight.w700,
  FontStyle? style,
  Color? color,
  double height = 1.08,
}) => TextStyle(
  fontFamily: _serifFamily,
  fontFamilyFallback: _serifFallback,
  fontSize: size,
  fontWeight: weight,
  fontStyle: style,
  color: color,
  height: height,
  letterSpacing: -0.4,
);

Color onColor(Color color) =>
    ThemeData.estimateBrightnessForColor(color) == Brightness.dark
    ? Colors.white
    : const Color(0xFF111114);

Color readable(Color color) => color.computeLuminance() < 0.15
    ? Color.lerp(color, Colors.white, 0.4)!
    : color;

ThemeData appTheme(Color accent, {bool dark = true}) {
  final brightness = dark ? Brightness.dark : Brightness.light;
  final onPrimary = onColor(accent);
  final surface = dark ? AppColors.surface : AppColors.lightSurface;
  final surfaceHigh = dark ? AppColors.surfaceHigh : AppColors.lightSurfaceHigh;
  final foreground = dark ? const Color(0xFFF7F5F8) : const Color(0xFF1A181D);
  final scheme = ColorScheme.fromSeed(seedColor: accent, brightness: brightness)
      .copyWith(
        primary: accent,
        onPrimary: onPrimary,
        surface: surface,
        onSurface: foreground,
        surfaceContainerHigh: surfaceHigh,
        surfaceContainerHighest: surfaceHigh,
        outlineVariant: dark
            ? const Color(0x1AFFFFFF)
            : const Color(0x241B1720),
      );
  final field = OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: BorderSide(color: scheme.outlineVariant),
  );
  return ThemeData(
    useMaterial3: true,
    splashFactory: InkRipple.splashFactory,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: dark ? AppColors.bg : AppColors.lightBg,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark
          ? Colors.white.withValues(alpha: 0.05)
          : Colors.white.withValues(alpha: 0.72),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      border: field,
      enabledBorder: field,
      focusedBorder: field.copyWith(
        borderSide: BorderSide(color: accent, width: 1.6),
      ),
      labelStyle: TextStyle(color: scheme.onSurface.withValues(alpha: 0.62)),
      floatingLabelStyle: TextStyle(
        color: dark ? readable(accent) : scheme.primary,
        fontWeight: FontWeight.w600,
      ),
      hintStyle: TextStyle(color: scheme.onSurface.withValues(alpha: 0.36)),
      prefixIconColor: scheme.onSurface.withValues(alpha: 0.56),
      suffixIconColor: scheme.onSurface.withValues(alpha: 0.56),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: accent,
        foregroundColor: onPrimary,
        disabledBackgroundColor: scheme.onSurface.withValues(alpha: 0.08),
        disabledForegroundColor: scheme.onSurface.withValues(alpha: 0.38),
        minimumSize: const Size(64, 56),
        padding: const EdgeInsets.symmetric(horizontal: 28),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: dark ? readable(accent) : scheme.primary,
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: accent,
      foregroundColor: onPrimary,
      shape: const StadiumBorder(),
      extendedTextStyle: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w700,
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: surfaceHigh,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: scheme.onSurface.withValues(alpha: 0.24),
      modalBarrierColor: const Color(0xB3000000),
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: surfaceHigh,
      contentTextStyle: TextStyle(color: foreground),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: accent,
      selectionColor: accent.withValues(alpha: 0.35),
      selectionHandleColor: accent,
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: dark ? readable(accent) : accent,
    ),
  );
}

IconData aestheticIcon(String id) => switch (id) {
  'grunge' => Icons.grain,
  'indie' => Icons.headphones,
  'rock_punk' => Icons.bolt,
  'soft_boy' => Icons.spa_outlined,
  'y2k' => Icons.auto_awesome,
  'dark_academia' => Icons.menu_book,
  'streetwear' => Icons.skateboarding,
  _ => Icons.checkroom_outlined,
};

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String formatDate(String iso) {
  final date = DateTime.tryParse(iso);
  return date == null
      ? ''
      : '${date.day} ${_months[date.month - 1]} ${date.year}';
}

String displayName(String email) {
  final name = email
      .split('@')
      .first
      .split(RegExp(r'[._\-+0-9]'))
      .firstWhere((part) => part.isNotEmpty, orElse: () => email);
  if (name.isEmpty) return 'Stylist';
  return name[0].toUpperCase() + name.substring(1);
}

/// Static gradients give the magazine-like glow without expensive blur filters.
class GlowBackground extends StatelessWidget {
  const GlowBackground({
    super.key,
    required this.color,
    this.extra = const [],
    required this.child,
  });

  final Color color;
  final List<Color> extra;
  final Widget child;

  static const _spots = [
    Alignment(1.3, -0.2),
    Alignment(-1.2, 0.9),
    Alignment(1.1, 1.2),
  ];

  Widget _glow(
    BuildContext context,
    Alignment center,
    Color color,
    double alpha,
    double radius,
  ) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Positioned.fill(
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: center,
              radius: radius,
              colors: [
                color.withValues(alpha: dark ? alpha : alpha * 0.36),
                color.withValues(alpha: 0),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: TweenAnimationBuilder<Color?>(
        tween: ColorTween(end: color),
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
        builder: (context, current, child) => Stack(
          fit: StackFit.expand,
          children: [
            _glow(
              context,
              const Alignment(-1.0, -1.1),
              current ?? color,
              0.38,
              1.1,
            ),
            for (var i = 0; i < extra.length && i < _spots.length; i++)
              _glow(context, _spots[i], extra[i], 0.2, 0.9),
            child!,
          ],
        ),
        child: child,
      ),
    );
  }
}

class GlassPanel extends StatelessWidget {
  const GlassPanel({
    super.key,
    this.padding = const EdgeInsets.all(20),
    required this.child,
  });

  final EdgeInsetsGeometry padding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: dark
            ? Colors.white.withValues(alpha: 0.06)
            : theme.colorScheme.surface.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

class Eyebrow extends StatelessWidget {
  const Eyebrow(this.text, {super.key, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w700,
        letterSpacing: 2.2,
        color:
            color ??
            Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
      ),
    );
  }
}

class StylePill extends StatelessWidget {
  const StylePill({
    super.key,
    required this.aesthetic,
    this.onTap,
    this.trailing,
  });

  final Aesthetic aesthetic;
  final VoidCallback? onTap;
  final IconData? trailing;

  @override
  Widget build(BuildContext context) {
    final color = Color(aesthetic.color);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final shape = StadiumBorder(
      side: BorderSide(color: color.withValues(alpha: 0.55)),
    );
    return Material(
      color: color.withValues(alpha: dark ? 0.16 : 0.12),
      shape: shape,
      child: InkWell(
        customBorder: shape,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 14, 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                aestheticIcon(aesthetic.id),
                size: 16,
                color: dark ? readable(color) : color,
              ),
              const SizedBox(width: 8),
              Text(
                aesthetic.name,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 6),
                Icon(
                  trailing,
                  size: 16,
                  color: Theme.of(context).colorScheme.onSurface
                      .withValues(alpha: 0.6),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class ErrorBanner extends StatelessWidget {
  const ErrorBanner(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: colors.error.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.error.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded, color: colors.error, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: colors.error, fontSize: 13.5),
            ),
          ),
        ],
      ),
    );
  }
}
