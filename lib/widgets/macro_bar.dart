import 'package:flutter/material.dart';
import 'package:percent_indicator/linear_percent_indicator.dart';

class MacroSummaryWidget extends StatelessWidget {
  final double protein;
  final double fat;
  final double carbs;

  // Mock targets for visualization
  final double targetProtein = 150;
  final double targetFat = 70;
  final double targetCarbs = 250;

  const MacroSummaryWidget({
    super.key,
    required this.protein,
    required this.fat,
    required this.carbs,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _buildMacroBar('Protein', protein, targetProtein, Colors.blue),
          _buildMacroBar('Fat', fat, targetFat, Colors.orange),
          _buildMacroBar('Carbs', carbs, targetCarbs, Colors.purple),
        ],
      ),
    );
  }

  Widget _buildMacroBar(String label, double current, double target, Color color) {
    double percent = (current / target).clamp(0.0, 1.0);
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
        const SizedBox(height: 8),
        LinearPercentIndicator(
          width: 80.0,
          lineHeight: 8.0,
          percent: percent,
          progressColor: color,
          backgroundColor: Colors.grey.shade200,
          barRadius: const Radius.circular(4),
          animation: true,
          padding: EdgeInsets.zero,
        ),
        const SizedBox(height: 8),
        Text(
          '${current.toInt()}g / ${target.toInt()}g',
          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
        ),
      ],
    );
  }
}
