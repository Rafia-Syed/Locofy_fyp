import 'package:flutter/material.dart';
import 'package:form_field_validator/form_field_validator.dart';
import 'package:locofy/screens/auth/forgot_pass.dart';
import 'package:locofy/screens/auth/signup.dart';
import 'package:locofy/screens/add_task.dart';
import 'package:locofy/widgets/text_form_field.dart';
import 'package:locofy/services/firebase_auth_service.dart';
import 'package:locofy/utils/utils.dart';
import 'package:locofy/provider/auth_provider.dart' as app_provider;
import 'package:locofy/models/user_model.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  GlobalKey<FormState> formKey = GlobalKey<FormState>();
  TextEditingController emailCtrl = TextEditingController();
  TextEditingController passCtrl = TextEditingController();
  bool _obscureText = true;
  bool isLoading = false;
  bool rememberMe = false;
  final FirebaseAuthService _authService = FirebaseAuthService();

  Future<void> signInWithGoogle() async {
    setState(() {
      isLoading = true;
    });

    try {
      final result = await _authService.signInWithGoogle();

      if (result == null) {
        // User canceled sign-in
        if (mounted) {
          setState(() {
            isLoading = false;
          });
        }
        return;
      }

      if (result is User) {
        // Check if user exists in Firestore
        final userExists =
            await _authService.userExistsInFirestore(result.uid);

        final authProvider = Provider.of<app_provider.AuthProvider>(
          context,
          listen: false,
        );

        if (!userExists) {
          // New user - create UserModel and add to Firestore
          final userModel = UserModel(
            id: result.uid,
            userName: result.displayName ?? result.email?.split('@')[0] ?? 'User',
            email: result.email ?? '',
            profilePicture: result.photoURL,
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
          
          // Set user in provider
          authProvider.setUser(userModel);

          // Show success message
          Utils.showSnackBarMessage(
            context,
            "Welcome! Account created successfully",
            type: MessageType.success,
          );
        } else {
          // Existing user - fetch user data from Firestore
          await authProvider.fetchAndSetUser(result.uid);

          // Show welcome back message
          Utils.showSnackBarMessage(
            context,
            "Welcome back",
            type: MessageType.success,
          );
        }

        // Navigate to add_task screen
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const AddTaskHomeScreen()),
          );
        }
      } else {
        // Handle errors
        Utils.showSnackBarMessage(
          context,
          "Google sign-in failed. Please try again.",
          type: MessageType.error,
        );
      }
    } catch (e) {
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

  Future<void> loginUser() async {
    setState(() {
      isLoading = true;
    });

    try {
      final result = await _authService.signInWithEmailAndPassword(
        emailCtrl.text.trim(),
        passCtrl.text,
      );

      if (result is User) {
        // Fetch and set user data in provider
        final authProvider = Provider.of<app_provider.AuthProvider>(
          context,
          listen: false,
        );
        await authProvider.fetchAndSetUser(result.uid);

        // Show welcome back message
        Utils.showSnackBarMessage(
          context,
          "Welcome back",
          type: MessageType.success,
        );

        // Navigate to add_task screen
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const AddTaskHomeScreen()),
          );
        }
      } else if (result is FirebaseAuthException) {
        // Handle Firebase Auth errors
        String errorMessage = "Login failed. Please try again.";
        if (result.code == 'user-not-found') {
          errorMessage = "No user found for that email.";
        } else if (result.code == 'wrong-password') {
          errorMessage = "Wrong password provided.";
        } else if (result.code == 'invalid-email') {
          errorMessage = "The email address is invalid.";
        } else if (result.code == 'user-disabled') {
          errorMessage = "This user account has been disabled.";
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
          "Login failed. Please try again.",
          type: MessageType.error,
        );
      }
    } catch (e) {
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
                crossAxisAlignment: CrossAxisAlignment.center,
                children: <Widget>[
                  const SizedBox(height: 60),

                  // Header
                  const Text(
                    'Welcome',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(height: 40),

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

                  // Remember Me & Forgot Password
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Checkbox(
                            value: rememberMe,
                            activeColor: Color(0xFF7FA9D9),
                            checkColor: Colors.white,
                            side: BorderSide(
                              color: Color(0xFF7FA9D9),
                              width: 2,
                            ),
                            onChanged: (value) {
                              setState(() {
                                rememberMe = value!;
                              });
                            },
                          ),
                          const Text(
                            'Remember me',
                            style: TextStyle(fontSize: 14, color: Colors.grey),
                          ),
                        ],
                      ),
                      GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ForgotPasswordScreen(),
                            ),
                          );
                        },
                        child: const Text(
                          'Forgot password?',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.blue,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 32),

                  // Login Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: isLoading
                          ? null
                          : () {
                              if (formKey.currentState!.validate()) {
                                loginUser();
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
                          : Text(
                              'Login',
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
                      onPressed: isLoading
                          ? null
                          : () {
                              signInWithGoogle();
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

                  const SizedBox(height: 32),

                  // Sign Up Link
                  Center(
                    child: GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const SignupScreen(),
                          ),
                        );
                      },
                      child: RichText(
                        text: const TextSpan(
                          text: "Don't have an account? ",
                          style: TextStyle(fontSize: 14, color: Colors.grey),
                          children: [
                            TextSpan(
                              text: 'Sign up',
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

  @override
  void dispose() {
    emailCtrl.dispose();
    passCtrl.dispose();
    super.dispose();
  }
}
