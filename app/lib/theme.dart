import 'dart:math' as math;

import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/gestures.dart' show kTouchSlop;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'core/catalog/brand_catalog.dart';
import 'core/db/tables/tables.dart';
import 'core/domain/profile_photo.dart';
import 'core/l10n/generated/app_localizations.dart';

import 'core/money/currency.dart';
import 'core/money/money.dart';

/// Plain decimal input only; grouped and mixed-separator values are ambiguous.
double? parsePositiveAmount(String text, {bool allowZero = false}) {
  final input = text.trim();
  if (!RegExp(r'^\d+(?:[.,]\d{1,2})?$').hasMatch(input)) return null;
  final value = double.tryParse(input.replaceAll(',', '.'));
  if (value == null ||
      !value.isFinite ||
      value > 90071992547409 ||
      value < 0 ||
      (!allowZero && value == 0)) {
    return null;
  }
  return value;
}

Future<bool> confirmDiscardChanges(BuildContext context,
    {required bool dirty}) async {
  if (!dirty) return true;
  final l10n = AppLocalizations.of(context);
  return await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.t('Discard changes?', 'Eldobod a módosításokat?')),
          content: Text(l10n.t('Your unsaved changes will be lost.',
              'A nem mentett módosítások elvesznek.')),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(l10n.t('Keep editing', 'Szerkesztés folytatása'))),
            TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(l10n.t('Discard', 'Eldobás'))),
          ],
        ),
      ) ??
      false;
}

String activityDisplaySummary(ActivityEvent event,
    {required String locale, required bool hideAmounts}) {
  if (!hideAmounts) return event.localizedSummary(locale);
  final hu = locale.startsWith('hu');
  return switch (event.eventType) {
    'expense_added' ||
    'income_added' ||
    'transaction_added' ||
    'transfer_added' =>
      hu ? 'Tranzakció rögzítve' : 'Transaction recorded',
    'contribution_added' ||
    'goal_milestone' =>
      hu ? 'Megtakarítás frissítve' : 'Savings updated',
    'settlement_proposed' =>
      hu ? 'Elszámolási javaslat rögzítve' : 'Settlement proposal recorded',
    'settlement_confirmed' =>
      hu ? 'Elszámolás rögzítve' : 'Settlement recorded',
    _ => hu ? 'Tevékenység rögzítve' : 'Activity recorded',
  };
}

/// Motion tokens. Built-in curves are too weak; these have intent.
abstract final class Motion {
  /// Entrances & press feedback: starts fast, feels instant.
  static const easeOut = Cubic(0.23, 1, 0.32, 1);

  /// On-screen morphing & movement.
  static const easeInOut = Cubic(0.77, 0, 0.175, 1);

  /// iOS-like sheet curve (Ionic) and its mirror for the exit.
  static const drawer = Cubic(0.32, 0.72, 0, 1);
  static const drawerExit = Cubic(1, 0, 0.68, 0.28);

  static const press = Duration(milliseconds: 140);
  static const page = Duration(milliseconds: 180);
  static const entrance = Duration(milliseconds: 220);
  static const number = Duration(milliseconds: 240);
  static const progress = Duration(milliseconds: 260);

  /// Bottom sheets: deliberate in, snappy out.
  static const sheet = AnimationStyle(
    duration: Duration(milliseconds: 300),
    reverseDuration: Duration(milliseconds: 200),
    curve: drawer,
    reverseCurve: drawerExit,
  );
}

/// Semantic colors that Material's ColorScheme has no slot for.
@immutable
class DuoColors extends ThemeExtension<DuoColors> {
  const DuoColors({
    required this.positive,
    required this.negative,
    required this.warning,
    required this.info,
    required this.muted,
    required this.hairline,
    required this.icon,
    required this.accent,
    required this.well,
    this.heroSurface = const Color(0xFF102A56),
    this.onHeroSurface = const Color(0xFFFFFFFF),
  });

  final Color positive;
  final Color negative;
  final Color warning;
  final Color info;
  final Color muted;
  final Color hairline;
  final Color icon;
  final Color accent;
  final Color well;
  final Color heroSurface;
  final Color onHeroSurface;

  @override
  DuoColors copyWith({
    Color? positive,
    Color? negative,
    Color? warning,
    Color? info,
    Color? muted,
    Color? hairline,
    Color? icon,
    Color? accent,
    Color? well,
    Color? heroSurface,
    Color? onHeroSurface,
  }) =>
      DuoColors(
        positive: positive ?? this.positive,
        negative: negative ?? this.negative,
        warning: warning ?? this.warning,
        info: info ?? this.info,
        muted: muted ?? this.muted,
        hairline: hairline ?? this.hairline,
        icon: icon ?? this.icon,
        accent: accent ?? this.accent,
        well: well ?? this.well,
        heroSurface: heroSurface ?? this.heroSurface,
        onHeroSurface: onHeroSurface ?? this.onHeroSurface,
      );

