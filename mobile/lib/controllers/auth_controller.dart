import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../services/auth_service.dart';

/// MVC Controller exposing Firebase Google Sign-In state via Provider.
class AuthController extends ChangeNotifier {
  AuthController({AuthService? authService})
      : _authService = authService ?? AuthService() {
    _user = _authService.currentUser;
    _subscription = _authService.authStateChanges.listen((user) {
      _user = user;
      notifyListeners();
    });
  }

  final AuthService _authService;
  StreamSubscription<User?>? _subscription;

  User? _user;
  bool _isSigningIn = false;
  String? _errorMessage;

  User? get user => _user;
  bool get isSignedIn => _user != null;
  bool get isSigningIn => _isSigningIn;
  bool get isFirebaseReady => _authService.isReady;
  String? get errorMessage => _errorMessage;
  String get displayName => _user?.displayName ?? _user?.email ?? 'Faculty';
  String? get photoUrl => _user?.photoURL;

  Future<String?> getIdToken() => _authService.getIdToken();

  Future<bool> signInWithGoogle() async {
    if (!_authService.isReady) {
      _errorMessage = 'Cloud sign-in is unavailable in offline test mode.';
      notifyListeners();
      return false;
    }

    _isSigningIn = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _user = await _authService.signInWithGoogle();
      return _user != null;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      _isSigningIn = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    await _authService.signOut();
    _user = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
