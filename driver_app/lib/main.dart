import 'package:flutter/material.dart';
import 'screens/driver_login_screen.dart';

void main() {
  runApp(const SmartBajajDriverApp());
}

class SmartBajajDriverApp extends StatelessWidget {
  const SmartBajajDriverApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Smart Bajaj Driver',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.amber),
        useMaterial3: true,
      ),
      home: const DriverLoginScreen(),
    );
  }
}
