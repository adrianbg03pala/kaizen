import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/user_preferences.dart';
import '../services/preferences_service.dart';
import 'package:flutter/foundation.dart';

class UserPreferencesNotifier extends StateNotifier<UserPreferences?> {
  UserPreferencesNotifier() : super(null);

  Future<void> loadPreferences(String uid) async {
    try {
      final prefs = await PreferencesService.getPreferences(uid);
      state = prefs ??
          UserPreferences(
            uid: uid,
            trainingType: 'gym',
            wantsNutrition: false,
            onboardingCompleted: false,
            createdAt: DateTime.now(),
          );
    } catch (e) {
      debugPrint('Error cargando preferencias: $e');
    }
  }

  Future<void> savePreferences(UserPreferences prefs) async {
    await PreferencesService.savePreferences(prefs);
    state = prefs;
  }

  Future<void> resetPreferences() async {
    if (state == null) return;
    await PreferencesService.resetPreferences(state!.uid);
    state = UserPreferences(
      uid: state!.uid,
      trainingType: 'gym',
      wantsNutrition: false,
      onboardingCompleted: false,
      createdAt: state!.createdAt,
    );
  }
}

final userPreferencesProvider =
    StateNotifierProvider<UserPreferencesNotifier, UserPreferences?>((ref) {
  return UserPreferencesNotifier();
});
