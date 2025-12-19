import 'package:flutter/material.dart';

class ThemeProvider extends ChangeNotifier {
  // Use ThemeMode as the single source of truth.
  ThemeMode _themeMode = ThemeMode.system;

  ThemeMode get themeMode => _themeMode;

  // Expose isDarkMode based on the current system brightness setting
  // if ThemeMode.system is active, or based on the explicit mode otherwise.
  // We use this getter in the UI (like student_dashboard.dart) for quick checks.
  bool get isDarkMode {
    // Note: When ThemeMode.system is active, the UI must rely on
    // Theme.of(context).brightness == Brightness.dark to know the *actual* mode.
    // However, for the provider logic, we simplify:
    return _themeMode == ThemeMode.dark;
  }

  // Setters consolidated for clarity:

  // 1. Sets the mode explicitly (called internally or via settings screen)
  void setThemeMode(ThemeMode mode) {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
  }

  // 2. Simple toggle functionality (called by the UI button)
  void toggleTheme() {
    // If system mode is active, toggling should switch to an explicit mode (e.g., dark).
    // If an explicit mode is active, it switches to the other explicit mode.
    if (_themeMode == ThemeMode.light) {
      _themeMode = ThemeMode.dark;
    } else {
      // If currently dark OR system, switch to light.
      _themeMode = ThemeMode.light;
    }
    notifyListeners();
  }
}