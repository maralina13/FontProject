import 'package:flutter/material.dart';

import '../widgets/app_scaffold.dart';
import '../widgets/section_card.dart';

class FaqScreen extends StatelessWidget {
  const FaqScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      appBar: AppBar(title: const Text('FAQ')),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          FaqItem(
            question: 'Can I export .ttf now?',
            answer: 'Not yet. Export is planned for a future version.',
          ),
          SizedBox(height: 12),
          FaqItem(
            question: 'Which characters are supported?',
            answer: 'Uppercase letters, lowercase letters, and punctuation symbols.',
          ),
          SizedBox(height: 12),
          FaqItem(
            question: 'Can I change the preview style?',
            answer: 'Yes. You can adjust spacing and guide lines in Settings.',
          ),
        ],
      ),
    );
  }
}

class FaqItem extends StatelessWidget {
  final String question;
  final String answer;

  const FaqItem({
    super.key,
    required this.question,
    required this.answer,
  });

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(question, style: const TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text(answer),
        ],
      ),
    );
  }
}