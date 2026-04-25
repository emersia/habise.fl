import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF2E7D32), 
        surface: const Color(0xFFF8F9FA), 
      ),
      scaffoldBackgroundColor: const Color(0xFFF8F9FA),
      textTheme: GoogleFonts.manropeTextTheme().copyWith(
        displayLarge: GoogleFonts.lexend(fontSize: 57, fontWeight: FontWeight.bold),
        displayMedium: GoogleFonts.lexend(fontSize: 45, fontWeight: FontWeight.bold),
        displaySmall: GoogleFonts.lexend(fontSize: 36, fontWeight: FontWeight.bold),
        headlineLarge: GoogleFonts.lexend(fontSize: 32, fontWeight: FontWeight.bold),
        headlineMedium: GoogleFonts.lexend(fontSize: 28, fontWeight: FontWeight.bold),
        headlineSmall: GoogleFonts.lexend(fontSize: 24, fontWeight: FontWeight.bold),
        titleLarge: GoogleFonts.lexend(fontSize: 22, fontWeight: FontWeight.w600),
        titleMedium: GoogleFonts.lexend(fontSize: 16, fontWeight: FontWeight.w500),
        titleSmall: GoogleFonts.lexend(fontSize: 14, fontWeight: FontWeight.w500),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFFF8F9FA),
        elevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: Colors.black87),
        titleTextStyle: TextStyle(
          color: Colors.black87,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 2,
        shadowColor: const Color(0x0D000000),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24), // 24dp requested
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: Colors.white,
        elevation: 0,
        selectedItemColor: Color(0xFF2E7D32),
        unselectedItemColor: Colors.grey,
      ),
    );
  }
}
