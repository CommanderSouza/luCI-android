import 'dart:async';

import 'package:luci_mobile/design/icons.dart';

import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:luci_mobile/main.dart';
import 'package:luci_mobile/widgets/luci_app_bar.dart';
import 'package:luci_mobile/screens/dashboard_settings_list_screen.dart';
import 'package:luci_mobile/l10n/luci_localizations.dart';
import 'package:luci_mobile/widgets/platform_ui/platform_ui.dart';

class AppPreferencesScreen extends ConsumerWidget {
  const AppPreferencesScreen({super.key});

  Future<void> _showReviewerModeResetDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final appState = ref.read(appStateProvider);
    // Capture the root navigator before any awaits: this screen can be gone
    // by the time logging out finishes.
    final navigator = Navigator.of(context);
    final l10n = context.l10n;
    final confirmed = await AdaptiveAlertDialog.confirm(
      context: context,
      title: l10n.exitReviewerModeQuestion,
      message: l10n.exitReviewerModeDescription,
      cancelLabel: l10n.cancel,
      confirmLabel: l10n.exit,
    );
    if (!confirmed) return;
    await appState.setReviewerMode(false);
    await appState.logout();
    unawaited(navigator.pushNamedAndRemoveUntil('/login', (route) => false));
  }

  /// The preferences as iOS Settings lays them out, on the grouped
  /// background: the theme as checked rows, the dashboard as a row that
  /// opens its page, and reviewer mode with its way out.
  Widget _iosPreferences(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final appState = ref.watch(appStateProvider);
    final grouped = CupertinoColors.systemGroupedBackground.resolveFrom(
      context,
    );
    final scheme = Theme.of(context).colorScheme;
    Widget mode(String label, ThemeMode value) => AdaptiveListRow(
      title: label,
      selected: appState.themeMode == value,
      onTap: () => appState.setThemeMode(value),
    );
    return Scaffold(
      backgroundColor: grouped,
      appBar: LuciAppBar(
        title: l10n.appPreferences,
        showBack: true,
        backgroundColor: grouped.withValues(alpha: 0.94),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AdaptiveFormSection(
            header: l10n.theme,
            children: [
              mode(l10n.systemDefault, ThemeMode.system),
              mode(l10n.light, ThemeMode.light),
              mode(l10n.dark, ThemeMode.dark),
            ],
          ),
          AdaptiveFormSection(
            header: l10n.dashboard,
            separatorIndent: 52,
            children: [
              AdaptiveListRow(
                leading: Icon(Icons.dashboard_customize, color: scheme.primary),
                title: l10n.customizeDashboard,
                subtitle: l10n.customizeDashboardDescription,
                showChevron: true,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const DashboardSettingsListScreen(),
                  ),
                ),
              ),
            ],
          ),
          if (appState.reviewerModeEnabled)
            AdaptiveFormSection(
              header: l10n.reviewerMode,
              footer: l10n.reviewerModeActiveDescription,
              separatorIndent: 52,
              children: [
                AdaptiveListRow(
                  leading: const Icon(Icons.info_outline, color: Colors.orange),
                  title: l10n.reviewerModeActive,
                ),
                AdaptiveFormButtonRow(
                  label: l10n.exitReviewerMode,
                  destructive: true,
                  onPressed: () => _showReviewerModeResetDialog(context, ref),
                ),
              ],
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (PlatformUiCapabilities.isIOS) return _iosPreferences(context, ref);
    final l10n = context.l10n;
    final appState = ref.watch(appStateProvider);
    return Scaffold(
      appBar: LuciAppBar(title: l10n.appPreferences, showBack: true),
      body: ListView(
        padding: const EdgeInsets.only(bottom: kEscaleMargin),
        children: [
          LuciSectionHeader(l10n.theme),
          RadioGroup<ThemeMode>(
            groupValue: appState.themeMode,
            onChanged: (mode) {
              if (mode != null) appState.setThemeMode(mode);
            },
            child: EscaleGroup(
              children: [
                RadioListTile<ThemeMode>(
                  title: Text(l10n.systemDefault),
                  value: ThemeMode.system,
                ),
                RadioListTile<ThemeMode>(
                  title: Text(l10n.light),
                  value: ThemeMode.light,
                ),
                RadioListTile<ThemeMode>(
                  title: Text(l10n.dark),
                  value: ThemeMode.dark,
                ),
              ],
            ),
          ),
          LuciSectionHeader(l10n.dashboard),
          EscaleGroup(
            children: [
              ListTile(
                leading: const Icon(Icons.dashboard_customize),
                title: Text(l10n.customizeDashboard),
                subtitle: Text(l10n.customizeDashboardDescription),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const DashboardSettingsListScreen(),
                  ),
                ),
              ),
            ],
          ),
          if (appState.reviewerModeEnabled) ...[
            LuciSectionHeader(l10n.reviewerMode),
            EscaleGroup(
              children: [
                ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: Text(l10n.reviewerModeActive),
                  subtitle: Text(l10n.reviewerModeActiveDescription),
                ),
                ListTile(
                  leading: Icon(
                    Icons.exit_to_app,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  title: Text(l10n.exitReviewerMode),
                  textColor: Theme.of(context).colorScheme.error,
                  onTap: () => _showReviewerModeResetDialog(context, ref),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
