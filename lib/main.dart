import 'package:flutter/material.dart';
import 'login_screen.dart';

void main() {
  runApp(const FitAndEarnApp());
}

class FitAndEarnApp extends StatelessWidget {
  const FitAndEarnApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Fit and Earn',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blueAccent),
        useMaterial3: true,
      ),
      home: const LoginScreen(),
    );
  }
}
