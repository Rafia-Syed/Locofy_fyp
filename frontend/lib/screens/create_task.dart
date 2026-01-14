import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geocoding/geocoding.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:locofy/screens/add_task.dart';
import 'package:locofy/screens/notification.dart';
import 'package:locofy/screens/account_profile.dart';
import 'package:locofy/screens/map_screen.dart';
import 'package:locofy/provider/auth_provider.dart';
import 'package:locofy/provider/todo_provider.dart';
import 'package:locofy/models/todo_model.dart';
import 'package:locofy/utils/responsiveSize.dart';
import 'package:provider/provider.dart';
import '../services/firebase_auth_service.dart';

class CreateTaskScreen extends StatefulWidget {
  final ToDoModel? editingTodo;

  const CreateTaskScreen({super.key, this.editingTodo});

  @override
  State<CreateTaskScreen> createState() => _CreateTaskScreenState();
}

class _CreateTaskScreenState extends State<CreateTaskScreen> {
  final _taskNameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final FirebaseAuthService _authService = FirebaseAuthService();

  bool aiPoweredReminders = false;

  // Google Maps variables
  GoogleMapController? _mapController;
  LatLng? _selectedLocation;
  LatLng _defaultLocation = const LatLng(24.860966, 66.990501);
  String? _selectedAddress;
  Set<Marker> _markers = {};

  // Loading state
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();