  @override
  DuoColors lerp(DuoColors? other, double t) {
    if (other == null) return this;
    return DuoColors(
      positive: Color.lerp(positive, other.positive, t)!,
      negative: Color.lerp(negative, other.negative, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      info: Color.lerp(info, other.info, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      hairline: Color.lerp(hairline, other.hairline, t)!,
      icon: Color.lerp(icon, other.icon, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      well: Color.lerp(well, other.well, t)!,
      heroSurface: Color.lerp(heroSurface, other.heroSurface, t)!,
      onHeroSurface: Color.lerp(onHeroSurface, other.onHeroSurface, t)!,
    );
  }
}

extension DuoThemeX on BuildContext {
  DuoColors get duo => Theme.of(this).extension<DuoColors>()!;
}

class _Palette {
  const _Palette({
    required this.brightness,
    required this.bg,
    required this.surface,
    required this.fill,
    required this.hairline,
    required this.outline,
    required this.ink,
    required this.muted,
    required this.positive,
    required this.negative,
    required this.negativeContainer,
    required this.warning,
    required this.info,
    required this.icon,
    required this.accent,
    required this.primaryBrand,
  });

  final Brightness brightness;
  final Color bg, surface, fill, hairline, outline, ink, muted;
  final Color positive, negative, negativeContainer, warning, info;
  final Color icon, accent, primaryBrand;

  static const light = _Palette(
    brightness: Brightness.light,
    bg: Color(0xFFF4F6FA),
    surface: Color(0xFFFFFFFF),
    fill: Color(0xFFEFF3F8),
    hairline: Color(0xFFE2E8F0),
    outline: Color(0xFFCBD5E1),
    ink: Color(0xFF0F172A),
    muted: Color(0xFF475569),
    positive: Color(0xFF047857),
    negative: Color(0xFFB91C1C),
    negativeContainer: Color(0xFFFEF2F2),
    warning: Color(0xFFB45309),
    info: Color(0xFF1D4ED8),
    icon: Color(0xFF334155),
    accent: Color(0xFF1D4ED8),
    primaryBrand: Color(0xFF1D4ED8),
  );
}

class AppTheme {
  static ThemeData light() => _build(_Palette.light);

  static ThemeData _build(_Palette p) {
    final hairline = BorderSide(color: p.hairline);
    final text = _textTheme(p);

    RoundedRectangleBorder rounded(double r,
            [BorderSide side = BorderSide.none]) =>
        RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(r), side: side);

    final scheme = ColorScheme(
      brightness: p.brightness,
      primary: p.primaryBrand,
      onPrimary: Colors.white,
      primaryContainer: const Color(0xFFE8EEFF),
      onPrimaryContainer: p.primaryBrand,
      secondary: p.primaryBrand,
      onSecondary: Colors.white,
      secondaryContainer: const Color(0xFFE8EEFF),
      onSecondaryContainer: p.primaryBrand,
      tertiary: p.warning,
      onTertiary: Colors.white,
      error: p.negative,
      onError: Colors.white,
      errorContainer: p.negativeContainer,
      onErrorContainer: p.negative,
      surface: p.surface,
      onSurface: p.ink,
      onSurfaceVariant: p.muted,
      surfaceContainerLowest: p.surface,
      surfaceContainerLow: p.bg,
      surfaceContainer: p.fill,
      surfaceContainerHigh: p.fill,
      surfaceContainerHighest: p.hairline,
      outline: p.outline,
      outlineVariant: p.hairline,
      shadow: Colors.black,
      scrim: Colors.black,
      inverseSurface: p.ink,
      onInverseSurface: p.surface,
      inversePrimary: p.accent,
      surfaceTint: Colors.transparent,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: p.brightness,
      colorScheme: scheme,
      textTheme: text,
      scaffoldBackgroundColor: p.bg,
      canvasColor: p.bg,
      dividerColor: p.hairline,
      iconTheme: IconThemeData(color: p.icon, size: 22),
      // Ripples are slow and noisy. An instant tint + scale reads as "heard you".
      splashFactory: NoSplash.splashFactory,
      highlightColor: p.ink.withValues(alpha: 0.05),
      hoverColor: p.ink.withValues(alpha: 0.03),
      focusColor: p.primaryBrand.withValues(alpha: 0.08),
      extensions: [
        DuoColors(
          positive: p.positive,
          negative: p.negative,
          warning: p.warning,
          info: p.info,
          muted: p.muted,
          hairline: p.hairline,
          icon: p.icon,
          accent: p.accent,
          well: p.fill,
          heroSurface: const Color(0xFF0F1E3A),
          onHeroSurface: Colors.white,
        ),
      ],
      pageTransitionsTheme: PageTransitionsTheme(builders: {
        for (final platform in TargetPlatform.values)
          platform: const _ReducedMotionPageTransitionsBuilder(),
      }),
      appBarTheme: AppBarTheme(
        backgroundColor: p.bg,
        foregroundColor: p.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleSpacing: 4,
        titleTextStyle: text.titleLarge?.copyWith(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
          color: p.ink,
        ),
        systemOverlayStyle: SystemUiOverlayStyle.dark,
      ),
      cardTheme: CardThemeData(
        color: p.surface,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        margin: const EdgeInsets.symmetric(vertical: 6),
        clipBehavior: Clip.antiAlias,
        shape: rounded(16, hairline),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: p.icon,
        textColor: p.ink,
        selectedColor: p.primaryBrand,
        selectedTileColor: p.primaryBrand.withValues(alpha: 0.08),
        shape: rounded(12),
        titleTextStyle: text.bodyLarge?.copyWith(fontWeight: FontWeight.w500),
        subtitleTextStyle: text.bodySmall?.copyWith(color: p.muted),
        leadingAndTrailingTextStyle:
            text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 60,
        indicatorColor: p.primaryBrand.withValues(alpha: 0.10),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(
            size: 22,
            color: s.contains(WidgetState.selected) ? p.primaryBrand : p.muted,
          ),
        ),
      ),
      drawerTheme: DrawerThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        width: 304,
        scrimColor: const Color(0xFF0F172A).withValues(alpha: 0.35),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.horizontal(right: Radius.circular(20)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.primaryBrand,
          foregroundColor: scheme.onPrimary,
          minimumSize: const Size(64, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          visualDensity: VisualDensity.standard,
          tapTargetSize: MaterialTapTargetSize.padded,
          shape: rounded(12),
          textStyle: text.labelLarge,
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: p.surface,
          foregroundColor: p.ink,
          minimumSize: const Size(64, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          visualDensity: VisualDensity.standard,
          tapTargetSize: MaterialTapTargetSize.padded,
          side: BorderSide(color: p.outline, width: 1.0),
          shape: rounded(12),
          textStyle: text.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.primaryBrand,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          visualDensity: VisualDensity.standard,
          tapTargetSize: MaterialTapTargetSize.padded,
          shape: rounded(10),
          textStyle: text.labelLarge,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: p.primaryBrand,
          foregroundColor: Colors.white,
          minimumSize: const Size(64, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: rounded(12),
          textStyle: text.labelLarge,
          elevation: 0,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
          style: IconButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: rounded(12),
      )),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: p.primaryBrand,
        foregroundColor: scheme.onPrimary,
        elevation: 2,
        focusElevation: 2,
        hoverElevation: 2,
        highlightElevation: 0,
        shape: rounded(14),
        extendedTextStyle:
            text.labelLarge?.copyWith(fontSize: 14.5, color: scheme.onPrimary),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.fill,
        floatingLabelBehavior: FloatingLabelBehavior.auto,
        contentPadding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: p.hairline, width: 1.0),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: p.hairline, width: 1.0),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: p.primaryBrand, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: p.negative, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: p.negative, width: 1.8),
        ),
        labelStyle: TextStyle(
          color: p.muted,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        floatingLabelStyle: TextStyle(
          color: p.primaryBrand,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        hintStyle: TextStyle(color: p.muted, fontSize: 14),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.surface,
        selectedColor: p.primaryBrand,
        showCheckmark: false,
        checkmarkColor: Colors.white,
        side: BorderSide(color: p.hairline, width: 1.0),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        labelPadding: const EdgeInsets.symmetric(horizontal: 4),
        labelStyle: text.labelMedium?.copyWith(
          color: WidgetStateColor.resolveWith((states) =>
              states.contains(WidgetState.selected) ? Colors.white : p.ink),
          fontWeight: FontWeight.w600,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          animationDuration: const Duration(milliseconds: 150),
          visualDensity: VisualDensity.standard,
          side: WidgetStatePropertyAll(BorderSide(color: p.hairline)),
          shape: WidgetStatePropertyAll(rounded(12)),
          textStyle: WidgetStatePropertyAll(
              text.labelLarge?.copyWith(fontSize: 13.5)),
          backgroundColor: WidgetStateProperty.resolveWith(
            (s) =>
                s.contains(WidgetState.selected) ? p.primaryBrand : p.surface,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? scheme.onPrimary : p.ink,
          ),
          iconColor: WidgetStateProperty.resolveWith(
            (s) =>
                s.contains(WidgetState.selected) ? scheme.onPrimary : p.muted,
          ),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.surface,
        modalBackgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        modalElevation: 0,
        showDragHandle: true,
        dragHandleColor: p.outline,
        dragHandleSize: const Size(36, 4),
        modalBarrierColor: const Color(0xFF0F172A).withValues(alpha: 0.45),
        clipBehavior: Clip.antiAlias,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: rounded(20, hairline),
        titleTextStyle: text.titleLarge,
        contentTextStyle: text.bodyMedium,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: p.ink,
        contentTextStyle: text.bodyMedium?.copyWith(color: p.surface),
        actionTextColor: const Color(0xFF93C5FD),
        elevation: 2,
        shape: rounded(12),
        insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: p.primaryBrand,
        linearTrackColor: p.hairline,
        linearMinHeight: 7,
        borderRadius: BorderRadius.circular(999),
        circularTrackColor: Colors.transparent,
      ),
      dividerTheme: DividerThemeData(color: p.hairline, thickness: 1, space: 1),
      tooltipTheme: TooltipThemeData(
        waitDuration: const Duration(milliseconds: 400),
        textStyle: text.labelMedium?.copyWith(color: p.surface),
        decoration: BoxDecoration(
            color: p.ink, borderRadius: BorderRadius.circular(10)),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: p.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 6,
        shadowColor: const Color(0xFF0F172A).withValues(alpha: 0.12),
        shape: rounded(12, hairline),
        textStyle: text.bodyMedium,
      ),
    );
  }

  static TextTheme _textTheme(_Palette p) {
    final typo = Typography.material2021(platform: defaultTargetPlatform);
    final base = typo.englishLike.merge(
      p.brightness == Brightness.dark ? typo.white : typo.black,
    );
    // Tabular figures everywhere: amounts line up in every list and never
    // jitter in width when they change.
    TextStyle? t(TextStyle? s, double size, FontWeight w, double ls,
            {double? h, Color? c}) =>
        s?.copyWith(
          fontSize: size,
          fontWeight: w,
          letterSpacing: ls,
          height: h,
          color: c ?? p.ink,
          fontFeatures: const [FontFeature.tabularFigures()],
        );
    const w4 = FontWeight.w400, w5 = FontWeight.w500, w6 = FontWeight.w600;
    const w7 = FontWeight.w700;
    return base.copyWith(
      displayLarge: t(base.displayLarge, 52, w7, -1.8, h: 1.05),
      displayMedium: t(base.displayMedium, 42, w7, -1.4, h: 1.05),
      displaySmall: t(base.displaySmall, 34, w7, -1.0, h: 1.1),
      headlineLarge: t(base.headlineLarge, 30, w7, -0.9, h: 1.15),
      headlineMedium: t(base.headlineMedium, 26, w7, -0.7, h: 1.15),
      headlineSmall: t(base.headlineSmall, 22, w7, -0.5, h: 1.2),
      titleLarge: t(base.titleLarge, 19, w7, -0.35, h: 1.25),
      titleMedium: t(base.titleMedium, 16, w6, -0.2, h: 1.3),
      titleSmall: t(base.titleSmall, 14, w6, -0.1, h: 1.3),
      bodyLarge: t(base.bodyLarge, 15.5, w4, -0.1, h: 1.45),
      bodyMedium: t(base.bodyMedium, 14, w4, -0.05, h: 1.45),
      bodySmall: t(base.bodySmall, 12.5, w4, 0, h: 1.4, c: p.muted),
      labelLarge: t(base.labelLarge, 14, w6, -0.1),
      labelMedium: t(base.labelMedium, 12.5, w5, 0, c: p.muted),
      labelSmall: t(base.labelSmall, 11.5, w5, 0.05, c: p.muted),
    );
  }
}

class _ReducedMotionPageTransitionsBuilder extends PageTransitionsBuilder {
  const _ReducedMotionPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
      PageRoute<T> route,
      BuildContext context,
      Animation<double> animation,
      Animation<double> secondaryAnimation,
      Widget child) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final native =
        const PageTransitionsTheme().builders[Theme.of(context).platform] ??
            const FadeUpwardsPageTransitionsBuilder();
    return native.buildTransitions(
        route, context, animation, secondaryAnimation, child);
  }
}

