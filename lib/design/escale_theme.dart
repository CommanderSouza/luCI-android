import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:luci_mobile/utils/logger.dart';

/// Escale's palette and roundness, as the launcher tells them (its
/// docs/theme-contract.md), and the app's Material theme made of them.
///
/// The Android side keeps the last theme, so [load] answers at once and the
/// app never waits for the launcher. Without Escale the colours are the
/// device's own and the corners Material's.
///
/// The rules the theme follows are in Escale's docs/look.md: one scale of
/// corners from one roundness, screens in `surfaceContainer`, content on
/// `surfaceBright` cards, buttons and fields 48 dp high.
class EscaleTheme extends ChangeNotifier {
  EscaleTheme._();

  static final EscaleTheme instance = EscaleTheme._();

  static const _channel = MethodChannel('local.escale/theme');

  /// Material's own medium corner, where the scale is as Material draws it.
  static const double _materialCorner = 12;

  double? _corner;
  Map<String, Color> _light = const {};
  Map<String, Color> _dark = const {};

  final Map<Brightness, ThemeData> _themes = {};

  /// Escale's corner size, 0 for square, or Material's without Escale.
  double get corner => _corner ?? _materialCorner;

  /// Reads the kept theme and follows its changes.
  Future<void> load() async {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'changed') _take(call.arguments);
    });
    try {
      _take(await _channel.invokeMethod<Object?>('look'));
    } on MissingPluginException {
      // Not Android: the app keeps its own colours.
    } on PlatformException catch (e, stack) {
      Logger.exception('Reading the theme failed', e, stack);
    }
  }

  void _take(Object? look) {
    if (look is! Map) return;
    set(
      corner: (look['corner'] as num?)?.toDouble(),
      light: _colors(look['light']),
      dark: _colors(look['dark']),
    );
  }

  static Map<String, Color> _colors(Object? roles) => {
    if (roles is Map)
      for (final MapEntry(:key, :value) in roles.entries)
        if (value is int) '$key': Color(value),
  };

  /// Draws with these from now on.
  void set({
    double? corner,
    Map<String, Color> light = const {},
    Map<String, Color> dark = const {},
  }) {
    _corner = corner;
    _light = light;
    _dark = dark;
    _themes.clear();
    notifyListeners();
  }

  /// [size] as the app draws it at Material's roundness, scaled by Escale's.
  double scaled(double size) => min(size * corner / 12, max(size, 36));

  ThemeData theme(Brightness brightness) =>
      _themes[brightness] ??= _build(_scheme(brightness));

  ColorScheme _scheme(Brightness brightness) {
    final roles = brightness == Brightness.dark ? _dark : _light;
    final base = ColorScheme.fromSeed(
      seedColor: roles['seed'] ?? roles['primary'] ?? Colors.blue,
      brightness: brightness,
    );
    return base.copyWith(
      primary: roles['primary'],
      onPrimary: roles['onPrimary'],
      primaryContainer: roles['primaryContainer'],
      onPrimaryContainer: roles['onPrimaryContainer'],
      secondary: roles['secondary'],
      onSecondary: roles['onSecondary'],
      secondaryContainer: roles['secondaryContainer'],
      onSecondaryContainer: roles['onSecondaryContainer'],
      tertiary: roles['tertiary'],
      onTertiary: roles['onTertiary'],
      tertiaryContainer: roles['tertiaryContainer'],
      onTertiaryContainer: roles['onTertiaryContainer'],
      error: roles['error'],
      onError: roles['onError'],
      errorContainer: roles['errorContainer'],
      onErrorContainer: roles['onErrorContainer'],
      surface: roles['surface'],
      onSurface: roles['onSurface'],
      onSurfaceVariant: roles['onSurfaceVariant'],
      outline: roles['outline'],
      outlineVariant: roles['outlineVariant'],
      inverseSurface: roles['inverseSurface'],
      onInverseSurface: roles['inverseOnSurface'],
      inversePrimary: roles['inversePrimary'],
      surfaceDim: roles['surfaceDim'],
      surfaceBright: roles['surfaceBright'],
      surfaceContainerLowest: roles['surfaceContainerLowest'],
      surfaceContainerLow: roles['surfaceContainerLow'],
      surfaceContainer: roles['surfaceContainer'],
      surfaceContainerHigh: roles['surfaceContainerHigh'],
      surfaceContainerHighest: roles['surfaceContainerHighest'],
      scrim: roles['scrim'],
      // Escale draws no tint over a raised surface: the roles say it all.
      surfaceTint: Colors.transparent,
    );
  }

  ThemeData _build(ColorScheme scheme) {
    final base = ThemeData(colorScheme: scheme, useMaterial3: true);
    // The theme's own text styles have no sizes until a language gives them.
    final text = base.typography.englishLike.merge(base.textTheme);
    final medium = RoundedRectangleBorder(borderRadius: EscaleShapes.medium);
    // Buttons in a screen's content are as high as the search field.
    final button = ButtonStyle(
      shape: WidgetStatePropertyAll(medium),
      minimumSize: const WidgetStatePropertyAll(Size(64, 48)),
    );
    return base.copyWith(
      scaffoldBackgroundColor: scheme.surfaceContainer,
      appBarTheme: AppBarThemeData(
        backgroundColor: WidgetStateColor.resolveWith(
          (states) => states.contains(WidgetState.scrolledUnder)
              ? scheme.surfaceContainerHigh
              : scheme.surfaceContainer,
        ),
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: text.titleLarge?.copyWith(color: scheme.onSurface),
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceBright,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: medium,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainerHigh,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: EscaleShapes.extraLarge),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surfaceContainer,
        modalBackgroundColor: scheme.surfaceContainer,
        elevation: 0,
        modalElevation: 0,
        dragHandleColor: scheme.onSurfaceVariant.withValues(alpha: 0.4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: EscaleShapes.extraLarge.topLeft,
          ),
        ),
        clipBehavior: Clip.antiAlias,
      ),
      filledButtonTheme: FilledButtonThemeData(style: button),
      elevatedButtonTheme: ElevatedButtonThemeData(style: button),
      outlinedButtonTheme: OutlinedButtonThemeData(style: button),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(shape: WidgetStatePropertyAll(medium)),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primaryContainer,
        foregroundColor: scheme.onPrimaryContainer,
        elevation: 3,
        shape: RoundedRectangleBorder(borderRadius: EscaleShapes.large),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        border: OutlineInputBorder(borderRadius: EscaleShapes.extraSmall),
      ),
      chipTheme: base.chipTheme.copyWith(
        shape: RoundedRectangleBorder(borderRadius: EscaleShapes.small),
      ),
      listTileTheme: ListTileThemeData(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        minTileHeight: 56,
        iconColor: scheme.primary,
        titleTextStyle: text.titleMedium?.copyWith(color: scheme.onSurface),
        subtitleTextStyle: text.bodyMedium?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
        shape: RoundedRectangleBorder(borderRadius: EscaleShapes.extraSmall),
      ),
      expansionTileTheme: ExpansionTileThemeData(
        shape: const Border(),
        collapsedShape: const Border(),
        iconColor: scheme.onSurfaceVariant,
        collapsedIconColor: scheme.onSurfaceVariant,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surfaceContainer,
        elevation: 0,
        indicatorShape: RoundedRectangleBorder(
          borderRadius: EscaleShapes.large,
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: scheme.surfaceContainerHigh,
        elevation: 3,
        shape: RoundedRectangleBorder(borderRadius: EscaleShapes.medium),
      ),
      menuTheme: MenuThemeData(
        style: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(scheme.surfaceContainerHigh),
          shape: WidgetStatePropertyAll(medium),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: medium,
        insetPadding: const EdgeInsets.all(12),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: scheme.inverseSurface,
          borderRadius: EscaleShapes.extraSmall,
        ),
        textStyle: text.bodySmall?.copyWith(color: scheme.onInverseSurface),
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 1),
    );
  }
}

