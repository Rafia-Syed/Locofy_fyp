import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:form_field_validator/form_field_validator.dart';
import 'package:username_validator/username_validator.dart';
import 'package:locofy/screens/auth/login.dart';
import 'package:locofy/widgets/text_form_field.dart';
import 'package:locofy/services/firebase_auth_service.dart';
import 'package:locofy/models/user_model.dart';
import 'package:locofy/utils/utils.dart';
import 'package:firebase_auth/firebase_auth.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({Key? key}) : super(key: key);

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  TextEditingController usernameCtrl = TextEditingController();
  TextEditingController emailCtrl = TextEditingController();
  TextEditingController passCtrl = TextEditingController();
  TextEditingController confirmPassCtrl = TextEditingController();
  GlobalKey<FormState> formKey = GlobalKey<FormState>();
  // AuthHandler authHandler = AuthHandler();
  bool _obscureText = true;
  bool _confirmObscureText = true;
  bool isLoading = false;

  String? registrationError;
  final FirebaseAuthService _authService = FirebaseAuthService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Container(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const SizedBox(height: 40),

                  // Logo/Title Section
                  Center(
                    child: Column(
                      children: [
                        Text(
                          'Create Account',
                          style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                            color: Colors.black,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Username Field
                  EnhancedTextFormField(
                    hintText: "Username",
                    controller: usernameCtrl,
                    validator: (value) {
                      if (!UValidator.validateThis(
                        pattern: RegPattern.strict,
                        username: value!,
                      )) {
                        return 'Invalid username';
                      }
                      return null;
                    },
                    prefixIcon: const Icon(
                      Icons.person_outline,
                      color: Colors.grey,
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Email Field
                  EnhancedTextFormField(
                    hintText: "Enter your email",
                    controller: emailCtrl,
                    validator: MultiValidator([
                      RequiredValidator(errorText: 'Required*'),
                      EmailValidator(errorText: "Enter a valid email*"),
                    ]),
                    prefixIcon: const Icon(
                      Icons.email_outlined,
                      color: Colors.grey,
                    ),
                    keyboardType: TextInputType.emailAddress,
                  ),

                  const SizedBox(height: 16),

                  // Password Field
                  EnhancedTextFormField(
                    hintText: "Enter your password",
                    controller: passCtrl,
                    obscureText: _obscureText,
                    validator: MultiValidator([
                      RequiredValidator(errorText: 'Required*'),
                      MinLengthValidator(
                        6,
                        errorText: 'Password must be at least 6 characters',
                      ),
                    ]),
                    prefixIcon: const Icon(
                      Icons.lock_outline,
                      color: Colors.grey,
                    ),
                    suffixIcon: GestureDetector(
                      onTap: () {
                        setState(() {
                          _obscureText = !_obscureText;
                        });
                      },
                      child: Icon(
                        _obscureText ? Icons.visibility : Icons.visibility_off,
                        color: Colors.grey,
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Confirm Password Field
                  EnhancedTextFormField(
                    hintText: "Re-type your password",
                    controller: confirmPassCtrl,
                    obscureText: _confirmObscureText,
                    validator: (value) {
                      if (value != passCtrl.text) {
                        return 'Passwords do not match';
                      }
                      return null;
                    },
                    prefixIcon: const Icon(
                      Icons.lock_outline,
                      color: Colors.grey,
                    ),
                    suffixIcon: GestureDetector(
                      onTap: () {
                        setState(() {
                          _confirmObscureText = !_confirmObscureText;
                        });
                      },
                      child: Icon(
                        _confirmObscureText
                            ? Icons.visibility
                            : Icons.visibility_off,
                        color: Colors.grey,
                      ),
                    ),
                  ),

                  const SizedBox(height: 32),

                  // Create Account Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: isLoading
                          ? null
                          : () {
                              if (formKey.currentState!.validate()) {
                                registerUser();
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(context).primaryColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(28),
                        ),
                        elevation: 0,
                      ),
                      child: isLoading
                          ? const SizedBox(
                              height: 24,
                              width: 24,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Text(
                              'Create account',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Or Divider
                  Row(
                    children: [
                      Expanded(child: Divider(color: Colors.grey[300])),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Text(
                          'or',
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                      ),
                      Expanded(child: Divider(color: Colors.grey[300])),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Google Button
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () {
                        // Handle Google sign in
                      },
                      style: OutlinedButton.styleFrom(
                        backgroundColor: Colors.grey[200],
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(28),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Image.asset(
                            'assets/google.png',
                            height: 20,
                            width: 20,
                          ),
                          const SizedBox(width: 12),
                          const Text(
                            'Continue with Google',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.black87,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Login Link
                  Center(
                    child: GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const LoginScreen(),
                          ),
                        );
                      },
                      child: RichText(
                        text: const TextSpan(
                          text: 'Already have an account? ',
                          style: TextStyle(fontSize: 14, color: Colors.black),
                          children: [
                            TextSpan(
                              text: 'Login',
                              style: TextStyle(
                                fontSize: 14,
                                color: Color(0xff197767),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> registerUser() async {
    setState(() {
      isLoading = true;
      registrationError = null;
    });

    try {
      // Create user with Firebase Auth
      final result = await _authService.createUserWithEmailAndPassword(
        emailCtrl.text.trim(),
        passCtrl.text,
      );

      if (result is User) {
        // Create UserModel
        final userModel = UserModel(
          id: result.uid,
          userName: usernameCtrl.text.trim(),
          email: emailCtrl.text.trim(),
          dateOfBirth: null,
          latitude: null,
          longitude: null,
          createdAt: DateTime.now().millisecondsSinceEpoch,
          updatedAt: DateTime.now().millisecondsSinceEpoch,
          isAdmin: false,
          isAIAssistantEnabled: false,
        );

        // Add user to Firestore
        await _authService.addUser(userModel);

        // Show success message
        Utils.showSnackBarMessage(
          context,
          "Signup successfully",
          type: MessageType.success,
        );

        // Navigate to login screen
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const LoginScreen()),
          );
        }
      } else if (result is FirebaseAuthException) {
        // Handle Firebase Auth errors
        String errorMessage = "Signup failed. Please try again.";
        if (result.code == 'weak-password') {
          errorMessage = "The password provided is too weak.";
        } else if (result.code == 'email-already-in-use') {
          errorMessage = "An account already exists for that email.";
        } else if (result.code == 'invalid-email') {
          errorMessage = "The email address is invalid.";
        }

        Utils.showSnackBarMessage(
          context,
          errorMessage,
          type: MessageType.error,
        );
      } else {
        // Handle other errors
        Utils.showSnackBarMessage(
          context,
          "Signup failed. Please try again.",
          type: MessageType.error,
        );
      }
    } catch (e) {
      if (kDebugMode) print(e.toString());
      Utils.showSnackBarMessage(
        context,
        "An unexpected error occurred: ${e.toString()}",
        type: MessageType.error,
      );
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    usernameCtrl.dispose();
    emailCtrl.dispose();
    passCtrl.dispose();
    confirmPassCtrl.dispose();
    super.dispose();
  }
}
