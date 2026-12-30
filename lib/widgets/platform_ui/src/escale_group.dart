import 'package:material_ui/material_ui.dart' hide Icons;

import 'package:luci_mobile/design/escale_theme.dart';
import 'package:luci_mobile/design/icons.dart';

/// The space between two rows of a group, and around the groups of a screen.
const double kEscaleRowGap = 2;
const double kEscaleMargin = 12;

/// Rows as Escale lists its settings: each a surface of its own with small
/// corners, [kEscaleRowGap] apart, in a card with the group's corners.
class EscaleGroup extends StatelessWidget {
  const EscaleGroup({super.key, required this.children, this.margin});

  final List<Widget> children;

  /// Around the group. By default a screen's margin at its sides.
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) => Padding(
    padding: margin ?? const EdgeInsets.symmetric(horizontal: kEscaleMargin),
    child: ClipRRect(
      borderRadius: EscaleShapes.medium,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (i, child) in children.indexed) ...[
            if (i > 0) const SizedBox(height: kEscaleRowGap),
            EscaleRow(child: child),
          ],
        ],
      ),
    ),
  );
}

/// The surface of one row. In a list that is built as it scrolls, [first]
/// and [last] give the ends of the group its corners.
class EscaleRow extends StatelessWidget {
  const EscaleRow({
    super.key,
    required this.child,
    this.first = false,
    this.last = false,
    this.color,
  });

