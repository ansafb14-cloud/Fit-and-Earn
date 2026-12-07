class FoodItem {
  final String id;
  final String name;
  final double calories;
  final double protein;
  final double fat;
  final double carbs;

  FoodItem({
    required this.id,
    required this.name,
    required this.calories,
    required this.protein,
    required this.fat,
    required this.carbs,
  });

  factory FoodItem.fromJson(Map<String, dynamic> json) {
    // OpenFoodFacts specific parsing logic
    final nutriments = json['nutriments'] ?? {};
    
    return FoodItem(
      id: json['id']?.toString() ?? '',
      name: json['product_name'] ?? 'Unknown Food',
      calories: (nutriments['energy-kcal_100g'] ?? 0.0).toDouble(),
      protein: (nutriments['proteins_100g'] ?? 0.0).toDouble(),
      fat: (nutriments['fat_100g'] ?? 0.0).toDouble(),
      carbs: (nutriments['carbohydrates_100g'] ?? 0.0).toDouble(),
    );
  }
}
