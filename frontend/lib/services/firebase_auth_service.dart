import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:locofy/models/user_model.dart';
import 'package:locofy/utils/utils.dart';

class FirebaseAuthService {
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;

  Future<dynamic> signInWithEmailAndPassword(
    String email,
    String password,
  ) async {
    try {
      final UserCredential userCredential = await _firebaseAuth
          .signInWithEmailAndPassword(email: email, password: password);
      return userCredential.user;
    } catch (e) {
      if (kDebugMode) print(e.toString());
      return e;
    }
  }

  Future<dynamic> createUserWithEmailAndPassword(
    String email,
    String password,
  ) async {
    try {
      final UserCredential userCredential = await _firebaseAuth
          .createUserWithEmailAndPassword(email: email, password: password);
      return userCredential.user;
    } catch (e) {
      if (kDebugMode) print(e.toString());
      return e;
    }
  }

  Future<void> updatePassword({
    required String password,
    required BuildContext context,
  }) async {
    try {
      User? user = _firebaseAuth.currentUser;
      if (user != null) {
        await user.updatePassword(password);

        Utils.showSnackBarMessage(
          context,
          "Password has been successfully updated",
          type: MessageType.success,
        );
      } else {
        Utils.showSnackBarMessage(
          context,
          "User is not logged in.",
          type: MessageType.error,
        );
      }
    } on FirebaseAuthException catch (e) {
      Utils.showSnackBarMessage(
        context,
        "Error in updating password: ${e.message}",
        type: MessageType.error,
      );
    } catch (e) {
      Utils.showSnackBarMessage(
        context,
        "An unexpected error occurred: $e",
        type: MessageType.error,
      );
    }
  }

  Future<void> signOut() async {
    return _firebaseAuth.signOut();
  }

  Future<void> addUser(UserModel userModel) async {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(userModel.id)
        .set(userModel.toJson());
  }

  Future<void> updateUser(UserModel userModel) async {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(userModel.id)
        .update(userModel.toJson());
  }

  Future<UserModel> getUser(String id) async {
    final DocumentSnapshot documentSnapshot = await FirebaseFirestore.instance
        .collection('users')
        .doc(id)
        .get();
    return UserModel.fromJson(documentSnapshot.data()! as Map<String, dynamic>);
  }

  Future<User?> getCurrentUser() async {
    return _firebaseAuth.currentUser;
  }

  Future<Map<String, bool>> resetPassword({
    required String email,
    required BuildContext context,
  }) async {
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      Utils.showSnackBarMessage(
        context,
        "Reset password link has been sent to your email",
        type: MessageType.success,
      );

      return {"Reset password link has been sent to your email ": true};
    } on FirebaseAuthException catch (e) {
      Utils.showSnackBarMessage(
        context,
        "Error in resetting password:${e.message}",
        type: MessageType.error,
      );

      return {e.message.toString(): false};
    }
  }

  Future<String?> fetchDeviceToken(String userId) async {
    try {
      // Get the user's document from Firestore using userId
      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .get();

      if (userDoc.exists) {
        String? deviceToken = userDoc['deviceToken'];
        return deviceToken;
      } else {
        if (kDebugMode) {
          print("User does not exist");
        }
        return null;
      }
    } catch (e) {
      if (kDebugMode) {
        print("Error fetching device tokens: $e");
      }
      return null;
    }
  }

  Future<void> updateDeviceToken({
    required String userId,
    required String deviceToken,
  }) async {
    try {
      await FirebaseFirestore.instance.collection('users').doc(userId).update({
        'deviceToken': deviceToken,
      });
    } catch (e) {
      if (kDebugMode) {
        print("Error updating device token: $e");
      }
    }
  }

  /// Sign in with Google
  /// Returns User if successful, or error if failed
  Future<dynamic> signInWithGoogle() async {
    try {
      // Get the singleton instance and initialize it
      final GoogleSignIn googleSignIn = GoogleSignIn.instance;
      await googleSignIn.initialize();

      // Trigger the Google Sign In flow
      final GoogleSignInAccount googleUser = await googleSignIn.authenticate();

      // Get authentication tokens (idToken)
      final GoogleSignInAuthentication auth = googleUser.authentication;

      // Get authorization tokens (accessToken) for this user
      // Provide required scopes for email and profile
      final GoogleSignInClientAuthorization? clientAuth = await googleUser
          .authorizationClient
          .authorizationForScopes(['email', 'profile']);

      if (clientAuth == null) {
        if (kDebugMode) {
          print("Error: Google client authorization returned null");
        }
        return null;
      }

      // Create a new credential using both tokens
      final credential = GoogleAuthProvider.credential(
        accessToken: clientAuth.accessToken,
        idToken: auth.idToken,
      );

      // Sign in to Firebase with the Google credential
      final UserCredential userCredential = await _firebaseAuth
          .signInWithCredential(credential);

      return userCredential.user;
    } catch (e) {
      if (kDebugMode) {
        print("Error signing in with Google: $e");
      }
      return e;
    }
  }

  /// Check if user exists in Firestore
  Future<bool> userExistsInFirestore(String userId) async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .get();
      return doc.exists;
    } catch (e) {
      if (kDebugMode) {
        print("Error checking if user exists: $e");
      }
      return false;
    }
  }
}