/// Scales its child to 0.97 while pressed. Uses a raw [Listener], so it never
/// competes with the child's own gestures; releases as soon as the pointer
/// drifts past touch slop (i.e. the user is scrolling, not pressing).
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    this.scale = 0.97,
    this.onTap,
  });

  final Widget child;
  final double scale;
  final VoidCallback? onTap;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  int? _pointer;
  Offset _origin = Offset.zero;

  void _release() {
    if (_pointer != null) setState(() => _pointer = null);
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    Widget content = AnimatedScale(
      scale: _pointer != null && !reduceMotion ? widget.scale : 1,
      duration: reduceMotion ? Duration.zero : Motion.press,
      curve: Motion.easeOut,
      child: widget.child,
    );
    if (widget.onTap != null) {
      content = Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: widget.onTap,
          focusColor:
              Theme.of(context).colorScheme.primary.withValues(alpha: 0.18),
          child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
              child: content),
        ),
      );
    }
    return Listener(
      onPointerDown: (e) {
        if (_pointer != null) return; // ignore a second finger
        _origin = e.position;
        setState(() => _pointer = e.pointer);
      },
      onPointerMove: (e) {
        if (e.pointer == _pointer &&
            (e.position - _origin).distance > kTouchSlop) {
          _release();
        }
      },
      onPointerUp: (e) => e.pointer == _pointer ? _release() : null,
      onPointerCancel: (e) => e.pointer == _pointer ? _release() : null,
      child: content,
    );
  }
}

