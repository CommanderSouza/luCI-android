import 'package:material_ui/material_ui.dart';

import 'package:luci_mobile/design/escale_theme.dart';

/// Standardized spacing constants for consistent layout
class LuciSpacing {
  static const double xs = 4.0; // Micro spacing
  static const double sm = 8.0; // Small spacing
  static const double md = 16.0; // Standard spacing
  static const double lg = 24.0; // Large spacing
  static const double xl = 32.0; // Extra large spacing
  static const double xxl = 48.0; // Section spacing
}

/// The app's text styles, by what they are for: Material's roles as Escale
/// uses them, without weights or sizes of their own.
class LuciTextStyles {
  static TextStyle sectionHeader(BuildContext context) {
    final theme = Theme.of(context);
    return theme.textTheme.titleSmall!.copyWith(
      color: theme.colorScheme.secondary,
    );
  }

  static TextStyle cardTitle(BuildContext context) {
    final theme = Theme.of(context);
    return theme.textTheme.titleMedium!.copyWith(
      color: theme.colorScheme.onSurface,
    );
  }

  static TextStyle cardSubtitle(BuildContext context) {
    final theme = Theme.of(context);
    return theme.textTheme.bodyMedium!.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
  }

  static TextStyle detailLabel(BuildContext context) => cardSubtitle(context);

  static TextStyle detailValue(BuildContext context) {
    final theme = Theme.of(context);
    return theme.textTheme.bodyMedium!.copyWith(
      color: theme.colorScheme.onSurface,
    );
  }

  static TextStyle errorText(BuildContext context) {
    final theme = Theme.of(context);
    return theme.textTheme.bodyMedium!.copyWith(
      color: theme.colorScheme.onErrorContainer,
    );
  }
}

/// Standardized animation constants for consistent motion
class LuciAnimations {
  // Standard durations
  static const Duration fast = Duration(
    milliseconds: 200,
  ); // Micro interactions
  static const Duration standard = Duration(
    milliseconds: 400,
  ); // Card expansions
  static const Duration slow = Duration(milliseconds: 600); // Page transitions
  static const Duration chart = Duration(
    milliseconds: 800,
  ); // Data visualizations

  // Standard curves
  static const Curve easeOut = Curves.easeOutCubic;
  static const Curve easeInOut = Curves.easeInOutCubic;
  static const Curve elastic = Curves.elasticOut;
}

/// A card as Escale draws it: `surfaceBright` on the screen's
/// `surfaceContainer`, without an outline or a shadow.
class LuciCardStyles {
  static BorderRadius get standardRadius => EscaleShapes.medium;

  static BoxDecoration standardCard(
    BuildContext context, {
    bool isSelected = false,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return BoxDecoration(
      color: isSelected
          ? colorScheme.secondaryContainer
          : colorScheme.surfaceBright,
      borderRadius: standardRadius,
    );
  }

  static Widget standardCardWrapper({
    required BuildContext context,
    required Widget child,
    bool isSelected = false,
    VoidCallback? onTap,
    EdgeInsets? margin,
    EdgeInsets? padding,
  }) {
    return Container(
      margin: margin ?? const EdgeInsets.symmetric(vertical: 6),
      decoration: standardCard(context, isSelected: isSelected),
      child: Material(
        color: Colors.transparent,
        borderRadius: standardRadius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: padding ?? const EdgeInsets.all(LuciSpacing.md),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Standardized status indicators
class LuciStatusIndicators {
  static Widget statusDot(
    BuildContext context,
    bool isActive, {
    double size = 10.0,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: isActive ? colorScheme.primary : colorScheme.error,
        shape: BoxShape.circle,
      ),
    );
  }

  /// A short word on a state, such as an interface that is off.
  static Widget statusChip(BuildContext context, String label, bool isActive) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isActive
            ? colorScheme.secondaryContainer
            : colorScheme.errorContainer,
        borderRadius: EscaleShapes.small,
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: isActive
              ? colorScheme.onSecondaryContainer
              : colorScheme.onErrorContainer,
        ),
      ),
    );
  }
}
