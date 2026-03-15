import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class AdPlaceholder extends StatelessWidget {
  const AdPlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 60,
      margin: const EdgeInsets.fromLTRB(0, 0, 0, 16),
      decoration: BoxDecoration(
        color: AppColors.adBackground,
        borderRadius: BorderRadius.circular(12),
      ),
      alignment: Alignment.center,
      child: const Text(
        "Ad Banner",
        style: TextStyle(
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}