/// Parses a `#RRGGBB` hex string safely, returning [fallback] if invalid.
Color parseHexColor(String? hex, Color fallback) {
  if (hex == null || hex.isEmpty) return fallback;
  final cleaned = hex.replaceFirst('#', '').trim();
  if (cleaned.length != 6) return fallback;
  final val = int.tryParse('FF$cleaned', radix: 16);
  return val != null ? Color(val) : fallback;
}

/// Maps stored category icon identifiers to Material rounded icons.
IconData categoryIconFor(String? key, {TxnKind? fallbackKind}) {
  return switch (key?.toLowerCase()) {
    'groceries' || 'shopping_cart' => Icons.shopping_basket_outlined,
    'dining' || 'restaurant' || 'food' => Icons.restaurant_outlined,
    'housing' || 'home' || 'rent' => Icons.home_outlined,
    'utilities' || 'bolt' || 'bills' => Icons.bolt_outlined,
    'transport' || 'directions_car' || 'car' => Icons.directions_car_outlined,
    'health' || 'favorite' || 'medical' || 'local_hospital' =>
      Icons.favorite_border_rounded,
    'entertainment' || 'celebration' || 'movie' || 'fun' =>
      Icons.celebration_outlined,
    'travel' || 'flight' => Icons.flight_outlined,
    'shopping' || 'shopping_bag' => Icons.shopping_bag_outlined,
    'subscriptions' || 'autorenew' => Icons.autorenew_rounded,
    'education' || 'school' => Icons.school_outlined,
    'salary' || 'work' || 'payments' => Icons.payments_outlined,
    'gift' || 'card_giftcard' => Icons.card_giftcard_outlined,
    'savings' || 'piggy' => Icons.savings_outlined,
    'investment' || 'trending_up' => Icons.trending_up_rounded,
    _ => switch (fallbackKind) {
        TxnKind.income => Icons.south_west_rounded,
        TxnKind.transfer => Icons.swap_horiz_rounded,
        TxnKind.expense => Icons.receipt_long_outlined,
        null => Icons.category_outlined,
      },
  };
}

/// Compact status pill; functional colors carry meaning.
typedef DuoPill = DuoBadge;

class DuoBadge extends StatelessWidget {
  const DuoBadge(
    this.label, {
    super.key,
    this.color,
    this.backgroundColor,
    this.solid = false,
  });

  final String label;
  final Color? color;
  final Color? backgroundColor;
  final bool solid;

  @override
  Widget build(BuildContext context) {
    final duo = context.duo;
    final bg = backgroundColor ??
        (solid
            ? (color ?? duo.positive)
            : (color != null ? color!.withValues(alpha: 0.12) : duo.well));
    final fg = solid
        ? ((bg.computeLuminance() + .05) / .05 >= 4.5
            ? Colors.black
            : Colors.white)
        : (color ?? Theme.of(context).colorScheme.onSurface);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: fg,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.05,
            ),
      ),
    );
  }
}