/// Material's scale of corners, built on Escale's roundness the way the
/// launcher builds its own.
abstract final class EscaleShapes {
  /// List rows in a group, outlined fields.
  static BorderRadius get extraSmall => _thirds(1);

  /// Chips, small buttons, the inner corners of a button group.
  static BorderRadius get small => _thirds(2);

  /// Cards, groups of rows, the search field, buttons, snackbars.
  static BorderRadius get medium => _thirds(3);

  /// The outer corners of a button group, FABs, large cards.
  static BorderRadius get large => _thirds(4);

  /// Dialogs and bottom sheets.
  static BorderRadius get extraLarge => _thirds(7);

  static BorderRadius _thirds(int thirds) =>
      BorderRadius.circular(EscaleTheme.instance.corner * thirds / 3);
}

/// Corners of [size] at Material's roundness, following Escale's.
BorderRadius rounded(double size) =>
    BorderRadius.circular(EscaleTheme.instance.scaled(size));

/// Rebuilds everything under it when the launcher's theme changes: corners
/// are read where they are drawn, by widgets that may depend on nothing else.
class EscaleThemeBuilder extends StatefulWidget {
  const EscaleThemeBuilder({super.key, required this.builder});

  final WidgetBuilder builder;

  @override
  State<EscaleThemeBuilder> createState() => _EscaleThemeBuilderState();
}

class _EscaleThemeBuilderState extends State<EscaleThemeBuilder> {
  @override
  void initState() {
    super.initState();
    EscaleTheme.instance.addListener(_changed);
  }

  @override
  void dispose() {
    EscaleTheme.instance.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    void rebuild(Element element) {
      element.markNeedsBuild();
      element.visitChildren(rebuild);
    }

    (context as Element).visitChildren(rebuild);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) => widget.builder(context);
}
