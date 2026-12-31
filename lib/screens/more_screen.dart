import 'package:flutter/material.dart';
import '../l10n/solexa_l10n.dart';
import '../state/solexa_store.dart';
import 'ai_providers_screen.dart';
import 'extensions_researchers_screen.dart';
import 'models_resources_screen.dart';
import 'settings_screen.dart';
import 'sources_policies_screen.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key, required this.store});

  final SolexaStore store;

  @override
  Widget build(BuildContext context) {
    final theme = store.activeTheme;
    final l10n = SolexaL10n(store.language);
    final items = [
      (
        l10n.t('ai.tab'),
        l10n.t('ai.subtitle'),
        Icons.hub_outlined,
        () => AiProvidersScreen(store: store)
      ),
      (
        l10n.t('more.researchers'),
        l10n.t('more.researchersSub'),
        Icons.psychology_outlined,
        () => ResearchersScreen(store: store)
      ),
      (
        l10n.t('more.sources'),
        l10n.t('more.sourcesSub'),
        Icons.library_books_outlined,
        () => SourcesScreen(store: store)
      ),
      (
        l10n.t('more.policies'),
        l10n.t('more.policiesSub'),
        Icons.shield_outlined,
        () => SourcePoliciesScreen(store: store)
      ),
      (
        l10n.t('more.models'),
        l10n.t('more.modelsSub'),
        Icons.memory_outlined,
        () => ModelLaboratoryScreen(store: store)
      ),
      (
        l10n.t('more.system'),
        l10n.t('more.systemSub'),
        Icons.monitor_heart_outlined,
        () => SystemResourcesScreen(store: store)
      ),
      (
        l10n.t('more.settings'),
        l10n.t('more.settingsSub'),
        Icons.settings_outlined,
        () => MobileSettingsScreen(store: store)
      ),
    ];

    return Directionality(
      textDirection: l10n.isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, idx) {
        final (title, subtitle, icon, builder) = items[idx];
        return Container(
          decoration: BoxDecoration(
            color: theme.panel,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: theme.line),
          ),
          child: ListTile(
            leading: Icon(icon, color: theme.accent),
            title: Text(title, style: TextStyle(color: theme.ink, fontWeight: FontWeight.w600)),
            subtitle: Text(subtitle, style: TextStyle(color: theme.muted, fontSize: 12)),
            trailing: Icon(Icons.chevron_right, color: theme.muted),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => builder()),
            ),
          ),
        );
      },
      ),
    );
  }
}