/// A crisp elevated surface card (or rich dark-navy hero card when [isHero] is true).
class DuoCard extends StatelessWidget {
  const DuoCard(
      {super.key,
      required this.child,
      this.padding = const EdgeInsets.all(18),
      this.margin = const EdgeInsets.symmetric(vertical: 6),
      this.isHero = false,
      this.onTap,
      this.color});
  final Widget child;
  final EdgeInsetsGeometry padding, margin;
  final bool isHero;
  final VoidCallback? onTap;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final duo = context.duo;
    Widget content = Padding(padding: padding, child: child);
    if (isHero) {
      content = DefaultTextStyle.merge(
          style: TextStyle(color: duo.onHeroSurface),
          child: IconTheme.merge(
              data: IconThemeData(color: duo.onHeroSurface), child: content));
    }
    final borderRadius = BorderRadius.circular(16);
    if (isHero && color == null) {
      return Padding(
        padding: margin,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF0F1E3A), Color(0xFF1A3463)],
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0F1E3A).withValues(alpha: 0.16),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Material(
            type: MaterialType.transparency,
            borderRadius: borderRadius,
            clipBehavior: Clip.antiAlias,
            child: onTap == null
                ? content
                : InkWell(
                    onTap: onTap,
                    borderRadius: borderRadius,
                    child: content),
          ),
        ),
      );
    }
    final card = Padding(
      padding: margin,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: color ?? Colors.white,
          borderRadius: borderRadius,
          border: Border.all(color: duo.hairline, width: 1),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0F172A).withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          borderRadius: borderRadius,
          clipBehavior: Clip.antiAlias,
          child: onTap == null
              ? content
              : InkWell(
                  onTap: onTap, borderRadius: borderRadius, child: content),
        ),
      ),
    );
    return onTap == null ? card : DuoTapScale(child: card);
  }
}

/// Clean white grouped section card on the soft canvas background.
class DuoSection extends StatelessWidget {
  const DuoSection(
      {super.key,
      required this.child,
      this.padding = const EdgeInsets.all(16),
      this.margin = const EdgeInsets.only(bottom: 12),
      this.onTap});
  final Widget child;
  final EdgeInsetsGeometry padding, margin;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => DuoCard(
        padding: padding,
        margin: margin,
        onTap: onTap,
        child: child,
      );
}

/// Soft tinted container for inset summary strips, highlights, and KPI groups.
class DuoWell extends StatelessWidget {
  const DuoWell(
      {super.key,
      required this.child,
      this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      this.color,
      this.borderRadius = 12});
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final double borderRadius;
  @override
  Widget build(BuildContext context) => Container(
      padding: padding,
      decoration: BoxDecoration(
          color: color ?? context.duo.well,
          borderRadius: BorderRadius.circular(borderRadius)),
      child: child);
}

/// Scannable fintech list row with leading tinted icon circle, middle text,
/// and right-aligned tabular amount (stacks only under extreme accessibility text scale).
class DuoMoneyRow extends StatelessWidget {
  const DuoMoneyRow({
    super.key,
    required this.leading,
    required this.title,
    this.subtitle,
    this.amount,
    this.amountColor,
    this.amountSubtitle,
    this.trailing,
    this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
  });

  final Widget leading;
  final String title;
  final Widget? subtitle;
  final String? amount;
  final Color? amountColor;
  final String? amountSubtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final duo = context.duo;
    final stackAmount = MediaQuery.textScalerOf(context).scale(14) >= 22;

    Widget amountBlock({required CrossAxisAlignment align}) {
      return Column(
        crossAxisAlignment: align,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (amount != null)
            Text(
              amount!,
              style: text.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: amountColor ?? Theme.of(context).colorScheme.onSurface,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          if (amountSubtitle != null) ...[
            const SizedBox(height: 2),
            Text(
              amountSubtitle!,
              style: text.labelSmall?.copyWith(color: duo.muted),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      );
    }

    final rowContent = Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          leading,
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  DefaultTextStyle.merge(
                    style: text.bodySmall?.copyWith(color: duo.muted) ??
                        TextStyle(color: duo.muted, fontSize: 12.5),
                    child: subtitle!,
                  ),
                ],
                if (stackAmount && (amount != null || amountSubtitle != null)) ...[
                  const SizedBox(height: 6),
                  amountBlock(align: CrossAxisAlignment.start),
                ],
              ],
            ),
          ),
          if (!stackAmount && (amount != null || amountSubtitle != null)) ...[
            const SizedBox(width: 12),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 150),
              child: amountBlock(align: CrossAxisAlignment.end),
            ),
          ],
          if (trailing != null) ...[
            const SizedBox(width: 4),
            trailing!,
          ],
        ],
      ),
    );

    if (onTap == null) return rowContent;
    return DuoTapScale(
      pressedScale: 0.988,
      child: InkWell(onTap: onTap, child: rowContent),
    );
  }
}

/// Formats a [Money] value with large bold main digits (tight -0.03em tracking,
/// tabular figures) and renders the currency symbol/code in muted lighter weight
/// (0.55x font size). Narrow summaries compact numbers and wrap currency.
class DuoAmount extends StatelessWidget {
  const DuoAmount({
    super.key,
    required this.money,
    this.locale = 'hu',
    this.hideAmounts = false,
    this.compact = false,
    this.animate = false,
    this.fontSize = 36,
    this.color,
    this.currencyColor,
    this.alignment = Alignment.centerLeft,
  });

  final Money money;
  final String locale;
  final bool hideAmounts;
  final bool compact;
  final bool animate;
  final double fontSize;
  final Color? color;
  final Color? currencyColor;
  final AlignmentGeometry alignment;

