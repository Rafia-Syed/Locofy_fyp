import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

import '../models/user_model.dart';
import '../services/firebase_auth_service.dart';

class AuthProvider extends ChangeNotifier {
  bool loading = false;
  UserModel? userModel;
  final FirebaseAuthService _authService = FirebaseAuthService();

  void toggleLoading(bool value) {
    loading = value;
    notifyListeners();
  }

  void setUser(UserModel? userModel) {
    this.userModel = userModel;
    notifyListeners();
  }

  void clearUser() {
    userModel = null;
    notifyListeners();
  }

  Future<void> fetchAndSetUser(String userId) async {
    try {
      toggleLoading(true);
      final userData = await _authService.getUser(userId);
      setUser(userData);
    } catch (e) {
      if (kDebugMode) {
        print("Error fetching user data: $e");
      }
    } finally {
      toggleLoading(false);
    }
  }
}
