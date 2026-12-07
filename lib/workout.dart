import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class WorkoutScreen extends StatefulWidget {
  const WorkoutScreen({super.key});

  @override
  _WorkoutScreenState createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends State<WorkoutScreen> {
  // Stats
  double suggestedCalories = 2200;
  double consumedCalories = 0;
  int earnedCoins = 0;
  
  // Macros (Current / Target)
  double protein = 45; double targetProtein = 150;
  double carbs = 120; double targetCarbs = 300;
  double fats = 30; double targetFats = 80;

  List<Map<String, dynamic>> foods = [];

  void _addFoodLogic(String name, double calories) {
    HapticFeedback.lightImpact();
    setState(() {
      foods.insert(0, {'name': name, 'calories': calories, 'time': 'Just now'});
      consumedCalories += calories;
      // Business Logic: 1 coin for every 100 calories logged (or based on your preference)
      earnedCoins += (calories / 10).toInt(); 
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Nutrition Hub', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
        actions: [
          _buildCoinBadge(),
          const SizedBox(width: 16),
        ],
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          children: [
            _buildMainStatsCard(),
            const SizedBox(height: 24),
            _buildActionButtons(),
            const SizedBox(height: 24),
            _buildFoodDiary(),
          ],
        ),
      ),
    );
  }

  Widget _buildCoinBadge() {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.amber.shade100,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          const Icon(Icons.monetization_on, color: Colors.orange, size: 20),
          const SizedBox(width: 4),
          Text('$earnedCoins', style: const TextStyle(color: Colors.orange, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildMainStatsCard() {
    double progress = (consumedCalories / suggestedCalories).clamp(0.0, 1.0);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.orange.shade400, Colors.deepOrange.shade400],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(color: Colors.orange.withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 10)),
        ],
      ),
      child: Column(
        children: [
          const Text('Calories Remaining', style: TextStyle(color: Colors.white70, fontSize: 16)),
          const SizedBox(height: 8),
          Text(
            '${(suggestedCalories - consumedCalories).toInt()}',
            style: const TextStyle(color: Colors.white, fontSize: 48, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 20),
          _buildMacroRow(),
        ],
      ),
    );
  }

  Widget _buildMacroRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _macroCircularProgress('Protein', protein / targetProtein, Colors.blue),
        _macroCircularProgress('Carbs', carbs / targetCarbs, Colors.green),
        _macroCircularProgress('Fats', fats / targetFats, Colors.yellow),
      ],
    );
  }

  Widget _macroCircularProgress(String label, double percent, Color color) {
    return Column(
      children: [
        SizedBox(
          width: 50, height: 50,
          child: CircularProgressIndicator(
            value: percent,
            strokeWidth: 5,
            backgroundColor: Colors.white24,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
        const SizedBox(height: 8),
        Text(label, style: const TextStyle(color: Colors.white, fontSize: 12)),
      ],
    );
  }

  Widget _buildActionButtons() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          _expandedButton(Icons.qr_code_scanner, "Scan", Colors.blue, () {}),
          const SizedBox(width: 16),
          _expandedButton(Icons.add_rounded, "Add", Colors.green, () {
             _addFoodLogic("Manual Entry", 250); // Dummy for testing
          }),
        ],
      ),
    );
  }

  Widget _expandedButton(IconData icon, String label, Color color, VoidCallback onTap) {
    return Expanded(
      child: ElevatedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 20),
        label: Text(label),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          elevation: 0,
        ),
      ),
    );
  }

  Widget _buildFoodDiary() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(topLeft: Radius.circular(30), topRight: Radius.circular(30)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Daily Log", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          foods.isEmpty 
            ? const Center(child: Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Text("No meals yet. Fuel up to earn!", style: TextStyle(color: Colors.grey)),
            ))
            : ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: foods.length,
                itemBuilder: (context, index) => _foodTile(foods[index]),
              ),
        ],
      ),
    );
  }

  Widget _foodTile(Map<String, dynamic> food) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: Colors.orange.shade50, borderRadius: BorderRadius.circular(12)),
        child: const Icon(Icons.restaurant_menu, color: Colors.orange),
      ),
      title: Text(food['name'], style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(food['time']),
      trailing: Text('+${food['calories']} kcal', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.deepOrange)),
    );
  }
}