  Widget _buildFormatted(BuildContext context, int minor) {
    final duo = context.duo;
    final mainColor = color ?? Theme.of(context).colorScheme.onSurface;
    final subColor = currencyColor ?? (color ?? duo.muted);
    final symbol = money.currency.symbol;

    final mainStyle = TextStyle(
      fontSize: fontSize,
      fontWeight: FontWeight.w700,
      letterSpacing: fontSize * -0.03,
      height: 1.08,
      color: mainColor,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final subStyle = TextStyle(
      fontSize: fontSize * 0.52,
      fontWeight: FontWeight.w500,
      letterSpacing: -0.2,
      height: 1.08,
      color: subColor,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    final m = Money(minor, money.currency);
    final numPart =
        hideAmounts ? '••••' : m.formatNumber(locale: locale, compact: compact);
    final suffixCurrency =
        locale.startsWith('hu') || money.currency != CurrencyCode.eur;
    return Semantics(
      label: hideAmounts
          ? (locale.startsWith('hu') ? 'Összeg elrejtve' : 'Amount hidden')
          : money.format(locale: locale),
      excludeSemantics: true,
      child: LayoutBuilder(builder: (context, constraints) {
        var displayed = numPart;
        final painter = TextPainter(
            text: TextSpan(text: numPart, style: mainStyle),
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context))
          ..layout();
        if (!hideAmounts && painter.width > constraints.maxWidth) {
          displayed = m.formatNumber(locale: locale, compact: true);
        }
        painter.dispose();
        return Align(
          alignment: alignment,
          child: Text.rich(TextSpan(
              children: suffixCurrency
                  ? [
                      TextSpan(text: displayed, style: mainStyle),
                      TextSpan(text: ' $symbol', style: subStyle)
                    ]
                  : [
                      TextSpan(text: '$symbol ', style: subStyle),
                      TextSpan(text: displayed, style: mainStyle)
                    ])),
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (!animate || reduceMotion || hideAmounts) {
      return _buildFormatted(context, money.amountMinor);
    }
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: money.amountMinor.toDouble()),
      duration: const Duration(milliseconds: 240),
      curve: Motion.easeOut,
      builder: (context, value, _) => _buildFormatted(context, value.round()),
    );
  }
}

/// Compact circle glyph with at least 48px interactive bounds.
class DuoCircleButton extends StatelessWidget {
  const DuoCircleButton({
    super.key,
    required this.icon,
    this.onTap,
    this.tooltip,
    this.size = 40,
    this.iconColor,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final String? tooltip;
  final double size;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final duo = context.duo;
    Widget btn = Pressable(
      onTap: onTap,
      child: Container(
        width: math.max(48, size),
        height: math.max(48, size),
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: duo.hairline, width: 1.0),
        ),
        alignment: Alignment.center,
        child: Icon(icon, size: size * 0.48, color: iconColor ?? duo.icon),
      ),
    );
    if (tooltip != null && tooltip!.isNotEmpty) {
      btn = Tooltip(message: tooltip!, child: btn);
    }
    return btn;
  }
}

/// Clean section header row with title and optional tappable trailing action.
class DuoSectionHeader extends StatelessWidget {
  const DuoSectionHeader({
    super.key,
    required this.title,
    this.trailingLabel,
    this.onTap,
    this.trailing,
  });

  final String title;
  final String? trailingLabel;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Text(
            title,
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 8),
          trailing!,
        ] else if (onTap != null)
          TextButton(
            onPressed: onTap,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              minimumSize: const Size(48, 48),
            ),
            child: Text(
              trailingLabel ??
                  (Localizations.localeOf(context).languageCode == 'hu'
                      ? 'Összes'
                      : 'View all'),
              style: textTheme.labelMedium?.copyWith(
                color: scheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );
  }
}

/// Semicircular progress gauge with a single functional accent color.
class DuoGauge extends StatelessWidget {
  const DuoGauge({
    super.key,
    required this.progress,
    this.size = 160,
    this.strokeWidth = 14,
    this.trackColor,
    this.child,
  });

  final double progress;
  final double size;
  final double strokeWidth;
  final Color? trackColor;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final duo = context.duo;
    final clamped = progress.clamp(0.0, 1.0);
    return SizedBox(
      width: size,
      height: size * 0.78,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(size, size * 0.78),
            painter: _DuoGaugePainter(
              progress: clamped,
              strokeWidth: strokeWidth,
              trackColor: trackColor ?? duo.hairline,
              startColor: duo.info,
              endColor: duo.info,
            ),
          ),
          if (child != null)
            Padding(
              padding: EdgeInsets.only(top: size * 0.12),
              child: child,
            ),
        ],
      ),
    );
  }
}

class _DuoGaugePainter extends CustomPainter {
  const _DuoGaugePainter({
    required this.progress,
    required this.strokeWidth,
    required this.trackColor,
    required this.startColor,
    required this.endColor,
  });

  final double progress;
  final double strokeWidth;
  final Color trackColor;
  final Color startColor;
  final Color endColor;

  @override
  void paint(Canvas canvas, Size size) {
    const startAngle = 150 * math.pi / 180; // 150°
    const totalSweep = 240 * math.pi / 180; // 240°
    final radius = (math.min(size.width, size.height * 1.22) - strokeWidth) / 2;
    final center = Offset(size.width / 2, radius + strokeWidth / 2 + 4);
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, startAngle, totalSweep, false, trackPaint);

