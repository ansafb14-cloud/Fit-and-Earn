import 'dart:convert';
import 'package:http/http.dart' as http;
import 'models/food_item.dart';
import 'data/local_foods.dart';

class ApiService {
  // Using OpenFoodFacts API as it's a global, free API requiring no auth key.
  static const String _baseUrl = 'https://world.openfoodfacts.org/cgi/search.pl';

  Future<List<FoodItem>> searchFood(String query) async {
    if (query.isEmpty) return [];
    
    final lowerQuery = query.toLowerCase();

    // 1. Search our local database first (Kerala/Indian foods)
    final localResults = localIndianFoods.where((food) {
      return food.name.toLowerCase().contains(lowerQuery);
    }).toList();

    // 2. Search OpenFoodFacts
    final url = Uri.parse(
        '$_baseUrl?search_terms=$query&search_simple=1&action=process&json=1&page_size=10');

    List<FoodItem> apiResults = [];
    try {
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['products'] != null) {
          final List<dynamic> products = data['products'];
          apiResults = products
              .where((p) => p['nutriments'] != null && p['product_name'] != null)
              .map((p) => FoodItem.fromJson(p))
              .toList();
        }
      }
    } catch (e) {
      print('Error fetching food data: $e');
    }

    // Combine local and API results, showing local results first
    return [...localResults, ...apiResults];
  }
}

