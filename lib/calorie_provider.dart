import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'dart:async';
import 'models/food_item.dart';

class CalorieProvider extends ChangeNotifier {
  double _dailyGoal = 2200;
  double _consumedCalories = 0;
  double _protein = 0;
  double _fat = 0;
  double _carbs = 0;
  
  // A map storing YYYY-MM-DD -> whether the goal was met (true) or not (false).
  Map<String, bool> _history = {};
  
  List<FoodItem> _loggedFoods = [];

  // Anti-fraud and Reward tracking
  DateTime? _lastAddFoodTime;
  int _earnedCoins = 0;
  String? _rewardGivenDate;
  
  // Midnight Reset Tracking
  String? _lastOpenedDate;
  Timer? _midnightTimer;

  double get dailyGoal => _dailyGoal;
  double get consumedCalories => _consumedCalories;
  double get protein => _protein;
  double get fat => _fat;
  double get carbs => _carbs;
  Map<String, bool> get history => _history;
  List<FoodItem> get loggedFoods => _loggedFoods;
  int get earnedCoins => _earnedCoins;

  CalorieProvider() {
    _loadData();
    _mockHistoryData();
    _setupMidnightTimer();
  }

  @override
  void dispose() {
    _midnightTimer?.cancel();
    super.dispose();
  }

  void updateDailyGoal(double newGoal) {
    _dailyGoal = newGoal;
    _saveData();
    notifyListeners();
  }

  // Returns an error message if failed, or a success/reward message.
  Map<String, dynamic> addFood(FoodItem food) {
    final now = DateTime.now();

    // Anti-fraud: Cooldown of 5 seconds between adding foods
    if (_lastAddFoodTime != null) {
      final difference = now.difference(_lastAddFoodTime!).inSeconds;
      if (difference < 5) {
        return {'success': false, 'message': 'Please wait 5 seconds before adding another item (Anti-fraud protection).'};
      }
    }

    _lastAddFoodTime = now;
    _loggedFoods.add(food);
    _consumedCalories += food.calories;
    _protein += food.protein;
    _fat += food.fat;
    _carbs += food.carbs;
    
    // Update today's history based on goal
    _updateTodayHistory();
    
    int rewardCoins = 0;
    final todayStr = now.toIso8601String().split('T').first;

    // Check if goal met for the first time today
    if (_consumedCalories >= _dailyGoal && _rewardGivenDate != todayStr) {
      _rewardGivenDate = todayStr;
      rewardCoins = 50; // Reward 50 coins for hitting the daily calorie goal
      _earnedCoins += rewardCoins;
    }

    _saveData();
    notifyListeners();

    if (rewardCoins > 0) {
      return {'success': true, 'rewarded': true, 'message': 'Goal reached! You earned $rewardCoins coins!'};
    } else {
      return {'success': true, 'rewarded': false, 'message': 'Food added successfully.'};
    }
  }

  void _updateTodayHistory() {
    final today = DateTime.now().toIso8601String().split('T').first;
    _history[today] = _consumedCalories >= _dailyGoal;
  }

  Future<void> _saveData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('dailyGoal', _dailyGoal);
    await prefs.setDouble('consumedCalories', _consumedCalories);
    await prefs.setDouble('protein', _protein);
    await prefs.setDouble('fat', _fat);
    await prefs.setDouble('carbs', _carbs);
    await prefs.setString('history', json.encode(_history));
    await prefs.setInt('calorie_coins', _earnedCoins);
    if (_rewardGivenDate != null) {
      await prefs.setString('calorie_reward_date', _rewardGivenDate!);
    }
    
    final todayStr = DateTime.now().toIso8601String().split('T').first;
    await prefs.setString('calorie_last_opened_date', todayStr);
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    _dailyGoal = prefs.getDouble('dailyGoal') ?? 2200;
    _consumedCalories = prefs.getDouble('consumedCalories') ?? 0;
    _protein = prefs.getDouble('protein') ?? 0;
    _fat = prefs.getDouble('fat') ?? 0;
    _carbs = prefs.getDouble('carbs') ?? 0;
    
    final historyStr = prefs.getString('history');
    if (historyStr != null) {
      _history = Map<String, bool>.from(json.decode(historyStr));
    }
    
    _earnedCoins = prefs.getInt('calorie_coins') ?? 0;
    _rewardGivenDate = prefs.getString('calorie_reward_date');
    _lastOpenedDate = prefs.getString('calorie_last_opened_date');
    
    _checkMidnightReset();
  }

  void _checkMidnightReset() {
    final todayStr = DateTime.now().toIso8601String().split('T').first;
    if (_lastOpenedDate != null && _lastOpenedDate != todayStr) {
      _resetDailyData();
    } else {
      notifyListeners();
    }
  }

  void _setupMidnightTimer() {
    final now = DateTime.now();
    final nextMidnight = DateTime(now.year, now.month, now.day + 1);
    final durationToMidnight = nextMidnight.difference(now);

    _midnightTimer?.cancel();
    _midnightTimer = Timer(durationToMidnight, () {
      _resetDailyData();
      _setupMidnightTimer(); // Setup for the next day
    });
  }

  void _resetDailyData() {
    _consumedCalories = 0;
    _protein = 0;
    _fat = 0;
    _carbs = 0;
    _loggedFoods.clear();
    _saveData();
    notifyListeners();
  }

  // Generate some mock history for the heatmap so it looks good visually initially.
  void _mockHistoryData() {
    if (_history.length < 5) {
      final today = DateTime.now();
      for (int i = 1; i <= 35; i++) {
        final date = today.subtract(Duration(days: i));
        final dateString = date.toIso8601String().split('T').first;
        // Randomly set goal met or not
        _history[dateString] = (i % 3 == 0 || i % 5 == 0); 
      }
      notifyListeners();
    }
  }
}
