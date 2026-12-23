import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Encapsulates Firebase Auth + Google Sign-In across Web and native mobile platforms.
class AuthService {
  AuthService({FirebaseAuth? firebaseAuth, GoogleSignIn? googleSignIn})
      : _providedAuth = firebaseAuth,
        _googleSignIn = googleSignIn ?? GoogleSignIn();

  final FirebaseAuth? _providedAuth;
  final GoogleSignIn _googleSignIn;

  FirebaseAuth? get _auth {
    if (_providedAuth != null) return _providedAuth;
    if (Firebase.apps.isEmpty) return null;
    return FirebaseAuth.instance;
  }

  bool get isReady => _auth != null;

  User? get currentUser => _auth?.currentUser;

  Stream<User?> get authStateChanges =>
      _auth?.authStateChanges() ?? const Stream<User?>.empty();

  Future<String?> getIdToken() async {
    final user = currentUser;
    if (user == null) return null;
    try {
      return await user.getIdToken();
    } catch (_) {
      return null;
    }
  }

  Future<User?> signInWithGoogle() async {
    final auth = _auth;
    if (auth == null) {
      throw Exception('Firebase is not initialized yet.');
    }

    if (kIsWeb) {
      final provider = GoogleAuthProvider();
      final credential = await auth.signInWithPopup(provider);
      return credential.user;
    }

    final googleUser = await _googleSignIn.signIn();
    if (googleUser == null) return null; // User cancelled

    final googleAuth = await googleUser.authentication;
    final oauthCredential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );
    final userCredential = await auth.signInWithCredential(oauthCredential);
    return userCredential.user;
  }

  Future<void> signOut() async {
    final auth = _auth;
    if (auth == null) return;
    if (!kIsWeb) {
      await _googleSignIn.signOut().catchError((_) => null);
    }
    await auth.signOut();
  }
}
