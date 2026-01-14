import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:locofy/provider/auth_provider.dart';
import 'package:locofy/services/firebase_auth_service.dart';
import 'package:locofy/services/cloudinary_service.dart';
import 'package:locofy/utils/image_picker.dart' as image_picker_util;
import 'package:locofy/utils/utils.dart';
import 'package:locofy/screens/auth/login.dart';
import 'package:locofy/screens/notification.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final usernameController = TextEditingController();
  final emailController = TextEditingController();
  final addressController = TextEditingController();
  final phoneController = TextEditingController();
  final dobController = TextEditingController();

  final FirebaseAuthService _authService = FirebaseAuthService();
  final CloudinaryService _cloudinaryService = CloudinaryService();
  final image_picker_util.PickImage _pickImage = image_picker_util.PickImage();

  File? _selectedImageFile;
  String? _profileImageUrl;
  bool _isLoading = false;
  bool _isSaving = false;
  bool _isUploadingImage = false;

  @override
  void initState() {
    super.initState();
    _loadUserData();
    _pickImage.listener((file) {
      if (file != null && file is File) {
        setState(() {
          _selectedImageFile = file;
        });
      }
    });
  }

  void _loadUserData() {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final userModel = authProvider.userModel;

    if (userModel != null) {
      usernameController.text = userModel.userName;
      emailController.text = userModel.email;
      addressController.text = userModel.address ?? '';
      phoneController.text = userModel.phoneNumber ?? '';
      dobController.text = userModel.dateOfBirth ?? '';
      _profileImageUrl = userModel.profilePicture;
    }
  }

  Future<void> _selectDob() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(2000),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );

    if (picked != null) {
      dobController.text = "${picked.day}/${picked.month}/${picked.year}";
    }
  }

  Future<void> _showImageSourceDialog() async {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Select Image Source'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text('Gallery'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage.pick(source: ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt),
                title: const Text('Camera'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage.pick(source: ImageSource.camera);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _saveChanges() async {
    if (_isSaving) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userModel = authProvider.userModel;

      if (userModel == null) {
        Utils.showSnackBarMessage(
          context,
          "User data not found",
          type: MessageType.error,
        );
        return;
      }

      String? profilePictureUrl = _profileImageUrl;

      // Upload image only if a new one is selected
      if (_selectedImageFile != null) {
        setState(() {
          _isUploadingImage = true;
        });

        profilePictureUrl = await _cloudinaryService.uploadProfile(
          _selectedImageFile!,
        );

        setState(() {
          _isUploadingImage = false;
        });

        if (profilePictureUrl.isEmpty) {
          Utils.showSnackBarMessage(
            context,
            "Failed to upload profile picture",
            type: MessageType.error,
          );
          setState(() {
            _isSaving = false;
          });
          return;
        }
      }

      // Update user model
      final updatedUserModel = userModel.copyWith(
        userName: usernameController.text.trim(),
        address: addressController.text.trim().isEmpty
            ? null
            : addressController.text.trim(),
        phoneNumber: phoneController.text.trim().isEmpty
            ? null
            : phoneController.text.trim(),
        dateOfBirth: dobController.text.trim().isEmpty
            ? null
            : dobController.text.trim(),
        profilePicture: profilePictureUrl,
        updatedAt: DateTime.now().millisecondsSinceEpoch,
      );

      // Update in Firestore
      await _authService.updateUser(updatedUserModel);

      // Update in provider
      authProvider.setUser(updatedUserModel);

      // Clear selected image
      _selectedImageFile = null;
      _profileImageUrl = profilePictureUrl;

      Utils.showSnackBarMessage(
        context,
        "Profile updated successfully",
        type: MessageType.success,
      );
    } catch (e) {
      Utils.showSnackBarMessage(
        context,
        "Error updating profile: ${e.toString()}",
        type: MessageType.error,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Future<void> _logout() async {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Logout'),
          content: const Text('Are you sure you want to logout?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.pop(context);
                await _performLogout();
              },
              child: const Text('Logout', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );
  }

  Future<void> _performLogout() async {
    try {
      setState(() {
        _isLoading = true;
      });

      // Sign out from Firebase
      await _authService.signOut();

      // Clear user data from provider
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      authProvider.clearUser();

      // Navigate to login screen
      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
        );
      }
    } catch (e) {
      Utils.showSnackBarMessage(
        context,
        "Error logging out: ${e.toString()}",
        type: MessageType.error,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final poppins = GoogleFonts.poppins();

    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: Colors.black,
        centerTitle: true,
        title: Text(
          "Account",
          style: poppins.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              /// Tabs (reduced spacing below)
              Row(
                children: [
                  Text(
                    "Profile",
                    style: poppins.copyWith(
                      fontWeight: FontWeight.w600,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                  const SizedBox(width: 24),
                  GestureDetector(
                    onTap: () {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const NotificationSettingsScreen(),
                        ),
                      );
                    },
                    child: Text(
                      "Notification Settings",
                      style: poppins.copyWith(color: Colors.grey),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 14), // was 24
              /// Profile Row
              Row(
                children: [
                  Stack(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: Colors.grey.shade200,
                        backgroundImage: _selectedImageFile != null
                            ? FileImage(_selectedImageFile!)
                            : (_profileImageUrl != null &&
                                  _profileImageUrl!.isNotEmpty)
                            ? NetworkImage(_profileImageUrl!)
                            : null,
                        child:
                            (_selectedImageFile == null &&
                                (_profileImageUrl == null ||
                                    _profileImageUrl!.isEmpty))
                            ? const Icon(Icons.person, size: 28)
                            : null,
                      ),
                      if (_isUploadingImage)
                        Positioned.fill(
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.5),
                              shape: BoxShape.circle,
                            ),
                            child: const Center(
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  OutlinedButton(
                    onPressed: (_isSaving || _isUploadingImage)
                        ? null
                        : _showImageSourceDialog,
                    style: OutlinedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                    ),
                    child: Text("Edit Photo", style: poppins),
                  ),
                  const SizedBox(width: 12),
                  OutlinedButton(
                    onPressed: _isLoading ? null : _logout,
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.red),
                      foregroundColor: Colors.red,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.red,
                              ),
                            ),
                          )
                        : Text("Log out", style: poppins),
                  ),
                ],
              ),

              const SizedBox(height: 16), // was 28

              _label("Username", poppins),
              _input(
                usernameController,
                "Enter username",
                Icons.person_outline,
                poppins,
              ),

              _label("Email", poppins),
              _input(
                emailController,
                "Enter email",
                Icons.email_outlined,
                poppins,
                readOnly: true,
                type: TextInputType.emailAddress,
              ),

              _label("Address", poppins),
              _input(
                addressController,
                "Enter address",
                Icons.location_on_outlined,
                poppins,
              ),

              _label("Phone Number", poppins),
              _input(
                phoneController,
                "Enter phone number",
                Icons.phone_outlined,
                poppins,
                type: TextInputType.phone,
              ),

              _label("Date of Birth", poppins),
              TextField(
                controller: dobController,
                readOnly: true,
                onTap: _selectDob,
                style: poppins,
                decoration: InputDecoration(
                  isDense: true, // ✅ reduces height
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  hintText: "Select date of birth",
                  hintStyle: poppins.copyWith(color: Colors.grey),
                  prefixIcon: const Icon(
                    Icons.calendar_today_outlined,
                    size: 20,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),

              const SizedBox(height: 40),

              /// Bottom Buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  OutlinedButton(
                    onPressed: _isSaving
                        ? null
                        : () {
                            // Reset to original values
                            _loadUserData();
                            _selectedImageFile = null;
                          },
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.red),
                      foregroundColor: Colors.red,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 22,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                    child: Text("Cancel", style: poppins),
                  ),
                  const SizedBox(width: 16),
                  ElevatedButton(
                    onPressed: _isSaving ? null : _saveChanges,
                    style: ElevatedButton.styleFrom(
                      side: const BorderSide(color: Colors.teal),
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.teal,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 22,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                      visualDensity: VisualDensity.compact,
                      elevation: 0,
                    ),
                    child: _isSaving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.teal,
                              ),
                            ),
                          )
                        : Text("Save Changes", style: poppins),
                  ),
                ],
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  // ✅ reduce label spacing (this alone saves a lot of height)
  Widget _label(String text, TextStyle style) {
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 4), // was 16/6
      child: Text(text, style: style.copyWith(fontWeight: FontWeight.w500)),
    );
  }

  // ✅ compact TextField height via isDense + contentPadding + smaller icon
  Widget _input(
    TextEditingController controller,
    String hint,
    IconData icon,
    TextStyle style, {
    TextInputType type = TextInputType.text,
    bool readOnly = false,
  }) {
    return TextField(
      controller: controller,
      keyboardType: type,
      readOnly: readOnly,
      style: style,
      decoration: InputDecoration(
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
        hintText: hint,
        hintStyle: style.copyWith(color: Colors.grey),
        prefixIcon: Icon(icon, size: 20),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        filled: readOnly,
        fillColor: readOnly ? Colors.grey.shade100 : null,
      ),
    );
  }

  @override
  void dispose() {
    usernameController.dispose();
    emailController.dispose();
    addressController.dispose();
    phoneController.dispose();
    dobController.dispose();
    _pickImage.dispose();
    super.dispose();
  }
}
