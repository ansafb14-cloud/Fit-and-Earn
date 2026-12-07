import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class WaterTrackerScreen extends StatefulWidget {
  const WaterTrackerScreen({super.key});

  @override
  State<WaterTrackerScreen> createState() => _WaterTrackerScreenState();
}

class _WaterTrackerScreenState extends State<WaterTrackerScreen> with TickerProviderStateMixin {
  double _currentWater = 0; // in ml
  double _goalWater = 3000; // default 3000 ml
  int _earnedCoins = 0;
  bool _isGoalEditing = true;
  
  DateTime? _lastClickTime;
  bool _goalReached = false;
  
  late AnimationController _waveController;

  @override
  void initState() {
    super.initState();
    _waveController = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat();
    _loadData();
  }

  @override
  void dispose() {
    _waveController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _earnedCoins = prefs.getInt('water_coins') ?? 0;
      // Load current water for the day if you want it to persist over restarts
    });
  }

  void _addWater(double amount) {
    final now = DateTime.now();
    // Restrict sudden clicks (fraud prevention) - 5 minutes cooldown
    if (_lastClickTime != null && now.difference(_lastClickTime!).inMinutes < 5) {
      final remainingMinutes = 5 - now.difference(_lastClickTime!).inMinutes;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please wait $remainingMinutes more minute(s) before adding water.'),
          backgroundColor: Colors.orangeAccent,
          duration: const Duration(seconds: 3),
        ),
      );
      return;
    }
    _lastClickTime = now;

    HapticFeedback.heavyImpact();
    setState(() {
      _currentWater += amount;
      if (_currentWater >= _goalWater && !_goalReached) {
        _goalReached = true;
        _showRewardDialog();
      }
    });
  }

  void _showRewardDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1A1A2E),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: Colors.blueAccent.withOpacity(0.3))),
          title: Row(
            children: const [
              Icon(Icons.emoji_events, color: Colors.yellowAccent, size: 30),
              SizedBox(width: 10),
              Text('Goal Achieved!', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ],
          ),
          content: const Text(
            'You have completed your daily water consumption! Collect your daily earning and it will be added to your monthly collections.',
            style: TextStyle(color: Colors.white70, height: 1.5),
          ),
          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2A86FF),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () async {
                final prefs = await SharedPreferences.getInstance();
                int currentCoins = prefs.getInt('water_coins') ?? 0;
                await prefs.setInt('water_coins', currentCoins + 50); // Give 50 coins
                setState(() {
                  _earnedCoins += 50;
                });
                if (mounted) Navigator.pop(context);
              },
              child: const Text('Collect Reward', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  Widget _buildGlassCard({required Widget child, EdgeInsetsGeometry padding = const EdgeInsets.all(20)}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white.withOpacity(0.1)),
          ),
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    double fillPercent = (_currentWater / _goalWater).clamp(0.0, 1.0);

    return Scaffold(
      backgroundColor: const Color(0xFF030711),
      body: Stack(
        children: [
          // Background Glows
          Positioned(
            top: -100,
            left: -50,
            child: Container(
              width: 300, height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [Colors.blueAccent.withOpacity(0.3), Colors.transparent]),
              ),
            ),
          ),
          Positioned(
            bottom: -50,
            right: -50,
            child: Container(
              width: 250, height: 250,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [Colors.cyanAccent.withOpacity(0.2), Colors.transparent]),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
              child: Column(
                children: [
                  // Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text('Hydration', style: TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)),
                          Text('Daily Tracker', style: TextStyle(color: Colors.white54, fontSize: 14)),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0B1728),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.blueAccent.withOpacity(0.5)),
                          boxShadow: [BoxShadow(color: Colors.blueAccent.withOpacity(0.2), blurRadius: 10)]
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.monetization_on, color: Color(0xFF76FF03), size: 18),
                            const SizedBox(width: 6),
                            Text('$_earnedCoins', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                          ],
                        ),
                      )
                    ],
                  ),
                  const SizedBox(height: 30),
                  
                  // Goal Setter
                  _buildGlassCard(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Daily Goal', style: TextStyle(color: Colors.white70, fontSize: 16, fontWeight: FontWeight.w600)),
                            Row(
                              children: [
                                Text('${_goalWater.toInt()} ml', style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                                if (!_isGoalEditing) ...[
                                  const SizedBox(width: 8),
                                  GestureDetector(
                                    onTap: () => setState(() => _isGoalEditing = true),
                                    child: const Icon(Icons.edit, color: Colors.blueAccent, size: 20),
                                  ),
                                ]
                              ],
                            ),
                          ],
                        ),
                        if (_isGoalEditing) ...[
                          const SizedBox(height: 10),
                          SliderTheme(
                            data: SliderTheme.of(context).copyWith(
                              activeTrackColor: const Color(0xFF2A86FF),
                              inactiveTrackColor: Colors.white12,
                              thumbColor: const Color(0xFF00F2FE),
                              overlayColor: const Color(0xFF00F2FE).withOpacity(0.2),
                              trackHeight: 6,
                            ),
                            child: Slider(
                              value: _goalWater,
                              min: 1000,
                              max: 5000,
                              divisions: 40,
                              label: '${_goalWater.toInt()} ml',
                              onChanged: (val) {
                                setState(() {
                                  _goalWater = val;
                                  _goalReached = _currentWater >= _goalWater;
                                });
                              },
                              onChangeEnd: (val) {
                                setState(() {
                                  _isGoalEditing = false;
                                });
                              },
                            ),
                          ),
                        ]
                      ],
                    ),
                  ),
                  
                  const Spacer(),
                  
                  // Bottle Visualization
                  SizedBox(
                    height: 320,
                    width: 160,
                    child: Stack(
                      alignment: Alignment.bottomCenter,
                      children: [
                        // Bottle outline
                        Container(
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.blueAccent.withOpacity(0.4), width: 3),
                            borderRadius: BorderRadius.circular(40),
                            color: Colors.white.withOpacity(0.03),
                            boxShadow: [
                              BoxShadow(color: Colors.blueAccent.withOpacity(0.15), blurRadius: 30, spreadRadius: 2)
                            ]
                          ),
                        ),
                        // Water fill
                        ClipRRect(
                          borderRadius: BorderRadius.circular(37),
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 1000),
                              curve: Curves.easeOutBack,
                              height: 314 * fillPercent,
                              width: 154,
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [Color(0xFF4FACFE), Color(0xFF00F2FE)],
                                ),
                                boxShadow: [
                                  BoxShadow(color: Color(0xFF00F2FE), blurRadius: 20, spreadRadius: -5)
                                ]
                              ),
                            ),
                          ),
                        ),
                        // Overlay metrics
                        Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '${(fillPercent * 100).toInt()}%', 
                                style: const TextStyle(
                                  color: Colors.white, 
                                  fontSize: 40, 
                                  fontWeight: FontWeight.bold, 
                                  shadows: [Shadow(blurRadius: 15, color: Colors.black)]
                                )
                              ),
                              const SizedBox(height: 5),
                              Text(
                                '${_currentWater.toInt()} ml', 
                                style: const TextStyle(
                                  color: Colors.white, 
                                  fontSize: 16, 
                                  fontWeight: FontWeight.w600,
                                  shadows: [Shadow(blurRadius: 15, color: Colors.black)]
                                )
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  
                  const Spacer(),
                  
                  // Quick add buttons
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text('Quick Add', style: TextStyle(color: Colors.white70, fontSize: 16, fontWeight: FontWeight.w600)),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildAddBtn(50),
                      _buildAddBtn(100),
                      _buildAddBtn(150),
                      _buildAddBtn(200),
                    ],
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddBtn(double amount) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _addWater(amount),
        borderRadius: BorderRadius.circular(20),
        splashColor: const Color(0xFF00F2FE).withOpacity(0.3),
        child: Container(
          width: 75,
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: const Color(0xFF0B1728),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.blueAccent.withOpacity(0.4)),
            boxShadow: [BoxShadow(color: Colors.blueAccent.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 4))]
          ),
          child: Column(
            children: [
              const Icon(Icons.water_drop, color: Color(0xFF00F2FE), size: 28),
              const SizedBox(height: 8),
              Text('+${amount.toInt()}ml', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
            ],
          ),
        ),
      ),
    );
  }
}