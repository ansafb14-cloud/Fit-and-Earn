import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'running.dart';
import 'water.dart';
import 'calori.dart';
import 'workout.dart';

class ChoosingScreen extends StatefulWidget {
  const ChoosingScreen({super.key});

  @override
  State<ChoosingScreen> createState() => _ChoosingScreenState();
}

class _ChoosingScreenState extends State<ChoosingScreen> {
  String? selectedGoal; // 'running', 'water', 'calories', 'workout'

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkSleepTime();
    });
  }

  Future<void> _checkSleepTime() async {
    final now = DateTime.now();
    final hour = now.hour;

    // Between 1 AM and 4 AM (1:00 AM to 3:59 AM)
    if (hour >= 1 && hour < 4) {
      final prefs = await SharedPreferences.getInstance();
      final todayStr = now.toIso8601String().split('T').first;
      final lastWarningStr = prefs.getString('last_sleep_warning_date');

      if (lastWarningStr != todayStr) {
        await prefs.setString('last_sleep_warning_date', todayStr);

        if (mounted) {
          showDialog(
            context: context,
            builder: (context) {
              return AlertDialog(
                title: const Text(
                  'Go to Sleep! 😴',
                  style: TextStyle(color: Colors.redAccent),
                ),
                content: const Text(
                  'It is late! Proper rest is crucial for your health and fitness goals. '
                  'Please consider getting some sleep instead of using the app right now.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('I understand'),
                  ),
                ],
              );
            },
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.blue.shade100, Colors.white],
          ),
        ),
        child: SafeArea(
          child: CustomScrollView(
            slivers: [
              // Stylish App Bar
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Select Your Goal',
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue.shade900,
                        ),
                      ),
                      const Text(
                        'What are we tracking today, Champ?',
                        style: TextStyle(fontSize: 16, color: Colors.black54),
                      ),
                    ],
                  ),
                ),
              ),

              // Selection Grid
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 20,
                    crossAxisSpacing: 20,
                    childAspectRatio: 0.85,
                  ),
                  delegate: SliverChildListDelegate([
                    _buildGoalCard(
                      context,
                      title: 'Running',
                      subtitle: 'Earn 10 coins/km',
                      icon: Icons.directions_run_rounded,
                      color: Colors.blueAccent,
                      isSelected: selectedGoal == 'running',
                      onTap: () {
                        setState(() {
                          selectedGoal = 'running';
                        });
                      },
                    ),
                    _buildGoalCard(
                      context,
                      title: 'Hydration',
                      subtitle: 'Earn 5 coins/glass',
                      icon: Icons.water_drop_rounded,
                      color: Colors.cyan,
                      isSelected: selectedGoal == 'water',
                      onTap: () {
                        setState(() {
                          selectedGoal = 'water';
                        });
                      },
                    ),
                    _buildGoalCard(
                      context,
                      title: 'Calories',
                      subtitle: 'Track your burn',
                      icon: Icons.local_fire_department_rounded,
                      color: Colors.orangeAccent,
                      isSelected: selectedGoal == 'calories',
                      onTap: () {
                        setState(() {
                          selectedGoal = 'calories';
                        });
                      },
                    ),
                    _buildGoalCard(
                      context,
                      title: 'Workout',
                      subtitle: 'Earn 50 coins/session',
                      icon: Icons.fitness_center_rounded,
                      color: Colors.deepPurpleAccent,
                      isSelected: selectedGoal == 'workout',
                      onTap: () {
                        setState(() {
                          selectedGoal = 'workout';
                        });
                      },
                    ),
                  ]),
                ),
              ),

              // Button to connect with sections
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 20,
                  ),
                  child: ElevatedButton(
                    onPressed: selectedGoal == null
                        ? null
                        : () {
                            Widget screen;
                            switch (selectedGoal) {
                              case 'running':
                                screen = const RunningScreen();
                                break;
                              case 'water':
                                screen = const WaterTrackerScreen();
                                break;
                              case 'calories':
                                screen = const CaloriScreen();
                                break;
                              case 'workout':
                                screen = const WorkoutScreen();
                                break;
                              default:
                                return;
                            }
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (context) => screen),
                            );
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: selectedGoal == null
                          ? Colors.grey
                          : Colors.blue.shade900,
                      padding: const EdgeInsets.symmetric(
                        vertical: 15,
                        horizontal: 30,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                    ),
                    child: Text(
                      selectedGoal == null
                          ? 'Select a Goal First'
                          : 'Connect with ${selectedGoal!.toUpperCase()}',
                      style: const TextStyle(
                        fontSize: 18,
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),

              // Bottom Reward Summary Hint
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade900,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.stars,
                              color: Colors.amber,
                              size: 30,
                            ),
                            const SizedBox(width: 15),
                            const Expanded(
                              child: Text(
                                'You are 200 coins away from your next ₹500 Amazon Gift Card!',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGoalCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
    required bool isSelected,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.2) : Colors.white,
          borderRadius: BorderRadius.circular(25),
          border: isSelected ? Border.all(color: color, width: 3) : null,
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.2),
              blurRadius: 15,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 35,
              backgroundColor: color.withOpacity(0.1),
              child: Icon(icon, color: color, size: 40),
            ),
            const SizedBox(height: 15),
            Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 5),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
          ],
        ),
      ),
    );
  }
}
