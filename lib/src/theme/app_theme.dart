// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../domain/entities/expense_entities.dart';
import '../domain/sms/sms_filter.dart';

/// Density-driven spacing and sizing tokens exposed as a [ThemeExtension].
@immutable
class AppDensityTheme extends ThemeExtension<AppDensityTheme> {
  const AppDensityTheme({
    required this.density,
    required this.listTilePadding,
    required this.cardPadding,
    required this.bubblePadding,
    required this.sectionSpacing,
    required this.itemSpacing,
    required this.avatarRadius,
  });

  factory AppDensityTheme.fromDensity(UiDensity density) {
    switch (density) {
      case UiDensity.compact:
        return const AppDensityTheme(
          density: UiDensity.compact,
          listTilePadding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          cardPadding: EdgeInsets.all(10),
          bubblePadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          sectionSpacing: 12,
          itemSpacing: 6,
          avatarRadius: 18,
        );
      case UiDensity.comfortable:
        return const AppDensityTheme(
          density: UiDensity.comfortable,
          listTilePadding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          cardPadding: EdgeInsets.all(14),
          bubblePadding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          sectionSpacing: 16,
          itemSpacing: 10,
          avatarRadius: 21,
        );
      case UiDensity.cozy:
        return const AppDensityTheme(
          density: UiDensity.cozy,
          listTilePadding: EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          cardPadding: EdgeInsets.all(18),
          bubblePadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          sectionSpacing: 22,
          itemSpacing: 14,
          avatarRadius: 24,
        );
    }
  }

  final UiDensity density;
  final EdgeInsets listTilePadding;
  final EdgeInsets cardPadding;
  final EdgeInsets bubblePadding;
  final double sectionSpacing;
  final double itemSpacing;
  final double avatarRadius;

  @override
  AppDensityTheme copyWith({
    UiDensity? density,
    EdgeInsets? listTilePadding,
    EdgeInsets? cardPadding,
    EdgeInsets? bubblePadding,
    double? sectionSpacing,
    double? itemSpacing,
    double? avatarRadius,
  }) {
    return AppDensityTheme(
      density: density ?? this.density,
      listTilePadding: listTilePadding ?? this.listTilePadding,
      cardPadding: cardPadding ?? this.cardPadding,
      bubblePadding: bubblePadding ?? this.bubblePadding,
      sectionSpacing: sectionSpacing ?? this.sectionSpacing,
      itemSpacing: itemSpacing ?? this.itemSpacing,
      avatarRadius: avatarRadius ?? this.avatarRadius,
    );
  }

  @override
  AppDensityTheme lerp(ThemeExtension<AppDensityTheme>? other, double t) {
    if (other is! AppDensityTheme) return this;
    return AppDensityTheme(
      density: t < 0.5 ? density : other.density,
      listTilePadding:
          EdgeInsets.lerp(listTilePadding, other.listTilePadding, t)!,
      cardPadding: EdgeInsets.lerp(cardPadding, other.cardPadding, t)!,
      bubblePadding: EdgeInsets.lerp(bubblePadding, other.bubblePadding, t)!,
      sectionSpacing:
          sectionSpacing + (other.sectionSpacing - sectionSpacing) * t,
      itemSpacing: itemSpacing + (other.itemSpacing - itemSpacing) * t,
      avatarRadius: avatarRadius + (other.avatarRadius - avatarRadius) * t,
    );
  }
}

