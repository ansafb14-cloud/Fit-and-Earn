import 'package:flutter/material.dart';
import 'dart:async';
import 'models/food_item.dart';
import 'api_service.dart';

class FoodSearchDelegate extends SearchDelegate<FoodItem?> {
  final ApiService apiService = ApiService();
  Timer? _debounce;

  @override
  String get searchFieldLabel => 'Search global foods...';

  @override
  ThemeData appBarTheme(BuildContext context) {
    final theme = Theme.of(context);
    return theme.copyWith(
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: IconThemeData(color: Colors.black87),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        border: InputBorder.none,
        hintStyle: TextStyle(color: Colors.grey),
      ),
    );
  }

  @override
  List<Widget>? buildActions(BuildContext context) {
    return [
      if (query.isNotEmpty)
        IconButton(
          icon: const Icon(Icons.clear),
          onPressed: () {
            query = '';
            showSuggestions(context);
          },
        ),
    ];
  }

  @override
  Widget? buildLeading(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back),
      onPressed: () => close(context, null),
    );
  }

  @override
  Widget buildResults(BuildContext context) {
    return _buildFutureBuilder();
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    if (query.isEmpty) {
      return const Center(
        child: Text('Type to search for foods (e.g. Apple, Chicken)'),
      );
    }
    return _buildFutureBuilder();
  }

  Widget _buildFutureBuilder() {
    return FutureBuilder<List<FoodItem>>(
      future: _searchDebounced(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: Color(0xFF3EB489)));
        } else if (snapshot.hasError) {
          return const Center(child: Text('Error searching foods.'));
        } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(child: Text('No results found.'));
        }

        final foods = snapshot.data!;
        return ListView.builder(
          itemCount: foods.length,
          itemBuilder: (context, index) {
            final food = foods[index];
            return ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFFE8F5E9),
                child: Icon(Icons.fastfood, color: Color(0xFF3EB489)),
              ),
              title: Text(food.name, style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text('${food.calories} kcal • P: ${food.protein}g • F: ${food.fat}g • C: ${food.carbs}g'),
              onTap: () {
                close(context, food);
              },
            );
          },
        );
      },
    );
  }

  Future<List<FoodItem>> _searchDebounced() async {
    Completer<List<FoodItem>> completer = Completer();
    
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    
    _debounce = Timer(const Duration(milliseconds: 500), () async {
      final results = await apiService.searchFood(query);
      completer.complete(results);
    });
    
    return completer.future;
  }
}