    if (progress > 0.005) {
      final activeSweep = totalSweep * progress;
      final gradient = SweepGradient(
        startAngle: 0,
        endAngle: math.pi * 2,
        colors: [startColor, endColor, startColor],
        stops: const [0.0, 0.7, 1.0],
        transform: const GradientRotation(startAngle),
      );
      final activePaint = Paint()
        ..shader = gradient.createShader(rect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(rect, startAngle, activeSweep, false, activePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _DuoGaugePainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.trackColor != trackColor;
}

/// Tinted circular icon container for instant visual scannability.
class DuoIconBox extends StatelessWidget {
  const DuoIconBox(
    this.icon, {
    super.key,
    this.color,
    this.backgroundColor,
    this.size = 38,
  });

  final IconData icon;
  final Color? color;
  final Color? backgroundColor;
  final double size;

  @override
  Widget build(BuildContext context) {
    final duo = context.duo;
    final fg = color ?? duo.info;
    final bg = backgroundColor ?? fg.withValues(alpha: 0.11);
    final boxSize = size < 32 ? 34.0 : size;
    return Container(
      width: boxSize,
      height: boxSize,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: boxSize * 0.52, color: fg),
    );
  }
}

/// Category, account, or merchant avatar: renders official brand logos when
/// recognized, bespoke generated 3D place icons for categories/accounts, and
/// crisp vector or monogram fallbacks otherwise.
class MerchantAvatar extends StatelessWidget {
  const MerchantAvatar({
    super.key,
    this.name,
    this.category,
    this.icon,
    this.customColor,
    this.size = 40,
    this.brandKind,
    this.assetPath,
    this.use3DIcon = true,
  });

  final String? name;
  final String? category;
  final IconData? icon;
  final Color? customColor;
  final double size;
  final BrandKind? brandKind;
  final String? assetPath;
  final bool use3DIcon;

  static String _monogram(String text) {
    final cleaned = text.trim();
    if (cleaned.isEmpty) return 'TX';
    final parts = cleaned.split(RegExp(r'\s+'));
    if (parts.length >= 2 && parts[0].isNotEmpty && parts[1].isNotEmpty) {
      return (parts[0][0] + parts[1][0]).toUpperCase();
    }
    return cleaned.substring(0, cleaned.length >= 2 ? 2 : 1).toUpperCase();
  }

  static String? _assetFromIcon(IconData? icon) {
    if (icon == null) return null;
    if (icon == Icons.shopping_basket_outlined) {
      return 'assets/icons/groceries.png';
    }
    if (icon == Icons.home_outlined) return 'assets/icons/housing.png';
    if (icon == Icons.bolt_outlined) return 'assets/icons/utilities.png';
    if (icon == Icons.restaurant_outlined) return 'assets/icons/dining.png';
    if (icon == Icons.directions_car_outlined) {
      return 'assets/icons/transport.png';
    }
    if (icon == Icons.favorite_border_rounded) return 'assets/icons/health.png';
    if (icon == Icons.celebration_outlined ||
        icon == Icons.movie_outlined ||
        icon == Icons.card_giftcard_outlined) {
      return 'assets/icons/entertainment.png';
    }
    if (icon == Icons.payments_outlined) return 'assets/icons/salary.png';
    if (icon == Icons.savings_outlined) return 'assets/icons/savings.png';
    if (icon == Icons.account_balance_outlined) return 'assets/icons/bank.png';
    if (icon == Icons.credit_card_outlined) return 'assets/icons/card.png';
    if (icon == Icons.account_balance_wallet_outlined) {
      return 'assets/icons/cash.png';
    }
    if (icon == Icons.flight_outlined) return 'assets/icons/travel.png';
    if (icon == Icons.trending_up_rounded) {
      return 'assets/icons/investment.png';
    }
    if (icon == Icons.shopping_bag_outlined) return 'assets/icons/shopping.png';
    if (icon == Icons.autorenew_rounded) {
      return 'assets/icons/subscriptions.png';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final duo = context.duo;
    final fg = customColor ?? duo.info;
    final bg = fg.withValues(alpha: 0.11);

    // 1. Official bank or merchant logo badge if matched by name
    if (name != null && name!.trim().isNotEmpty) {
      final matched = brandKind == BrandKind.bank
          ? BrandCatalog.matchBank(name)
          : brandKind == BrandKind.merchant
              ? BrandCatalog.matchMerchant(name)
              : (BrandCatalog.matchMerchant(name) ??
                  BrandCatalog.matchBank(name));
      if (matched != null) {
        return BrandLogoBadge(brand: matched, size: size);
      }
    }

    // 2. Bespoke generated 3D icon for categories & money places
    final resolvedAsset = assetPath ??
        (use3DIcon
            ? (CustomPlaceIcons.assetForCategoryKey(category) ??
                _assetFromIcon(icon))
            : null);
    if (resolvedAsset != null) {
      return Custom3DIconBadge(
        assetPath: resolvedAsset,
        tintColor: fg,
        fallbackIcon: icon ?? Icons.category_outlined,
        size: size,
      );
    }

    // 3. Clean tinted vector icon
    if (icon != null) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: bg,
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: Icon(icon, size: size * 0.5, color: fg),
      );
    }

    // 4. Monogram fallback
    final label = name?.trim().isNotEmpty == true ? name! : (category ?? 'Tx');
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
      ),
      child: Text(
        _monogram(label),
        style: TextStyle(
          color: fg,
          fontSize: size * 0.36,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
      ),
    );
  }
}