/// Semantic colors for financial cashflow states and SMS tab categories.
@immutable
class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  const AppSemanticColors({
    required this.spend,
    required this.spendContainer,
    required this.income,
    required this.incomeContainer,
    required this.transfer,
    required this.transferContainer,
    required this.otp,
    required this.otpContainer,
    required this.promo,
    required this.promoContainer,
    required this.warning,
    required this.warningContainer,
  });

  static const AppSemanticColors lightDefaults = AppSemanticColors(
    spend: Color(0xFFB3261E),
    spendContainer: Color(0xFFF9DEDC),
    income: Color(0xFF146C2E),
    incomeContainer: Color(0xFFC4EED0),
    transfer: Color(0xFF00639B),
    transferContainer: Color(0xFFCDE5FF),
    otp: Color(0xFF006A6A),
    otpContainer: Color(0xFFCCE8E8),
    promo: Color(0xFF6750A4),
    promoContainer: Color(0xFFEADDFF),
    warning: Color(0xFF8C5000),
    warningContainer: Color(0xFFFFDDB3),
  );

  static const AppSemanticColors darkDefaults = AppSemanticColors(
    spend: Color(0xFFF2B8B5),
    spendContainer: Color(0xFF601410),
    income: Color(0xFF6DD58C),
    incomeContainer: Color(0xFF0A3818),
    transfer: Color(0xFF93CCFF),
    transferContainer: Color(0xFF003355),
    otp: Color(0xFF80D4D4),
    otpContainer: Color(0xFF004F4F),
    promo: Color(0xFFD0BCFF),
    promoContainer: Color(0xFF4F378B),
    warning: Color(0xFFFFB961),
    warningContainer: Color(0xFF4B2800),
  );

  final Color spend;
  final Color spendContainer;
  final Color income;
  final Color incomeContainer;
  final Color transfer;
  final Color transferContainer;
  final Color otp;
  final Color otpContainer;
  final Color promo;
  final Color promoContainer;
  final Color warning;
  final Color warningContainer;

  @override
  AppSemanticColors copyWith({
    Color? spend,
    Color? spendContainer,
    Color? income,
    Color? incomeContainer,
    Color? transfer,
    Color? transferContainer,
    Color? otp,
    Color? otpContainer,
    Color? promo,
    Color? promoContainer,
    Color? warning,
    Color? warningContainer,
  }) {
    return AppSemanticColors(
      spend: spend ?? this.spend,
      spendContainer: spendContainer ?? this.spendContainer,
      income: income ?? this.income,
      incomeContainer: incomeContainer ?? this.incomeContainer,
      transfer: transfer ?? this.transfer,
      transferContainer: transferContainer ?? this.transferContainer,
      otp: otp ?? this.otp,
      otpContainer: otpContainer ?? this.otpContainer,
      promo: promo ?? this.promo,
      promoContainer: promoContainer ?? this.promoContainer,
      warning: warning ?? this.warning,
      warningContainer: warningContainer ?? this.warningContainer,
    );
  }

  @override
  AppSemanticColors lerp(ThemeExtension<AppSemanticColors>? other, double t) {
    if (other is! AppSemanticColors) return this;
    return AppSemanticColors(
      spend: Color.lerp(spend, other.spend, t)!,
      spendContainer: Color.lerp(spendContainer, other.spendContainer, t)!,
      income: Color.lerp(income, other.income, t)!,
      incomeContainer: Color.lerp(incomeContainer, other.incomeContainer, t)!,
      transfer: Color.lerp(transfer, other.transfer, t)!,
      transferContainer:
          Color.lerp(transferContainer, other.transferContainer, t)!,
      otp: Color.lerp(otp, other.otp, t)!,
      otpContainer: Color.lerp(otpContainer, other.otpContainer, t)!,
      promo: Color.lerp(promo, other.promo, t)!,
      promoContainer: Color.lerp(promoContainer, other.promoContainer, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningContainer:
          Color.lerp(warningContainer, other.warningContainer, t)!,
    );
  }
}

/// Deterministic avatar styling for a sender address or contact.
@immutable
class SenderAvatarStyle {
  const SenderAvatarStyle({
    required this.backgroundColor,
    required this.foregroundColor,
    required this.initials,
    required this.isBusiness,
  });

  final Color backgroundColor;
  final Color foregroundColor;
  final String initials;
  final bool isBusiness;
}

/// Named seed color option for Material 3 theme customization.
@immutable
class SeedColorOption {
  const SeedColorOption({
    required this.name,
    required this.color,
  });

  final String name;
  final Color color;
}

/// Application Material 3 theme factory, density tokens, and deterministic avatars.
abstract final class AppTheme {
  static const Color defaultSeedColor = Color(0xFF00677F);
  static const Color dynamicSeedColor = Color(0xFF1B6EF3);

  static const List<SeedColorOption> seedOptions = <SeedColorOption>[
    SeedColorOption(name: 'Ocean Teal', color: Color(0xFF00677F)),
    SeedColorOption(name: 'Cobalt Blue', color: Color(0xFF1B6EF3)),
    SeedColorOption(name: 'Emerald Mint', color: Color(0xFF146C2E)),
    SeedColorOption(name: 'Royal Indigo', color: Color(0xFF4F46E5)),
    SeedColorOption(name: 'Terracotta', color: Color(0xFFB84A27)),
    SeedColorOption(name: 'Plum Berry', color: Color(0xFF8E24AA)),
  ];

  static const List<Color> _businessAvatarPaletteLight = <Color>[
    Color(0xFF0B57D0),
    Color(0xFF006A6A),
    Color(0xFF146C2E),
    Color(0xFF7D2AE8),
    Color(0xFFB3261E),
    Color(0xFFC25E00),
    Color(0xFF00639B),
    Color(0xFF8E24AA),
    Color(0xFF2E7D32),
    Color(0xFFD84315),
    Color(0xFF283593),
    Color(0xFF00838F),
  ];

  static const List<Color> _businessAvatarPaletteDark = <Color>[
    Color(0xFF4C8DF6),
    Color(0xFF4DB6AC),
    Color(0xFF5BB974),
    Color(0xFFA97BFF),
    Color(0xFFE57373),
    Color(0xFFFFB74D),
    Color(0xFF4FC3F7),
    Color(0xFFBA68C8),
    Color(0xFF81C784),
    Color(0xFFFF8A65),
    Color(0xFF7986CB),
    Color(0xFF4DD0E1),
  ];

  static ThemeData light({
    Color? seedColor,
    bool useDynamicColor = true,
    UiDensity density = UiDensity.comfortable,
  }) {
    final effectiveSeed =
        useDynamicColor ? dynamicSeedColor : (seedColor ?? defaultSeedColor);
    final colorScheme = ColorScheme.fromSeed(
      seedColor: effectiveSeed,
      brightness: Brightness.light,
    );
    return _buildTheme(
      colorScheme: colorScheme,
      density: density,
      semantics: AppSemanticColors.lightDefaults,
    );
  }