  final Widget child;
  final bool first;
  final bool last;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final inner = EscaleShapes.extraSmall.topLeft;
    final outer = EscaleShapes.medium.topLeft;
    return Material(
      color: color ?? Theme.of(context).colorScheme.surfaceBright,
      borderRadius: BorderRadius.vertical(
        top: first ? outer : inner,
        bottom: last ? outer : inner,
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

/// A list of rows built as it scrolls, as one group.
class EscaleListView extends StatelessWidget {
  const EscaleListView({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.header,
    this.padding = const EdgeInsets.all(kEscaleMargin),
    this.keyboardDismissBehavior = ScrollViewKeyboardDismissBehavior.manual,
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  /// Above the group, such as a note on what the list shows.
  final Widget? header;
  final EdgeInsets padding;
  final ScrollViewKeyboardDismissBehavior keyboardDismissBehavior;

  @override
  Widget build(BuildContext context) {
    final before = header == null ? 0 : 1;
    return ListView.separated(
      // Always scrollable, so that a pull still refreshes a short list.
      physics: const AlwaysScrollableScrollPhysics(),
      padding: padding,
      keyboardDismissBehavior: keyboardDismissBehavior,
      itemCount: itemCount + before,
      separatorBuilder: (_, _) => const SizedBox(height: kEscaleRowGap),
      itemBuilder: (context, i) => i < before
          ? header!
          : EscaleRow(
              first: i == before,
              last: i == itemCount + before - 1,
              child: itemBuilder(context, i - before),
            ),
    );
  }
}

/// A choice between views: connected buttons, the selected one filled, with
/// the corners of Escale's roundness instead of Material's full pill.
class EscaleButtonGroup<T> extends StatelessWidget {
  const EscaleButtonGroup({
    super.key,
    required this.values,
    required this.selected,
    required this.label,
    required this.onSelected,
    this.icon,
    this.enabled,
    this.semanticLabel,
  });

  final List<T> values;
  final T? selected;
  final Widget Function(T) label;
  final Widget? Function(T)? icon;
  final bool Function(T)? enabled;
  final String? Function(T)? semanticLabel;
  final ValueChanged<T>? onSelected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme.labelLarge;
    final outer = EscaleShapes.large.topLeft;
    final inner = EscaleShapes.small.topLeft;
    return Row(
      children: [
        for (final (i, value) in values.indexed) ...[
          if (i > 0) const SizedBox(width: kEscaleRowGap),
          Expanded(child: _button(value, i, scheme, text, outer, inner)),
        ],
      ],
    );
  }

  Widget _button(
    T value,
    int i,
    ColorScheme scheme,
    TextStyle? text,
    Radius outer,
    Radius inner,
  ) {
    final on = value == selected;
    final active = onSelected != null && (enabled?.call(value) ?? true);
    final color = (on ? scheme.onPrimary : scheme.onSurfaceVariant).withValues(
      alpha: active ? 1 : 0.38,
    );
    final leading = icon?.call(value);
    return Semantics(
      button: true,
      selected: on,
      enabled: active,
      inMutuallyExclusiveGroup: true,
      child: Material(
        color: on ? scheme.primary : scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.horizontal(
          left: i == 0 ? outer : inner,
          right: i == values.length - 1 ? outer : inner,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: active ? () => onSelected!(value) : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 40),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: IconTheme.merge(
                data: IconThemeData(color: color, size: 18),
                child: DefaultTextStyle.merge(
                  style: text?.copyWith(color: color),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (leading != null) ...[
                        leading,
                        const SizedBox(width: 8),
                      ],
                      Flexible(child: _label(value)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _label(T value) {
    final named = semanticLabel?.call(value);
    return Semantics(
      label: named,
      excludeSemantics: named != null,
      child: label(value),
    );
  }
}

/// Escale's search field: filled, without an outline, 48 dp high, with the
/// corners of a card.
class EscaleSearchField extends StatefulWidget {
  const EscaleSearchField({
    super.key,
    required this.controller,
    required this.hint,
    this.onChanged,
    this.focusNode,
    required this.clearLabel,
    this.autofocus = false,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String>? onChanged;
  final FocusNode? focusNode;

  /// Names the button that empties the field.
  final String clearLabel;
  final bool autofocus;

  @override
  State<EscaleSearchField> createState() => _EscaleSearchFieldState();
}

class _EscaleSearchFieldState extends State<EscaleSearchField> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return ValueListenableBuilder(
      valueListenable: widget.controller,
      builder: (context, value, _) => TextField(
        controller: widget.controller,
        focusNode: widget.focusNode,
        autofocus: widget.autofocus,
        onChanged: widget.onChanged,
        textInputAction: TextInputAction.search,
        textAlignVertical: TextAlignVertical.center,
        style: theme.textTheme.bodyLarge,
        decoration: InputDecoration(
          hintText: widget.hint,
          hintMaxLines: 1,
          hintStyle: theme.textTheme.bodyLarge?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
          isDense: true,
          constraints: const BoxConstraints(minHeight: 48),
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
          filled: true,
          fillColor: scheme.surfaceContainerHigh,
          hoverColor: Colors.transparent,
          prefixIcon: Icon(Icons.search, color: scheme.onSurfaceVariant),
          suffixIcon: value.text.isEmpty
              ? null
              : IconButton(
                  icon: const Icon(Icons.close),
                  tooltip: widget.clearLabel,
                  onPressed: () {
                    widget.controller.clear();
                    widget.onChanged?.call('');
                  },
                ),
          border: OutlineInputBorder(
            borderRadius: EscaleShapes.medium,
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }
}

/// The heading of a bottom sheet: an icon in the accent colour, a title and
/// a line on what the sheet is about.
class EscaleSheetHeader extends StatelessWidget {
  const EscaleSheetHeader({
    super.key,
    required this.icon,
    required this.title,
    this.summary,
  });

  final IconData icon;
  final String title;
  final String? summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(icon, color: theme.colorScheme.primary),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: theme.textTheme.titleLarge),
              if (summary case final summary?)
                Text(
                  summary,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A line to heed: what went wrong, or with [error] false what an action
/// will do.
class EscaleNote extends StatelessWidget {
  const EscaleNote(this.text, {super.key, this.error = false, this.icon});

  final String text;
  final bool error;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = error ? scheme.onErrorContainer : scheme.onSurfaceVariant;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: error ? scheme.errorContainer : scheme.surfaceContainerHighest,
        borderRadius: EscaleShapes.small,
      ),
      child: Row(
        children: [
          Icon(
            icon ?? (error ? Icons.error_outline : Icons.info_outline),
            color: color,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodyMedium?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}

/// One of a few values, in a field like the ones for text beside it.
class EscaleDropdown<T> extends StatelessWidget {
  const EscaleDropdown({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
    this.hint,
    this.icon,
  });

  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final String? hint;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => InputDecorator(
    decoration: InputDecoration(
      prefixIcon: icon == null ? null : Icon(icon),
      contentPadding: EdgeInsets.fromLTRB(icon == null ? 16 : 0, 4, 12, 4),
      enabled: onChanged != null,
    ),
    child: DropdownButtonHideUnderline(
      child: DropdownButton<T>(
        value: value,
        isExpanded: true,
        borderRadius: EscaleShapes.medium,
        dropdownColor: Theme.of(context).colorScheme.surfaceContainerHigh,
        style: Theme.of(context).textTheme.bodyLarge,
        icon: const Icon(Icons.arrow_drop_down),
        hint: hint == null ? null : Text(hint!),
        items: items,
        onChanged: onChanged,
      ),
    ),
  );
}
