import 'package:flutter/material.dart';

import '../stores/settings_store.dart';
import '../widgets/app_scaffold.dart';
import '../widgets/section_card.dart';
import 'faq_screen.dart';
import 'support_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      appBar: AppBar(title: const Text('Settings')),
      child: AnimatedBuilder(
        animation: settingsStore,
        builder: (context, child) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'Preview Settings',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Letter spacing'),
                    Slider(
                      value: settingsStore.previewLetterGap,
                      min: -10,
                      max: 10,
                      divisions: 20,
                      label: settingsStore.previewLetterGap.toStringAsFixed(0),
                      onChanged: settingsStore.setPreviewLetterGap,
                    ),
                    const SizedBox(height: 8),
                    const Text('Space width'),
                    Slider(
                      value: settingsStore.previewSpaceWidth,
                      min: 8,
                      max: 40,
                      divisions: 32,
                      label: settingsStore.previewSpaceWidth.toStringAsFixed(0),
                      onChanged: settingsStore.setPreviewSpaceWidth,
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Show guide lines'),
                      value: settingsStore.showGuides,
                      onChanged: settingsStore.setShowGuides,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Help',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              SettingsMenuItem(
                icon: Icons.help_outline,
                title: 'FAQ',
                subtitle: 'Frequently asked questions',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const FaqScreen(),
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),
              SettingsMenuItem(
                icon: Icons.support_agent,
                title: 'Support',
                subtitle: 'Contact and help',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const SupportScreen(),
                    ),
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

class SettingsMenuItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const SettingsMenuItem({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: SectionCard(
        child: Row(
          children: [
            Icon(icon),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(subtitle),
                ],
              ),
            ),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }
}