  static ThemeData dark({
    Color? seedColor,
    bool useDynamicColor = true,
    UiDensity density = UiDensity.comfortable,
  }) {
    final effectiveSeed =
        useDynamicColor ? dynamicSeedColor : (seedColor ?? defaultSeedColor);
    final colorScheme = ColorScheme.fromSeed(
      seedColor: effectiveSeed,
      brightness: Brightness.dark,
    );
    return _buildTheme(
      colorScheme: colorScheme,
      density: density,
      semantics: AppSemanticColors.darkDefaults,
    );
  }

  static ThemeData _buildTheme({
    required ColorScheme colorScheme,
    required UiDensity density,
    required AppSemanticColors semantics,
  }) {
    final isDark = colorScheme.brightness == Brightness.dark;
    final densityTheme = AppDensityTheme.fromDensity(density);
    final visualDensity = switch (density) {
      UiDensity.compact => VisualDensity.compact,
      UiDensity.comfortable => VisualDensity.standard,
      UiDensity.cozy => VisualDensity.comfortable,
    };

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      visualDensity: visualDensity,
      scaffoldBackgroundColor: colorScheme.surface,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 2,
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: isDark
            ? colorScheme.surfaceContainerLow
            : colorScheme.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.6),
          ),
        ),
        margin: EdgeInsets.zero,
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surfaceContainerHigh.withValues(alpha: 0.7),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        elevation: 2,
        indicatorColor: colorScheme.secondaryContainer,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
      extensions: <ThemeExtension<dynamic>>[
        densityTheme,
        semantics,
      ],
    );
  }

  /// Generates a deterministic vibrant color avatar and clean initials for a
  /// sender ID (such as `AX-HDFCBK` or `VM-SBIUPI`) or personal contact.
  static SenderAvatarStyle avatarStyleFor(
    String address, {
    String? contactName,
    Brightness brightness = Brightness.light,
  }) {
    final trimmedAddress = address.trim();
    final isBusiness = SmsFilter.isAlphanumericSender(trimmedAddress);
    final brand = SmsFilter.extractSenderBrand(trimmedAddress);
    final keySource = isBusiness
        ? brand
        : (contactName != null && contactName.trim().isNotEmpty
            ? contactName.trim().toUpperCase()
            : trimmedAddress.toUpperCase());

    final hash = _fnv1a32(keySource.isEmpty ? 'SCROLL' : keySource);
    final palette = brightness == Brightness.dark
        ? _businessAvatarPaletteDark
        : _businessAvatarPaletteLight;
    final bg = palette[hash % palette.length];
    final fg = ThemeData.estimateBrightnessForColor(bg) == Brightness.dark
        ? Colors.white
        : Colors.black87;

    final initials = _deriveInitials(
      address: trimmedAddress,
      contactName: contactName,
      brand: brand,
      isBusiness: isBusiness,
    );

    return SenderAvatarStyle(
      backgroundColor: bg,
      foregroundColor: fg,
      initials: initials,
      isBusiness: isBusiness,
    );
  }

  static String _deriveInitials({
    required String address,
    required String? contactName,
    required String brand,
    required bool isBusiness,
  }) {
    final name = contactName?.trim() ?? '';
    if (name.isNotEmpty) {
      final words = name
          .split(RegExp(r'\s+'))
          .where((w) => w.isNotEmpty)
          .toList();
      if (words.length >= 2) {
        return '${words[0][0]}${words[1][0]}'.toUpperCase();
      }
      if (words.isNotEmpty) {
        final first = words.first.replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
        if (first.length >= 2) {
          return first.substring(0, 2).toUpperCase();
        }
        if (first.isNotEmpty) return first.toUpperCase();
      }
    }

    if (isBusiness && brand.isNotEmpty) {
      final clean = brand.replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
      if (clean.length >= 2) {
        return clean.substring(0, 2).toUpperCase();
      }
      if (clean.isNotEmpty) return clean.toUpperCase();
    }

    final digits = address.replaceAll(RegExp(r'\D'), '');
    if (digits.length >= 2) {
      return digits.substring(digits.length - 2);
    }
    return '?';
  }

  /// Platform-independent FNV-1a 32-bit hash for deterministic avatar colors
  /// across Android VM and Flutter Web JS builds.
  static int _fnv1a32(String input) {
    var hash = 0x811c9dc5;
    for (final unit in input.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    return hash;
  }
}

/// Convenience accessors on [BuildContext] for custom theme extensions.
extension AppThemeContextX on BuildContext {
  AppDensityTheme get densityTheme =>
      Theme.of(this).extension<AppDensityTheme>() ??
      AppDensityTheme.fromDensity(UiDensity.comfortable);

  AppSemanticColors get semanticColors {
    final ext = Theme.of(this).extension<AppSemanticColors>();
    if (ext != null) return ext;
    return Theme.of(this).brightness == Brightness.dark
        ? AppSemanticColors.darkDefaults
        : AppSemanticColors.lightDefaults;
  }
}
