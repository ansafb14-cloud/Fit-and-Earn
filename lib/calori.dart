import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'calorie_provider.dart';
import 'food_search_delegate.dart';
import 'widgets/dual_wheel.dart';
import 'widgets/macro_bar.dart';
import 'widgets/heat_map.dart';

class CaloriScreen extends StatelessWidget {
  const CaloriScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // We wrap the screen in ChangeNotifierProvider so it manages its own state
    // Or if it needs to be global, it should be in main.dart, but for this screen:
    return ChangeNotifierProvider(
      create: (_) => CalorieProvider(),
      child: const _CaloriScreenContent(),
    );
  }
}

class _CaloriScreenContent extends StatefulWidget {
  const _CaloriScreenContent({super.key});

  @override
  State<_CaloriScreenContent> createState() => _CaloriScreenContentState();
}

class _CaloriScreenContentState extends State<_CaloriScreenContent> {
  
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAndShowGreeting();
    });
  }

  Future<void> _checkAndShowGreeting() async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();
    final todayStr = now.toIso8601String().split('T').first;
    final hour = now.hour;

    String? greetingType;
    String? title;
    String? message;

    if (hour >= 5 && hour < 11) {
      greetingType = 'morning';
      title = 'Good Morning! ☀️';
      message = 'How was your sleep? What are you having for breakfast today?';
    } else if (hour >= 12 && hour < 15) {
      greetingType = 'lunch';
      title = 'Meal Time! 🍱';
      message = 'It\'s time for lunch! Don\'t forget to log your meal to earn coins.';
    } else if (hour >= 20 && hour < 22) {
      greetingType = 'dinner';
      title = 'Dinner Time! 🌙';
      message = 'Hope you had a great day! What\'s on the menu for dinner?';
    }

    if (greetingType != null) {
      final lastGreetingStr = prefs.getString('calorie_last_greeting_date');
      final lastGreetingType = prefs.getString('calorie_last_greeting_type');

      if (lastGreetingStr != todayStr || lastGreetingType != greetingType) {
        // Show greeting
        await prefs.setString('calorie_last_greeting_date', todayStr);
        await prefs.setString('calorie_last_greeting_type', greetingType);

        if (mounted) {
          showDialog(
            context: context,
            builder: (context) {
              return AlertDialog(
                title: Text(title!),
                content: Text(message!),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Log Meal'),
                  ),
                ],
              );
            },
          );
        }
      }
    }
  }

  void _editDailyGoal(BuildContext context) {
    final provider = Provider.of<CalorieProvider>(context, listen: false);
    final TextEditingController controller = TextEditingController(text: provider.dailyGoal.toInt().toString());

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Edit Daily Goal'),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              hintText: 'e.g. 2500',
              suffixText: 'kcal',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final double? newGoal = double.tryParse(controller.text);
                if (newGoal != null && newGoal > 0) {
                  provider.updateDailyGoal(newGoal);
                }
                Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF3EB489),
                foregroundColor: Colors.white,
              ),
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA), // Soft grey background
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Fit & Earn',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black87),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.search, color: Colors.black87),
            onPressed: () async {
              final selectedFood = await showSearch(
                context: context,
                delegate: FoodSearchDelegate(),
              );
              if (selectedFood != null && context.mounted) {
                final result = Provider.of<CalorieProvider>(context, listen: false).addFood(selectedFood);
                
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(result['message']),
                    backgroundColor: result['success'] 
                        ? (result['rewarded'] ? Colors.orange : const Color(0xFF3EB489)) 
                        : Colors.redAccent,
                  ),
                );
              }
            },
          )
        ],
      ),
      body: Consumer<CalorieProvider>(
        builder: (context, provider, child) {
          return SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Daily Goal',
                            style: TextStyle(fontSize: 16, color: Colors.grey, fontWeight: FontWeight.w500),
                          ),
                          Row(
                            children: [
                              Text(
                                '${provider.dailyGoal.toInt()} kcal',
                                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                              ),
                              IconButton(
                                icon: const Icon(Icons.edit, size: 20, color: Color(0xFF3EB489)),
                                onPressed: () => _editDailyGoal(context),
                              ),
                            ],
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text(
                            'Coins Earned',
                            style: TextStyle(fontSize: 16, color: Colors.grey, fontWeight: FontWeight.w500),
                          ),
                          Row(
                            children: [
                              const Icon(Icons.monetization_on, color: Colors.orange, size: 24),
                              const SizedBox(width: 4),
                              Text(
                                '${provider.earnedCoins}',
                                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.orange),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 30),

                  // The Dual-Wheel Centerpiece
                  DualWheelWidget(
                    goal: provider.dailyGoal,
                    consumed: provider.consumedCalories,
                  ),
                  const SizedBox(height: 40),

                  // Macro Breakdown
                  MacroSummaryWidget(
                    protein: provider.protein,
                    fat: provider.fat,
                    carbs: provider.carbs,
                  ),
                  const SizedBox(height: 40),

                  // Today's Log
                  const Text(
                    "Today's Log",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  if (provider.loggedFoods.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: const Center(
                        child: Text('No meals logged yet. Tap the search icon to add food!'),
                      ),
                    )
                  else
                    ...provider.loggedFoods.map((food) => Card(
                          elevation: 0,
                          margin: const EdgeInsets.only(bottom: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(color: Colors.grey.shade200),
                          ),
                          child: ListTile(
                            leading: const CircleAvatar(
                              backgroundColor: Color(0xFFE8F5E9),
                              child: Icon(Icons.restaurant, color: Color(0xFF3EB489)),
                            ),
                            title: Text(food.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Text('P: ${food.protein}g • F: ${food.fat}g • C: ${food.carbs}g'),
                            trailing: Text(
                              '+${food.calories.toInt()} kcal',
                              style: const TextStyle(color: Color(0xFF3EB489), fontWeight: FontWeight.bold),
                            ),
                          ),
                        )),

                  const SizedBox(height: 40),

                  // Contribution Heat Map
                  ContributionHeatMap(history: provider.history),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}