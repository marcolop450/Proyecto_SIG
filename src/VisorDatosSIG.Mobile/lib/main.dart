import 'package:flutter/material.dart';
import 'screens/login_screen.dart';

void main() {
  runApp(const VisorDatosSigMobileApp());
}

class VisorDatosSigMobileApp extends StatelessWidget {
  const VisorDatosSigMobileApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'HidroRed Móvil',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2E4636),
          primary: const Color(0xFF2E4636),
          secondary: const Color(0xFFA86B32),
          surface: const Color(0xFFFFFFFF),
        ),
        scaffoldBackgroundColor: const Color(0xFFF5F3EC),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFFFFFFF),
          foregroundColor: Color(0xFF2C2D2A),
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          centerTitle: false,
          shape: Border(bottom: BorderSide(color: Color(0xFFE2DFD6))),
          titleTextStyle: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Color(0xFF2C2D2A),
            letterSpacing: -0.3,
          ),
        ),
      ),
      home: const LoginScreen(),
    );
  }
}