/// Clean user avatar representing a Man, Woman, initials, or custom profile image.
class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    this.avatarType = 'man',
    this.avatarUrl,
    this.name,
    this.size = 44,
    this.color,
  });

  final String? avatarType; // 'man', 'woman', 'image'
  final String? avatarUrl;
  final String? name;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final duo = context.duo;
    final iconColor = color ?? duo.info;
    final bg = iconColor.withValues(alpha: 0.12);

    Widget fallback() => Container(
        color: bg,
        alignment: Alignment.center,
        child: avatarType == 'initials'
            ? Text(
                (name?.trim().isNotEmpty ?? false)
                    ? name!.trim().characters.first.toUpperCase()
                    : '?',
                style: TextStyle(
                    color: iconColor,
                    fontSize: size * .42,
                    fontWeight: FontWeight.w700))
            : Icon(Icons.person_outline, size: size * .56, color: iconColor));
    if (avatarType == 'initials' || avatarType == 'image') {
      final photo =
          avatarType == 'image' ? decodeProfilePhoto(avatarUrl) : null;
      final uri = Uri.tryParse(avatarUrl ?? '');
      final valid = uri != null &&
          (uri.scheme == 'https' || uri.scheme == 'http') &&
          uri.host.isNotEmpty;
      return ClipOval(
          child: SizedBox(
              width: size,
              height: size,
              child: photo != null
                  ? Image.memory(photo,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => fallback())
                  : avatarType == 'image' && valid
                      ? Image.network(avatarUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => fallback(),
                          loadingBuilder: (_, child, progress) =>
                              progress == null ? child : fallback())
                      : fallback()));
    }

    final icon =
        (avatarType == 'woman') ? Icons.face_3_outlined : Icons.face_outlined;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        border: Border.all(color: iconColor.withValues(alpha: 0.22), width: 1.0),
      ),
      child: Center(
        child: Icon(icon, size: size * 0.58, color: iconColor),
      ),
    );
  }
}

/// Smooth animated capsule progress bar (GPU-friendly, respects reduced motion).
class DuoProgressBar extends StatelessWidget {
  const DuoProgressBar({
    super.key,
    double? progress,
    double? value,
    this.color,
    this.backgroundColor,
    this.height = 8,
  }) : progress = progress ?? value ?? 0.0;

  final double progress;
  final Color? color;
  final Color? backgroundColor;
  final double height;

  @override
  Widget build(BuildContext context) {
    final duo = context.duo;
    final barColor = color ?? duo.positive;
    final trackColor = backgroundColor ?? duo.hairline;
    final clamped = progress.clamp(0.0, 1.0);
    final reduce = MediaQuery.disableAnimationsOf(context);

    Widget buildBar(double factor) => Container(
          height: height,
          decoration: BoxDecoration(
            color: trackColor,
            borderRadius: BorderRadius.circular(height / 2),
          ),
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: factor,
            child: Container(
              decoration: BoxDecoration(
                color: barColor,
                borderRadius: BorderRadius.circular(height / 2),
              ),
            ),
          ),
        );

    if (reduce) return buildBar(clamped);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: clamped),
      duration: Motion.progress,
      curve: Motion.easeOut,
      builder: (_, value, __) => buildBar(value),
    );
  }
}

/// Tactile press-scale wrapper (`1.0 -> 0.985`, `140ms`, `Motion.easeOut`).
/// Respects reduced motion and preserves child InkWell/focus semantics.
class DuoTapScale extends StatefulWidget {
  const DuoTapScale({
    super.key,
    required this.child,
    this.enabled = true,
    this.pressedScale = 0.982,
  });

  final Widget child;
  final bool enabled;
  final double pressedScale;

  @override
  State<DuoTapScale> createState() => _DuoTapScaleState();
}

class _DuoTapScaleState extends State<DuoTapScale> {
  bool _down = false;

  void _setDown(bool value) {
    if (_down == value || !mounted) return;
    setState(() => _down = value);
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled || MediaQuery.disableAnimationsOf(context)) {
      return widget.child;
    }
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _setDown(true),
      onPointerUp: (_) => _setDown(false),
      onPointerCancel: (_) => _setDown(false),
      child: AnimatedScale(
        scale: _down ? widget.pressedScale : 1.0,
        duration: Motion.press,
        curve: Motion.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// Subtle GPU-composited entrance animation (`opacity` + `translateY(8)` +
/// `scale(0.98 -> 1.0)`) with optional stagger index. Instant under reduced motion.
class DuoEntrance extends StatefulWidget {
  const DuoEntrance({
    super.key,
    required this.child,
    this.index = 0,
  });

  final Widget child;
  final int index;

  @override
  State<DuoEntrance> createState() => _DuoEntranceState();
}

class _DuoEntranceState extends State<DuoEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _curved;

  @override
  void initState() {
    super.initState();
    final delayMs = (widget.index * 35).clamp(0, 140);
    final totalMs = Motion.entrance.inMilliseconds + delayMs;
    _ctrl = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: totalMs),
    );
    final start = delayMs / totalMs;
    _curved = CurvedAnimation(
      parent: _ctrl,
      curve: Interval(start, 1.0, curve: Motion.easeOut),
    );
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    return AnimatedBuilder(
      animation: _curved,
      child: widget.child,
      builder: (context, child) {
        final t = _curved.value;
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, (1 - t) * 8),
            child: Transform.scale(
              scale: 0.98 + 0.02 * t,
              child: child,
            ),
          ),
        );
      },
    );
  }
}

/// Smooth `180ms` pop-in switcher for live brand logo previews when picking a bank or merchant.
class AnimatedBrandAvatar extends StatelessWidget {
  const AnimatedBrandAvatar({
    super.key,
    required this.child,
    required this.transitionKey,
  });

  final Widget child;
  final Object transitionKey;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return AnimatedSwitcher(
      duration: Motion.page,
      switchInCurve: Motion.easeOut,
      switchOutCurve: Motion.easeOut,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.92, end: 1.0).animate(animation),
          child: child,
        ),
      ),
      child: KeyedSubtree(
        key: ValueKey(transitionKey),
        child: child,
      ),
    );
  }
}
