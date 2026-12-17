import 'package:flutter/material.dart';

/// Design tokens for Care Connect's calm, inclusive visual identity.
class Brand {
  static const indigo = Color(0xFF5546D7);
  static const violet = Color(0xFF927BFF);
  static const lilac = Color(0xFFC7BCFF);
  static const coral = Color(0xFFFF806E);
  static const ink = Color(0xFF17152F);
  static const warm = Color(0xFFFFB899);
}

class Gap {
  static const xs = 4.0, s = 8.0, m = 16.0, l = 24.0, xl = 40.0;
}

class Sem {
  const Sem(this.fg, this.bg);
  final Color fg, bg;
  static Sem success(BuildContext c) => _dark(c) ? const Sem(Color(0xFF9BE3A0), Color(0xFF173A1C)) : const Sem(Color(0xFF14501A), Color(0xFFDDF1DE));
  static Sem warning(BuildContext c) => _dark(c) ? const Sem(Color(0xFFFFD27A), Color(0xFF45330A)) : const Sem(Color(0xFF6B4300), Color(0xFFFFEBC2));
  static Sem info(BuildContext c) => _dark(c) ? const Sem(Color(0xFFA9CCF5), Color(0xFF14304F)) : const Sem(Color(0xFF0E4A82), Color(0xFFDCEBFA));
  static Sem danger(BuildContext c) => _dark(c) ? const Sem(Color(0xFFFFB4AB), Color(0xFF4A1612)) : const Sem(Color(0xFF8C1D18), Color(0xFFFCE0DD));
  static Sem neutral(BuildContext c) => _dark(c) ? const Sem(Color(0xFFD5DDD5), Color(0xFF273029)) : const Sem(Color(0xFF3B463E), Color(0xFFE9EDE6));
  static bool _dark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;
}

class _NoTransition extends PageTransitionsBuilder {
  const _NoTransition();
  @override
  Widget buildTransitions<T>(PageRoute<T> route, BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation, Widget child) => child;
}

ThemeData buildTheme(Brightness b, {required bool reduceMotion}) {
  final dark = b == Brightness.dark;
  final base = ColorScheme.fromSeed(seedColor: Brand.indigo, brightness: b);
  final scheme = dark
      ? base.copyWith(
          primary: Brand.lilac,
          onPrimary: const Color(0xFF20164E),
          primaryContainer: const Color(0xFF39306A),
          onPrimaryContainer: const Color(0xFFE7E1FF),
          surface: const Color(0xFF171626),
          onSurface: const Color(0xFFF0EFF8),
          onSurfaceVariant: const Color(0xFFC4C1D6),
          outline: const Color(0xFF8985A3),
          outlineVariant: const Color(0xFF39364D),
          error: const Color(0xFFFFB4AB),
          surfaceContainerHighest: const Color(0xFF252337),
        )
      : base.copyWith(
          primary: Brand.indigo,
          onPrimary: Colors.white,
          primaryContainer: const Color(0xFFE9E5FF),
          onPrimaryContainer: const Color(0xFF302568),
          surface: const Color(0xFFF7F6FC),
          onSurface: const Color(0xFF201F32),
          onSurfaceVariant: const Color(0xFF5F5C73),
          outline: const Color(0xFF817D98),
          outlineVariant: const Color(0xFFDFDDED),
          error: const Color(0xFFB3261E),
          surfaceContainerHighest: const Color(0xFFECEAF5),
        );
  final t = ThemeData(brightness: b, useMaterial3: true).textTheme;
  final text = t.copyWith(
    displaySmall: t.displaySmall?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.5),
    headlineMedium: t.headlineMedium?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.4),
    headlineSmall: t.headlineSmall?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.2),
    titleLarge: t.titleLarge?.copyWith(fontWeight: FontWeight.w700),
    titleMedium: t.titleMedium?.copyWith(fontWeight: FontWeight.w600),
    bodyLarge: t.bodyLarge?.copyWith(height: 1.45),
    bodyMedium: t.bodyMedium?.copyWith(height: 1.45),
  ).apply(bodyColor: scheme.onSurface, displayColor: scheme.onSurface);
  const builder = _NoTransition();
  return ThemeData(
    useMaterial3: true,
    brightness: b,
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      centerTitle: false,
      elevation: 0,
      scrolledUnderElevation: 0.5,
    ),
    cardTheme: CardThemeData(
      color: scheme.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: scheme.outlineVariant)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surface,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: scheme.outlineVariant)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: scheme.primary, width: 2)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
    ),
    textTheme: text,
    visualDensity: VisualDensity.standard,
    focusColor: scheme.primary.withValues(alpha: 0.25),
    dividerColor: scheme.outlineVariant,
    pageTransitionsTheme: reduceMotion
        ? const PageTransitionsTheme(builders: {
            TargetPlatform.android: builder,
            TargetPlatform.iOS: builder,
            TargetPlatform.windows: builder,
            TargetPlatform.linux: builder,
            TargetPlatform.macOS: builder,
          })
        : null,
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(minimumSize: const Size(64, 52), textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16))),
    outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(minimumSize: const Size(64, 52), textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16))),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(minimumSize: const Size(48, 48))),
  );
}

/// Status presentation: always an icon plus words, never colour alone.
(IconData, Sem Function(BuildContext)) statusStyle(String status) => switch (status) {
      'pending' => (Icons.hourglass_top, Sem.info),
      'accepted' => (Icons.check_circle_outline, Sem.success),
      'rerouted' => (Icons.alt_route, Sem.info),
      'attended' => (Icons.how_to_reg, Sem.success),
      'follow_up_due' => (Icons.event_repeat, Sem.warning),
      'completed' => (Icons.task_alt, Sem.success),
      'declined' => (Icons.block, Sem.danger),
      _ => (Icons.help_outline, Sem.neutral),
    };

(IconData, Sem Function(BuildContext)) serviceStatusStyle(String status) => switch (status) {
      'verified' => (Icons.verified_outlined, Sem.success),
      'pending' => (Icons.pending_outlined, Sem.warning),
      'unavailable' => (Icons.do_not_disturb_on_outlined, Sem.danger),
      _ => (Icons.edit_note, Sem.neutral),
    };
