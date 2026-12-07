import 'package:flutter/material.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';

class DualWheelWidget extends StatelessWidget {
  final double goal;
  final double consumed;

  const DualWheelWidget({
    super.key,
    required this.goal,
    required this.consumed,
  });

  @override
  Widget build(BuildContext context) {
    final double remaining = goal - consumed;
    final double percent = (consumed / goal).clamp(0.0, 1.0);
    final bool isSurplus = consumed > goal;

    return Center(
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Outer Static Circle (Goal)
          CircularPercentIndicator(
            radius: 120.0,
            lineWidth: 15.0,
            percent: 1.0,
            progressColor: Colors.grey.shade200,
            backgroundColor: Colors.transparent,
            circularStrokeCap: CircularStrokeCap.round,
          ),
          // Inner Dynamic Circle (Consumed)
          CircularPercentIndicator(
            radius: 100.0,
            lineWidth: 15.0,
            percent: percent,
            progressColor: isSurplus ? const Color(0xFFFF6961) : const Color(0xFF3EB489), // Soft Red if surplus, Mint Green otherwise
            backgroundColor: Colors.grey.shade100,
            circularStrokeCap: CircularStrokeCap.round,
            animation: true,
            animationDuration: 1000,
            center: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  isSurplus ? '${remaining.abs().toInt()}' : '${remaining.toInt()}',
                  style: const TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                Text(
                  isSurplus ? 'Kcal Over' : 'Kcal Left',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
