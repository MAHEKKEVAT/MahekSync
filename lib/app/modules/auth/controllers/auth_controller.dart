// lib/app/modules/auth/controllers/auth_controller.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:maheksync/app/constant/collection_name.dart';
import 'package:maheksync/app/constant/constants.dart';
import 'package:maheksync/app/utils/app_colors.dart';
import 'package:maheksync/app/models/user_model.dart';
import 'package:maheksync/app/routes/app_pages.dart';
import 'package:maheksync/app/utils/fire_store_utils.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../constant/show_toast.dart';
import 'package:maheksync/app/constant/round_shape_button.dart';
import 'package:maheksync/app/widgets/text_field_widget.dart';

class AuthController extends GetxController {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Make controllers late and only initialize once
  late final TextEditingController emailController;
  late final TextEditingController passwordController;

  final isLoading = false.obs;
  final obscurePassword = true.obs;

  @override
  void onInit() {
    super.onInit();
    emailController = TextEditingController();
    passwordController = TextEditingController();
  }

  @override
  void onClose() {
    emailController.dispose();
    passwordController.dispose();
    super.onClose();
  }

  // Clear controllers without disposing (for reuse)
  void clearControllers() {
    emailController.clear();
    passwordController.clear();
  }

  Future<void> signInWithEmailAndPassword({
    required String email,
    required String password,
    required bool rememberMe,
  }) async {
    if (email.isEmpty || password.isEmpty) {
      ShowToastDialog.showError('Please fill all fields');
      return;
    }

    isLoading.value = true;

    try {
      // Firebase Auth manages the browser session securely. Local persistence
      // survives refreshes/restarts; session persistence ends with the browser
      // session and never stores the password in app storage.
      if (kIsWeb) {
        await _auth.setPersistence(
          rememberMe ? Persistence.LOCAL : Persistence.SESSION,
        );
      }

      // Try to sign in
      UserCredential userCredential;

      try {
        userCredential = await _auth.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
      } on FirebaseAuthException catch (e) {
        if (e.code == 'user-not-found') {
          // Auto-create account if doesn't exist
          userCredential = await _auth.createUserWithEmailAndPassword(
            email: email,
            password: password,
          );

          // Create user profile in Firestore
          final newUser = UserModel(
            id: userCredential.user!.uid,
            email: email,
            fullName: email.split('@')[0],
            loginType: MahekConstant.emailLoginType,
            userType: 'editor',
            createdAt: Timestamp.now(),
          );

          await FireStoreUtils.fireStore
              .collection(CollectionName.owners)
              .doc(newUser.id)
              .set(newUser.toJson());

          MahekConstant.ownerModel = newUser;
          ShowToastDialog.showSuccess('Account created successfully!');
        } else if (e.code == 'wrong-password') {
          ShowToastDialog.showError('Invalid email or password');
          isLoading.value = false;
          return;
        } else if (e.code == 'invalid-email') {
          ShowToastDialog.showError('Invalid email format');
          isLoading.value = false;
          return;
        } else {
          rethrow;
        }
      }

      final user = userCredential.user;

      if (user != null) {
        // Fetch user profile
        final userModel = await FireStoreUtils.getOwnerProfile(user.uid);

        if (userModel != null) {
          MahekConstant.ownerModel = userModel;
          MahekConstant.isLogin = true;

          ShowToastDialog.showSuccess(
            'Welcome back, ${userModel.fullName ?? 'User'}!',
          );

          // Navigate to dashboard
          Get.offAllNamed(Routes.DASHBOARD);
        } else {
          // Create profile if missing
          final newUser = UserModel(
            id: user.uid,
            email: user.email ?? email,
            fullName: user.displayName ?? email.split('@')[0],
            profilePic: user.photoURL,
            loginType: MahekConstant.emailLoginType,
            userType: 'editor',
            createdAt: Timestamp.now(),
          );

          await FireStoreUtils.fireStore
              .collection(CollectionName.owners)
              .doc(newUser.id)
              .set(newUser.toJson());

          MahekConstant.ownerModel = newUser;
          MahekConstant.isLogin = true;

          Get.offAllNamed(Routes.DASHBOARD);
        }
      }
    } on FirebaseAuthException catch (e) {
      String message = 'Authentication failed';

      switch (e.code) {
        case 'network-request-failed':
          message = 'Network error. Please check your connection.';
          break;
        case 'too-many-requests':
          message = 'Too many attempts. Please try again later.';
          break;
        case 'operation-not-allowed':
          message = 'Email/password sign-in is not enabled.';
          break;
        default:
          message = e.message ?? 'An error occurred';
      }

      ShowToastDialog.showError(message);
    } catch (e) {
      ShowToastDialog.showError('An unexpected error occurred');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> signOut() async {
    try {
      await _auth.signOut();
      await FireStoreUtils.clearFcmToken();
      MahekConstant.isLogin = false;
      MahekConstant.ownerModel = null;
      Get.offAllNamed(Routes.LOGIN_SCREEN);
    } catch (e) {
      ShowToastDialog.showError('Error signing out');
    }
  }

  void forgotPassword() {
    Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Reset Password'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Enter your email address and we\'ll send you a password reset link.',
              style: TextStyle(
                fontFamily: 'Figtree-Regular',
                fontSize: 14,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 16),
            TextFieldWidget(
              hintText: 'Email address',
              controller: emailController,
              onPress: () {},
              prefix: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppThemeData.primary50.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.email_outlined, size: 18),
              ),
            ),
          ],
        ),
        actions: [
          RoundShapeButton(
            title: 'Cancel',
            buttonColor: Colors.transparent,
            buttonTextColor: AppThemeData.primary50,
            onTap: () => Get.back(),
            borderRadius: 12,
            height: 44,
          ),
          RoundShapeButton(
            title: 'Send Reset Link',
            buttonColor: const Color(0xFF5D54F2),
            buttonTextColor: Colors.white,
            onTap: () async {
              if (emailController.text.isNotEmpty) {
                try {
                  await _auth.sendPasswordResetEmail(
                    email: emailController.text.trim(),
                  );
                  Get.back();
                  ShowToastDialog.showSuccess('Password reset email sent');
                } on FirebaseAuthException catch (e) {
                  if (e.code == 'user-not-found') {
                    ShowToastDialog.showError(
                      'No account found with this email',
                    );
                  } else {
                    ShowToastDialog.showError(
                      e.message ?? 'Error sending reset email',
                    );
                  }
                }
              }
            },
            borderRadius: 12,
            height: 44,
          ),
        ],
      ),
    );
  }

  // Social login methods (optional)
  Future<void> signInWithGoogle() async {
    // Implement Google Sign-In
    ShowToastDialog.showWarning('Google Sign-In coming soon');
  }

  Future<void> signInWithApple() async {
    // Implement Apple Sign-In
    ShowToastDialog.showWarning('Apple Sign-In coming soon');
  }
}
