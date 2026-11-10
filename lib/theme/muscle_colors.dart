import 'package:flutter/material.dart';

/// Muscle group colors for badges and visual indicators
class MuscleColors {
  /// Catalog keys use spaces and dashes (`lower back`); [muscleColorMap] uses
  /// identifiers, matching the ICU select keys in the localizations.
  static String _normalize(String muscle) =>
      muscle.replaceAll(RegExp('[^a-z]'), '_');
  static const Map<String, Color> muscleColorMap = {
    'chest': Color(0xFF2196F3),        // Petto - Blue
    'quadriceps': Color(0xFF4CAF50),   // Quadricipiti - Green
    'hamstrings': Color(0xFF8BC34A),   // Femorali - Light Green
    'shoulders': Color(0xFFFF9800),    // Spalle - Orange
    'biceps': Color(0xFF9C27B0),       // Bicipiti - Purple
    'triceps': Color(0xFF673AB7),      // Tricipiti - Dark Purple
    'lats': Color(0xFF00BCD4),         // Dorso - Cyan
    'abdominals': Color(0xFFFF5722),   // Addominali - Deep Orange
    'glutes': Color(0xFFE91E63),       // Glutei - Pink
    'calves': Color(0xFF607D8B),       // Polpacci - Blue Grey
    'forearms': Color(0xFF795548),     // Avambracci - Brown
    'traps': Color(0xFF607D8B),        // Trapezio - Blue Grey
    'lower_back': Color(0xFF795548),   // Lower Back - Brown
    'middle_back': Color(0xFF009688),  // Middle Back - Teal
    'neck': Color(0xFF455A64),         // Neck - Blue Grey 700
    'adductors': Color(0xFF3F51B5),    // Adductors - Indigo
    'abductors': Color(0xFF00BCD4),    // Abductors - Cyan
  };
  
  /// Get color for a muscle group, returns grey if not found
  static Color getMuscleColor(String? muscle) {
    if (muscle == null) return Colors.grey;
    return muscleColorMap[_normalize(muscle.toLowerCase())] ?? Colors.grey;
  }
  
  /// Get color with opacity for backgrounds
  static Color getMuscleColorWithOpacity(String? muscle, double opacity) {
    return getMuscleColor(muscle).withValues(alpha: opacity);
  }
}
