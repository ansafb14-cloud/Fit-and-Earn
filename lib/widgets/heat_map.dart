import 'package:flutter/material.dart';

class ContributionHeatMap extends StatelessWidget {
  final Map<String, bool> history;

  const ContributionHeatMap({super.key, required this.history});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Monthly Consistency',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          // A simple 7x5 grid representing 35 days
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7, // 7 days a week
              crossAxisSpacing: 6,
              mainAxisSpacing: 6,
            ),
            itemCount: 35,
            itemBuilder: (context, index) {
              // We calculate from 34 days ago up to today
              final date = DateTime.now().subtract(Duration(days: 34 - index));
              final dateString = date.toIso8601String().split('T').first;
              
              final bool? isGoalMet = history[dateString];
              
              Color boxColor = Colors.grey.shade200; // Default grey
              if (isGoalMet == true) {
                boxColor = const Color(0xFF3EB489); // Mint green
              } else if (isGoalMet == false) {
                boxColor = Colors.grey.shade300; // Slightly darker grey for missed
              }

              return Container(
                decoration: BoxDecoration(
                  color: boxColor,
                  borderRadius: BorderRadius.circular(4),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
