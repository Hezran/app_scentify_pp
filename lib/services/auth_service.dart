import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Web client ID (client_type:3)
  static const String _webClientId =
      '292676788222-j6oo73ff6nthpiq326bo1hg6ot5l75sg.apps.googleusercontent.com';

  static bool _googleInitialized = false;
  Future<void> _ensureGoogleInitialized() async {
    if (!_googleInitialized) {
      await GoogleSignIn.instance.initialize(
        clientId: _webClientId,
        serverClientId: _webClientId,
      );
      _googleInitialized = true;
    }
  }

  // Current user stream
  Stream<User?> get user => _auth.authStateChanges();

  // Current user
  User? get currentUser => _auth.currentUser;

  // Sign in with Google (API baru)
  Future<UserCredential?> signInWithGoogle() async {
    try {
      await _ensureGoogleInitialized();

      GoogleSignInAccount? account;
      final light = GoogleSignIn.instance.attemptLightweightAuthentication();
      if (light != null) {
        account = await light;
      }
      account ??= await GoogleSignIn.instance.authenticate();

      final idToken = account.authentication.idToken;
      if (idToken == null) {
        throw PlatformException(code: 'NO_ID_TOKEN', message: 'ID token null');
      }

      final credential = GoogleAuthProvider.credential(idToken: idToken);
      final userCred = await _auth.signInWithCredential(credential);
      if (userCred.user != null) {
        await _saveUserToFirestore(userCred.user!);
      }
      debugPrint(
        '[AuthService] Google sign-in success uid=${userCred.user?.uid}',
      );
      return userCred;
    } on PlatformException catch (e) {
      debugPrint('[AuthService] PlatformException ${e.code} ${e.message}');
      if (('${e.message}'.contains('ApiException: 10'))) {
        debugPrint(
          '[AuthService] HINT: paket/SHA1/google-services.json/enable provider.',
        );
      }
      rethrow;
    } on FirebaseAuthException catch (e) {
      debugPrint('[AuthService] FirebaseAuthException ${e.code} ${e.message}');
      rethrow;
    } catch (e) {
      debugPrint('[AuthService] Unhandled Google sign-in error: $e');
      rethrow;
    }
  }

  // Sign in with email and password
  Future<UserCredential> signInWithEmailPassword(
    String email,
    String password,
  ) async {
    try {
      final UserCredential userCredential = await _auth
          .signInWithEmailAndPassword(email: email, password: password);
      return userCredential;
    } on FirebaseAuthException {
      rethrow;
    }
  }

  // Register with email and password
  Future<UserCredential> registerWithEmailPassword(
    String email,
    String password,
    String username,
  ) async {
    try {
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      // Update display name
      await userCredential.user?.updateDisplayName(username);

      // Save user data to Firestore
      if (userCredential.user != null) {
        await _saveUserToFirestore(userCredential.user!, username: username);
      }
      return userCredential;
    } on FirebaseAuthException {
      rethrow;
    }
  }

  // Save user data to Firestore
  Future<void> _saveUserToFirestore(User user, {String? username}) async {
    try {
      final ref = _firestore.collection('users').doc(user.uid);
      final snap = await ref.get();
      if (!snap.exists) {
        await ref.set({
          'uid': user.uid,
          'email': user.email,
          'displayName': username ?? user.displayName ?? '',
          'photoURL': user.photoURL ?? '',
          'createdAt': FieldValue.serverTimestamp(),
          'lastLoginAt': FieldValue.serverTimestamp(),
          'authProvider':
              user.providerData.isNotEmpty
                  ? user.providerData.first.providerId
                  : 'google',
        });
      } else {
        await ref.update({'lastLoginAt': FieldValue.serverTimestamp()});
      }
    } catch (e) {
      debugPrint('Error saving user: $e');
    }
  }

  // Sign out
  Future<void> signOut() async {
    try {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (e) {
        debugPrint('[AuthService] Google signOut warn: $e');
      }
      await _auth.signOut();
    } catch (e) {
      debugPrint('Error signing out: $e');
      rethrow;
    }
  }

  // Reset password
  Future<void> resetPassword(String email) =>
      _auth.sendPasswordResetEmail(email: email);

  // Check if user is signed in
  bool isSignedIn() => _auth.currentUser != null;

  // Get user display name
  String? getDisplayName() => _auth.currentUser?.displayName;

  // Get user email
  String? getEmail() => _auth.currentUser?.email;

  // Get user photo URL
  String? getPhotoURL() => _auth.currentUser?.photoURL;
}
