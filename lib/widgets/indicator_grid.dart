import 'package:flutter/material.dart';
import '../main.dart';

class IndicatorGrid extends StatelessWidget {
  const IndicatorGrid({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: const Center(
        child: Text('Indicateurs', style: TextStyle(color: AppTheme.textMuted)),
      ),
    );
  }
}
