import 'package:flutter/material.dart';

/// The single source of truth for IrriKart's colour palette.
///
/// **This is the one file to edit when the brand palette changes.** Nothing
/// else in the app should declare a raw [Color]; everything resolves through
/// here, [AppTheme], or `context.colors`.
///
/// Plum theme built from the client-supplied brand hex #740D63 (hue ~310°).
/// [forest] is that exact colour (the deep "ink" for CTAs, nav bar, hero);
/// [primary], [secondary] and [tertiary] are lighter/shifted shades of the same
/// hue so the whole app reads as one family. Neutrals carry a faint plum tint.
/// Semantic colours (success green, warning, error, info) are unchanged.
///
/// Light mode only. Dark mode keeps the original green brand: see the
/// `green*` constants and the dark surfaces below (from theme_backup_green/).
abstract final class AppColors {
  // ---------------------------------------------------------------------
  // Brand
  // ---------------------------------------------------------------------

  /// Bright plum accent. Dark mode uses [primaryLight] as its CTA colour.
  static const Color primary = Color(0xFFBF40AA);
  static const Color primaryDark = Color(0xFFA3298F);
  static const Color primaryLight = Color(0xFFDA81CB);

  /// Client brand plum (#740D63) — the "ink" colour for CTAs, the sign-in
  /// hero, the nav bar and selected states. Name kept for call-site stability.
  static const Color forest = Color(0xFF740D63);
  static const Color forestDark = Color(0xFF530946);

  /// Tonal ramp, used for tinted surfaces and the MaterialColor swatch.
  static const MaterialColor primarySwatch = MaterialColor(0xFFBF40AA, {
    50: Color(0xFFFAEFF9),
    100: Color(0xFFF5DBF0),
    200: Color(0xFFEABDE3),
    300: Color(0xFFDA95CE),
    400: Color(0xFFCA72BB),
    500: Color(0xFFBF40AA),
    600: Color(0xFFA3298F),
    700: Color(0xFF8B1878),
    800: Color(0xFF730D62),
    900: Color(0xFF530946),
  });

  /// Berry shade of the brand plum (hue shifted ~15°). Links, secondary CTAs.
  static const Color secondary = Color(0xFFA63F7B);
  static const Color secondaryDark = Color(0xFF8A2E63);
  static const Color secondaryLight = Color(0xFFDF90BE);

  /// Muted mauve, reserved for "organic"/RFQ badges — quieter than [primary].
  static const Color tertiary = Color(0xFF885A8C);
  static const Color tertiaryDark = Color(0xFF6F4573);

  // ---------------------------------------------------------------------
  // Dark-mode brand (original green). Light mode uses the plum above.
  // ---------------------------------------------------------------------

  /// Client brand green from their droplet logo (#67BD50). Dark-mode CTA.
  static const Color greenPrimary = Color(0xFF67BD50);
  static const Color greenPrimaryLight = Color(0xFF8ACD78);

  /// Deep forest green, dark-mode counterpart of [forest].
  static const Color greenForest = Color(0xFF1F5C3A);
  static const Color greenForestDark = Color(0xFF163F29);

  /// Client brand blue from their droplet logo (#00AFEF).
  static const Color greenSecondary = Color(0xFF00AFEF);
  static const Color greenSecondaryLight = Color(0xFF4FCBFA);

  /// Olive, dark-mode counterpart of [tertiary].
  static const Color greenTertiary = Color(0xFF71A600);

  /// Pale green, dark-mode counterpart of [sage] in the brand art.
  static const Color greenSage = Color(0xFFCFE3C4);

  /// Legacy alias — the theme layer historically called this `accent`.
  static const Color accent = secondary;
  static const Color accentDark = secondaryDark;

  // ---------------------------------------------------------------------
  // Neutrals
  // ---------------------------------------------------------------------

  static const Color black = Color(0xFF14171A);
  static const Color black80 = Color(0xFF43464A);
  static const Color black60 = Color(0xFF72757A);
  static const Color black40 = Color(0xFFA1A3A6);
  static const Color black20 = Color(0xFFD0D1D3);
  static const Color black10 = Color(0xFFE7E8E9);
  static const Color black5 = Color(0xFFF3F3F4);

  static const Color white = Color(0xFFFFFFFF);
  static const Color white80 = Color(0xFFCCCCCC);
  static const Color white60 = Color(0xFF999999);
  static const Color white40 = Color(0xFF666666);
  static const Color white20 = Color(0xFF333333);
  static const Color white10 = Color(0xFF191919);
  static const Color white5 = Color(0xFF0D0D0D);

  static const Color grey = Color(0xFFB7B3B7);
  static const Color greyLight = Color(0xFFF8F7F8);
  static const Color greyDark = Color(0xFF1E1A1D);

  // ---------------------------------------------------------------------
  // Surfaces
  // ---------------------------------------------------------------------

  // A faintly warm off-white page with pure-white cards on top — the card
  // edge reads without needing a shadow, which is what keeps lists calm.
  // White canvas; content separates by whitespace and soft sage tiles
  // rather than bordered boxes.
  static const Color lightBackground = Color(0xFFFFFFFF);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceVariant = Color(0xFFF6F2F5);
  static const Color lightTint = Color(0xFFF6EEF5);

  // Dark surfaces keep the original green tint.
  static const Color darkBackground = Color(0xFF0E1210);
  static const Color darkSurface = Color(0xFF161B18);
  static const Color darkSurfaceVariant = Color(0xFF1D2420);
  static const Color darkTint = Color(0xFF18211B);

  // ---------------------------------------------------------------------
  // Text & lines — light / dark
  // ---------------------------------------------------------------------

  static const Color ink = Color(0xFF1A1419);
  static const Color inkSecondary = Color(0xFF544A52);
  static const Color inkMuted = Color(0xFF8E858D);
  static const Color inkDisabled = Color(0xFFBEB7BC);
  static const Color line = Color(0xFFE7E4E7);
  static const Color lineStrong = Color(0xFFD2CBD1);
  static const Color lineSoft = Color(0xFFEEECEE);

  static const Color inkDark = Color(0xFFF2F5F3);
  static const Color inkSecondaryDark = Color(0xFFB4BDB7);
  static const Color inkMutedDark = Color(0xFF7E8882);
  static const Color inkDisabledDark = Color(0xFF4F5853);
  static const Color lineDark = Color(0xFF2A322D);
  static const Color lineStrongDark = Color(0xFF3A443E);
  static const Color lineSoftDark = Color(0xFF222925);

  // ---------------------------------------------------------------------
  // Semantic
  // ---------------------------------------------------------------------

  static const Color success = Color(0xFF16A34A);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFDC2626);
  static const Color info = Color(0xFF2563EB);

  /// Illustration accents for the geometric brand art (sun, soil/sand).
  static const Color sun = Color(0xFFF2C14E);
  static const Color sand = Color(0xFFEDE3CC);
  static const Color sage = Color(0xFFE2CADE);

  /// Star ratings.
  static const Color rating = Color(0xFFF5A524);

  /// Wishlist heart, sale badges.
  static const Color rose = Color(0xFFE5484D);

  // ---------------------------------------------------------------------
  // Domain — stock, vendor, ordering. Exposed via AppColorsExt.
  // ---------------------------------------------------------------------

  static const Color inStock = success;
  static const Color lowStock = warning;
  static const Color outOfStock = Color(0xFF9CA3AF);
  static const Color vendorBadge = Color(0xFF0F766E);
  static const Color rfqBadge = tertiary;
  static const Color organicBadge = tertiary;
}