    // Initialize AI Powered Reminders from user model
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.userModel != null) {
        setState(() {
          aiPoweredReminders =
              authProvider.userModel?.isAIAssistantEnabled ?? false;
        });
      }
    });

    // If editing, populate fields with existing todo data
    if (widget.editingTodo != null) {
      _taskNameController.text = widget.editingTodo!.title ?? '';
      _descriptionController.text = widget.editingTodo!.description ?? '';
      if (widget.editingTodo!.latitude != null &&
          widget.editingTodo!.longitude != null) {
        _selectedLocation = LatLng(
          widget.editingTodo!.latitude!,
          widget.editingTodo!.longitude!,
        );
        _defaultLocation = _selectedLocation!;
        _getAddressFromCoordinates(_selectedLocation!);
        // Set markers after a frame to ensure map is initialized
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            setState(() {
              _markers = {
                Marker(
                  markerId: const MarkerId('selected_location'),
                  position: _selectedLocation!,
                  infoWindow: const InfoWindow(title: 'Selected Location'),
                ),
              };
            });
            // Animate camera to selected location
            _mapController?.animateCamera(
              CameraUpdate.newLatLngZoom(_selectedLocation!, 15),
            );
          }
        });
      }
    }
  }

  @override
  void dispose() {
    _taskNameController.dispose();
    _descriptionController.dispose();
    _mapController?.dispose();
    super.dispose();
  }

  Future<void> _getAddressFromCoordinates(LatLng coordinates) async {
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(
        coordinates.latitude,
        coordinates.longitude,
      );

      if (placemarks.isNotEmpty) {
        Placemark place = placemarks[0];
        setState(() {
          _selectedAddress =
              '${place.street ?? ''} ${place.locality ?? ''} ${place.country ?? ''}'
                  .trim();
        });
      }
    } catch (e) {
      // Handle error silently
    }
  }

  void _onMapTap(LatLng location) async {
    setState(() {
      _selectedLocation = location;
      _markers = {
        Marker(
          markerId: const MarkerId('selected_location'),
          position: location,
          infoWindow: const InfoWindow(title: 'Selected Location'),
        ),
      };
    });

    // Get address for selected location
    await _getAddressFromCoordinates(location);

    // Animate camera to selected location
    _mapController?.animateCamera(CameraUpdate.newLatLngZoom(location, 15));
  }

  Future<void> _saveTodo() async {
    // Validate required fields
    if (_taskNameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please enter a task name"),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_selectedLocation == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please select a location on the map"),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final todoProvider = Provider.of<TodoProvider>(context, listen: false);

    if (authProvider.userModel == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("User not logged in"),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      bool success;

      if (widget.editingTodo != null) {
        // Update existing todo
        final updatedTodo = ToDoModel(
          id: widget.editingTodo!.id,
          usedId: authProvider.userModel!.id,
          title: _taskNameController.text.trim(),
          description: _descriptionController.text.trim().isEmpty
              ? null
              : _descriptionController.text.trim(),
          latitude: _selectedLocation!.latitude,
          longitude: _selectedLocation!.longitude,
          isCompleted: widget.editingTodo!.isCompleted,
          isNotified: widget.editingTodo!.isNotified,
          createdAt: widget.editingTodo!.createdAt,
          updatedAt: DateTime.now().millisecondsSinceEpoch,
        );

        success = await todoProvider.updateTodo(
          updatedTodo,
          authProvider.userModel!.id,
        );
      } else {
        // Create new todo
        final tempId = FirebaseFirestore.instance.collection('todos').doc().id;

        final todo = ToDoModel(
          id: tempId,
          usedId: authProvider.userModel!.id,
          title: _taskNameController.text.trim(),
          description: _descriptionController.text.trim().isEmpty
              ? null
              : _descriptionController.text.trim(),
          latitude: _selectedLocation!.latitude,
          longitude: _selectedLocation!.longitude,
          isCompleted: false,
          isNotified: false,
          createdAt: DateTime.now().millisecondsSinceEpoch,
          updatedAt: DateTime.now().millisecondsSinceEpoch,
        );

        success = await todoProvider.addTodo(todo, authProvider.userModel!);
      }

      if (mounted) {
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                widget.editingTodo != null
                    ? "Task updated successfully!"
                    : "Task saved successfully!",
              ),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 2),
            ),
          );
          // Navigate back to add task screen
          Navigator.pop(context);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Failed to save task. Please try again."),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Error: ${e.toString()}"),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final poppins = GoogleFonts.poppins();

    return Scaffold(
      backgroundColor: const Color(0xFFF2F4F7),
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: Column(
          children: [
            // Top small bar (AI Powered Reminders + toggle + avatar)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.black12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Image.asset(
                          "assets/icon.png", // ✅ asset icon
                          width: 16,
                          height: 16,
                          fit: BoxFit.contain,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          "AI Powered Reminders",
                          style: poppins.copyWith(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: const Color(0xFF4B5563),
                          ),
                        ),
                        const SizedBox(width: 8),

                        Transform.scale(
                          scale: 0.7,
                          child: Switch(
                            value: aiPoweredReminders,
                            onChanged: (v) async {
                              setState(() => aiPoweredReminders = v);
                              final authProvider = Provider.of<AuthProvider>(
                                context,
                                listen: false,
                              );
                              final updatedUserModel = authProvider.userModel
                                  ?.copyWith(
                                    isAIAssistantEnabled: v,
                                    updatedAt:
                                        DateTime.now().millisecondsSinceEpoch,
                                  );

                              if (updatedUserModel != null) {
                                await _authService.updateUser(updatedUserModel);
                                authProvider.fetchAndSetUser(
                                  authProvider.userModel!.id,
                                );
                              }
                            },
                            activeColor: Colors.white,
                            activeTrackColor: const Color(0xFF3B82F6),
                            inactiveThumbColor: Colors.white,
                            inactiveTrackColor: Colors.grey.shade300,
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                          ),
                        ),

                        Text(
                          aiPoweredReminders ? "ON" : "OFF",
                          style: poppins.copyWith(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey.shade500,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const Spacer(),

                  // Profile picture
                  GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const AccountScreen(),
                        ),
                      );
                    },
                    child: Consumer<AuthProvider>(
                      builder: (context, authProvider, child) {
                        final profilePicture =
                            authProvider.userModel?.profilePicture;
                        return CircleAvatar(
                          radius: 16,
                          backgroundColor: Colors.grey.shade300,
                          backgroundImage:
                              (profilePicture != null &&
                                  profilePicture.isNotEmpty)
                              ? NetworkImage(profilePicture)
                              : null,
                          child:
                              (profilePicture == null || profilePicture.isEmpty)
                              ? Icon(Icons.person, size: 18)
                              : null,
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),

            // Main blue card
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF3F7FC6), // blue like design
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x33000000),
                        blurRadius: 8,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Center(
                            child: Text(
                              widget.editingTodo != null
                                  ? "Edit Task"
                                  : "Create Task",
                              style: poppins.copyWith(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),

                          _label("Task Name", poppins),
                          _input(
                            controller: _taskNameController,
                            hint: "Enter you task name here",
                            poppins: poppins,
                            maxLines: 1,
                          ),

                          const SizedBox(height: 10),

                          _label("Description", poppins),
                          _input(
                            controller: _descriptionController,
                            hint: "Enter you task description here",
                            poppins: poppins,
                            maxLines: 3,
                          ),

                          const SizedBox(height: 12),

                          Row(
                            children: [
                              _label("Choose Location", poppins),
                              const Spacer(),
                              GestureDetector(
                                onTap: () async {
                                  await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const MapScreen(),
                                    ),
                                  );
                                },
                                child: Text(
                                  "Select location here",
                                  style: poppins.copyWith(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),

                          // Google Maps
                          Container(
                            height: context.screenHeight * 0.4,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.black12),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: GoogleMap(
                                initialCameraPosition: CameraPosition(
                                  target: _selectedLocation ?? _defaultLocation,
                                  zoom: 15,
                                ),
                                onMapCreated: (GoogleMapController controller) {
                                  _mapController = controller;
                                  if (_selectedLocation != null) {
                                    setState(() {
                                      _markers = {
                                        Marker(
                                          markerId: const MarkerId(
                                            'selected_location',
                                          ),
                                          position: _selectedLocation!,
                                          infoWindow: const InfoWindow(
                                            title: 'Selected Location',
                                          ),
                                        ),
                                      };
                                    });
                                  }
                                },
                                onTap: _onMapTap,
                                markers: _markers,
                                myLocationEnabled: false,
                                myLocationButtonEnabled: false,
                                zoomControlsEnabled: true,
                                mapToolbarEnabled: false,
                              ),
                            ),
                          ),

                          // Show selected address if available
                          if (_selectedAddress != null &&
                              _selectedAddress!.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.place,
                                    size: 16,
                                    color: Colors.white,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _selectedAddress!,
                                      style: poppins.copyWith(
                                        fontSize: 11,
                                        color: Colors.white,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],

                          const SizedBox(height: 20),

                          // Bottom buttons inside card
                          Row(
                            children: [
                              Expanded(
                                child: _pillButton(
                                  text: "Cancel",
                                  textColor: Colors.red,
                                  background: Colors.white,
                                  onTap: () => Navigator.pop(context),
                                  poppins: poppins,
                                  alignLeft: true,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _pillButton(
                                  text: "Set a Reminder",
                                  textColor: const Color(0xFF2E8B82),
                                  background: Colors.white,
                                  onTap: _saveTodo,
                                  poppins: poppins,
                                  alignLeft: false,
                                  isLoading: _isSaving,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Bottom navigation
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _navItem(
                    icon: Icons.check_circle_outline,
                    label: "Completed",
                    poppins: poppins,
                    active: false,
                    onTap: () {
                      // Navigate back to add task screen (completed tasks view)
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const AddTaskHomeScreen(),
                        ),
                      );
                    },
                  ),
                  _navItem(
                    icon: Icons.add_circle,
                    label: "Add Task",
                    poppins: poppins,
                    active: true,
                    onTap: null, // Already on this screen
                  ),
                  _navItem(
                    icon: Icons.notifications_none,
                    label: "Notifications",
                    poppins: poppins,
                    active: false,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const NotificationSettingsScreen(),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _label(String text, TextStyle poppins) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: poppins.copyWith(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _input({
    required TextEditingController controller,
    required String hint,
    required TextStyle poppins,
    required int maxLines,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      style: poppins.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: const Color(0xFF111827),
      ),
      decoration: InputDecoration(
        filled: true,
        fillColor: Colors.white,
        hintText: hint,
        hintStyle: poppins.copyWith(
          fontSize: 11.5,
          color: Colors.grey.shade500,
          fontWeight: FontWeight.w400,
        ),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Colors.black12),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Colors.black12),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Colors.black26),
        ),
      ),
    );
  }

  Widget _pillButton({
    required String text,
    required Color textColor,
    required Color background,
    required VoidCallback onTap,
    required TextStyle poppins,
    required bool alignLeft,
    bool isLoading = false,
  }) {
    return Align(
      alignment: alignLeft ? Alignment.centerLeft : Alignment.centerRight,
      child: SizedBox(
        height: 34,
        child: ElevatedButton(
          onPressed: isLoading ? null : onTap,
          style: ElevatedButton.styleFrom(
            backgroundColor: background,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
            ),
            disabledBackgroundColor: background.withOpacity(0.7),
          ),
          child: isLoading
              ? SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(textColor),
                  ),
                )
              : Text(
                  text,
                  style: poppins.copyWith(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: textColor,
                  ),
                ),
        ),
      ),
    );
  }

  Widget _navItem({
    required IconData icon,
    required String label,
    required TextStyle poppins,
    required bool active,
    VoidCallback? onTap,
  }) {
    final color = active ? const Color(0xFF6B7280) : const Color(0xFFB6BDC6);

    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: active ? 34 : 24, color: color),
            const SizedBox(height: 4),
            Text(
              label,
              style: poppins.copyWith(
                fontSize: 10,
                fontWeight: FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
