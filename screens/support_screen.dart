import 'package:flutter/material.dart';

import '../widgets/app_scaffold.dart';
import '../widgets/section_card.dart';

class SupportScreen extends StatelessWidget {
  const SupportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      appBar: AppBar(title: const Text('Support')),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'How to contact us',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                SizedBox(height: 8),
                Text('Email: support@example.com'),
                SizedBox(height: 4),
                Text('We usually reply within 1–2 business days.'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}