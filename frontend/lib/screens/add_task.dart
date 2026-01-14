import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:easy_debounce/easy_debounce.dart';
import 'package:locofy/screens/account_profile.dart';
import 'package:locofy/screens/create_task.dart';
import 'package:locofy/screens/notification.dart';
import 'package:locofy/provider/auth_provider.dart' as auth_provider;
import 'package:locofy/provider/todo_provider.dart';
import 'package:locofy/provider/task_history_provider.dart';
import 'package:locofy/models/todo_model.dart';
import 'package:provider/provider.dart';
import '../services/firebase_auth_service.dart';
import '../services/notification_service.dart';
import '../services/location_monitor_service.dart';

class AddTaskHomeScreen extends StatefulWidget {
  const AddTaskHomeScreen({super.key});

  @override
  State<AddTaskHomeScreen> createState() => _AddTaskHomeScreenState();
}

class _AddTaskHomeScreenState extends State<AddTaskHomeScreen> {
  final TextEditingController searchController = TextEditingController();
  final NotificationService notificationService = NotificationService();
  final FirebaseAuthService _authService = FirebaseAuthService();
  final LocationMonitorService _locationMonitor = LocationMonitorService();
  bool aiPoweredReminders = false;

  // Filter state
  DateTime? createdOnDate;

  int selectedBottomIndex = 1; // 0 completed, 1 add task, 2 notifications

  // Cache for addresses to avoid repeated geocoding calls
  final Map<String, String> _addressCache = {};

  // Search state
  List<ToDoModel> searchResult = [];
  bool isSearchEmpty = false;

  @override
  void initState() {
    super.initState();
    // Request both permissions together
    _requestAllPermissions();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadTodos();
      _initializeAIReminders();
    });
    searchController.addListener(() {
      searchItems();
    });
  }

  @override
  void dispose() {
    // Stop location monitoring when screen is disposed
    _locationMonitor.stopMonitoring();
    EasyDebounce.cancel('searchItems');
    searchController.dispose();
    super.dispose();
  }

  Future<void> _loadTodos() async {
    final authProvider = Provider.of<auth_provider.AuthProvider>(
      context,
      listen: false,
    );
    setState(() {
      aiPoweredReminders =
          authProvider.userModel?.isAIAssistantEnabled ?? false;
    });
    final todoProvider = Provider.of<TodoProvider>(context, listen: false);
    final taskHistoryProvider = Provider.of<TaskHistoryProvider>(
      context,
      listen: false,
    );

    if (authProvider.userModel != null) {
      await todoProvider.fetchTodos(authProvider.userModel!.id);

      // Fetch task history if AI is enabled
      if (authProvider.userModel!.isAIAssistantEnabled == true) {
        await taskHistoryProvider.fetchTaskHistory(authProvider.userModel!.id);
      }
    }
  }

  /// Initialize AI reminders - check for deleted todos after 5 seconds
  Future<void> _initializeAIReminders() async {
    final authProvider = Provider.of<auth_provider.AuthProvider>(
      context,
      listen: false,
    );

    // Only proceed if AI is enabled
    if (authProvider.userModel?.isAIAssistantEnabled != true) {
      return;
    }

    // Wait 5 seconds before checking
    await Future.delayed(const Duration(seconds: 10));

    if (!mounted) return;

    await _checkAndSendAIReminders();
  }

  /// Check task history against current todos and send AI reminders for deleted todos
  Future<void> _checkAndSendAIReminders() async {
    final authProvider = Provider.of<auth_provider.AuthProvider>(
      context,
      listen: false,
    );
    final todoProvider = Provider.of<TodoProvider>(context, listen: false);
    final taskHistoryProvider = Provider.of<TaskHistoryProvider>(
      context,
      listen: false,
    );

    if (authProvider.userModel == null ||
        authProvider.userModel!.isAIAssistantEnabled != true) {
      if (kDebugMode) {
        print("AI Reminders: Skipping - AI not enabled or user not found");
      }
      return;
    }

    // Ensure task history is loaded
    if (taskHistoryProvider.taskHistory.isEmpty) {
      await taskHistoryProvider.fetchTaskHistory(authProvider.userModel!.id);
    }

    // Get current todo IDs
    final currentTodoIds = todoProvider.todos.map((todo) => todo.id).toList();

    if (kDebugMode) {
      print("AI Reminders: Current todos count: ${currentTodoIds.length}");
      print(
        "AI Reminders: Task history count: ${taskHistoryProvider.taskHistory.length}",
      );
    }

    // Get deleted todos from task history
    final deletedTodos = taskHistoryProvider.getDeletedTodos(currentTodoIds);

    if (kDebugMode) {
      print("AI Reminders: Deleted todos found: ${deletedTodos.length}");
    }

    if (deletedTodos.isEmpty) {
      return;
    }

    // Send AI reminder notification for each deleted todo
    final deviceToken = authProvider.userModel!.deviceToken;
    if (deviceToken == null || deviceToken.isEmpty) {
      if (kDebugMode) {
        print("AI Reminders: Device token not available");
      }
      return;
    }

    for (var deletedTodo in deletedTodos) {
      // Skip if already notified
      if (deletedTodo.todoId == null) continue;

      if (kDebugMode) {
        print(
          "AI Reminders: Sending notification for deleted todo: ${deletedTodo.title}",
        );
      }

      // Get location description if available
      String? locationDescription;
      if (deletedTodo.latitude != null && deletedTodo.longitude != null) {
        try {
          List<Placemark> placemarks = await placemarkFromCoordinates(
            deletedTodo.latitude!,
            deletedTodo.longitude!,
          );
          if (placemarks.isNotEmpty) {
            Placemark place = placemarks[0];
            locationDescription =
                [place.street, place.locality, place.administrativeArea]
                    .where((element) => element != null && element.isNotEmpty)
                    .join(', ');
          }
        } catch (e) {
          if (kDebugMode) {
            print("AI Reminders: Error getting location: $e");
          }
        }
      }

      await notificationService.sendAIReminderNotification(
        deviceToken: deviceToken,
        title: deletedTodo.title ?? "Task",
        locationDescription: locationDescription,
      );

      // Mark as notified in Firebase to prevent duplicate notifications
      await taskHistoryProvider.markDeletedTodoAsNotified(deletedTodo.id);
    }
  }

  void searchItems() {
    final todoProvider = Provider.of<TodoProvider>(context, listen: false);

    EasyDebounce.debounce('searchItems', const Duration(milliseconds: 100), () {
      if (!mounted) return;

      final query = searchController.text.toLowerCase().trim();

      if (query.isEmpty) {
        setState(() {
          searchResult = [];
          isSearchEmpty = false;
        });
        return;
      }

      // Get todos based on selected bottom index
      List<ToDoModel> todos = selectedBottomIndex == 0
          ? todoProvider.completedTodos
          : todoProvider.pendingTodos;

      // Apply filters first
      todos = _applyFilters(todos);

      // Apply word-by-word search
      final List<ToDoModel> suggestions = todos.where((todo) {
        final String? title = todo.title?.toLowerCase();
        final String? description = todo.description?.toLowerCase();

        // Split query into words
        final queryWords = query
            .split(' ')
            .where((word) => word.isNotEmpty)
            .toList();

        // Check if all words match in title or description
        bool matches = queryWords.every((word) {
          final titleMatch = title?.contains(word) ?? false;
          final descMatch = description?.contains(word) ?? false;
          return titleMatch || descMatch;
        });

        return matches;
      }).toList();

      setState(() {
        searchResult = suggestions;
        isSearchEmpty = searchResult.isEmpty && query.isNotEmpty;
      });
    });
  }

  List<ToDoModel> _applyFilters(List<ToDoModel> todos) {
    List<ToDoModel> filtered = List.from(todos);

    // Filter by "Created on" date
    if (createdOnDate != null) {
      filtered = filtered.where((todo) {
        if (todo.createdAt == null) return false;
        final todoDate = DateTime.fromMillisecondsSinceEpoch(todo.createdAt!);
        return todoDate.year == createdOnDate!.year &&
            todoDate.month == createdOnDate!.month &&
            todoDate.day == createdOnDate!.day;
      }).toList();
    }

    return filtered;
  }

  /// Request all permissions (notification and location) together
  Future<void> _requestAllPermissions() async {
    // Step 1: Request notification permission first
    await notificationService.requestNotificationPermission();

    // Wait a bit longer to ensure notification permission dialog is fully shown/dismissed
    // This helps Android show both permission dialogs in quick succession
    await Future.delayed(const Duration(milliseconds: 1000));

    // Step 2: Request location permission
    await _requestLocationPermission();

    // Step 3: Initialize notifications after permissions are requested
    notificationInitialization();
  }

  /// Request location permission when screen initializes
  Future<void> _requestLocationPermission() async {
    // Check if location services are enabled
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      _showLocationServiceDialog();
      return;
    }

    // Check current permission status
    LocationPermission permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      // Request permission
      permission = await Geolocator.requestPermission();

      if (permission == LocationPermission.denied) {
        _showPermissionDeniedDialog();
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      _showPermissionDeniedForeverDialog();
      return;
    }

    // Permission granted
    if (permission == LocationPermission.whileInUse ||
        permission == LocationPermission.always) {
      // Get current location and save to Firebase
      await _updateUserLocation();

      // Start location monitoring for background notifications
      await _startLocationMonitoring();
    }
  }

  /// Get current location and update user's location in Firebase
  Future<void> _updateUserLocation() async {
    try {
      // Get current position
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      final latitude = position.latitude;
      final longitude = position.longitude;

      print("LATITUDE: $latitude");
      print("LONGITUDE: $longitude");

      // Get auth provider
      final authProvider = Provider.of<auth_provider.AuthProvider>(
        context,
        listen: false,
      );

      // Update user model with new location
      final updatedUserModel = authProvider.userModel!.copyWith(
        latitude: latitude,
        longitude: longitude,
        updatedAt: DateTime.now().millisecondsSinceEpoch,
      );

      // Save to Firebase
      await _authService.updateUser(updatedUserModel);

      // Update local state
      authProvider.fetchAndSetUser(authProvider.userModel!.id);

      // Update location monitor with new user location
      _locationMonitor.updateUser(updatedUserModel);
      // Restart monitoring to use new location if not already monitoring
      if (!_locationMonitor.isMonitoring) {
        await _startLocationMonitoring();
      }

      // if (mounted) {
      //   ScaffoldMessenger.of(context).showSnackBar(
      //     const SnackBar(
      //       content: Text('Location updated successfully'),
      //       duration: Duration(seconds: 2),
      //       backgroundColor: Colors.green,
      //     ),
      //   );
      // }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error updating location: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void notificationInitialization() async {
    // Notification permission already requested in _requestAllPermissions
    // No need to request again here
    notificationService.getNotification(context);
    notificationService.setupInteractMessage(context);

    // save fcm in device token in firestore
    final authProvider = Provider.of<auth_provider.AuthProvider>(
      context,
      listen: false,
    );
    if (authProvider.userModel != null) {
      final deviceToken = await notificationService.getDeviceToken();
      final updatedUserModel = authProvider.userModel?.copyWith(
        deviceToken: deviceToken,
      );
      print("DEVICE TOKEN: $deviceToken");
      if (updatedUserModel != null) {
        await _authService.updateUser(updatedUserModel);
        // Update location monitor with new user info
        _locationMonitor.updateUser(updatedUserModel);
      }

      authProvider.fetchAndSetUser(authProvider.userModel!.id);
    }
  }

  /// Start location monitoring for background notifications
  Future<void> _startLocationMonitoring() async {
    final authProvider = Provider.of<auth_provider.AuthProvider>(
      context,
      listen: false,
    );

    if (authProvider.userModel != null) {
      // Check location permission before starting monitoring
      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.whileInUse ||
          permission == LocationPermission.always) {
        await _locationMonitor.startMonitoring(
          authProvider.userModel!.id,
          authProvider.userModel!,
        );
      }
    }
  }

  /// Show dialog when location services are disabled
  void _showLocationServiceDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Location Services Disabled'),
          content: const Text(
            'Please enable location services in your device settings to use location-based features.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                Geolocator.openLocationSettings();
              },
              child: const Text('Open Settings'),
            ),
          ],
        );
      },
    );
  }

  /// Show dialog when permission is denied
  void _showPermissionDeniedDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Location Permission Denied'),
          content: const Text(
            'Location permission is required for location-based reminders. Please grant permission in app settings.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.pop(context);
                // Retry permission request
                await _requestLocationPermission();
              },
              child: const Text('Try Again'),
            ),
          ],
        );
      },
    );
  }

  /// Show dialog when permission is denied forever
  void _showPermissionDeniedForeverDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Location Permission Required'),
          content: const Text(
            'Location permission has been permanently denied. Please enable it in app settings to use location-based features.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                Geolocator.openAppSettings();
              },
              child: const Text('Open Settings'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final poppins = GoogleFonts.poppins();
    final authProvider = Provider.of<auth_provider.AuthProvider>(context);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Top row: AI Powered Reminders pill (WITH toggle inside) + profile placeholder
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
              child: Row(
                children: [
                  // ✅ Toggle moved INSIDE this pill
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
                          "assets/icon.png",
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
                    child: Consumer<auth_provider.AuthProvider>(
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

            // Tasks List Header
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  "Tasks List",
                  style: poppins.copyWith(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF111827),
                  ),
                ),
              ),
            ),

            // Search bar row with filter icon button
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 2, 14, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Row(
                        children: [
                          const SizedBox(width: 10),
                          Icon(
                            Icons.search,
                            size: 18,
                            color: Colors.grey.shade500,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: searchController,
                              style: poppins.copyWith(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                                color: const Color(0xFF111827),
                              ),
                              decoration: InputDecoration(
                                hintText: "Search Task",
                                hintStyle: poppins.copyWith(
                                  fontSize: 12,
                                  color: Colors.grey.shade500,
                                  fontWeight: FontWeight.w400,
                                ),
                                border: InputBorder.none,
                                isDense: true,
                              ),
                              onChanged: (_) {
                                searchItems();
                              },
                            ),
                          ),
                          if (createdOnDate != null ||
                              searchController.text.isNotEmpty)
                            IconButton(
                              onPressed: () {
                                setState(() {
                                  createdOnDate = null;
                                  searchController.clear();
                                });
                                searchItems();
                              },
                              icon: Icon(
                                Icons.clear,
                                size: 18,
                                color: Colors.grey.shade600,
                              ),
                              splashRadius: 18,
                              tooltip: "Clear",
                            ),
                          IconButton(
                            onPressed: _openDatePicker,
                            icon: Icon(
                              Icons.tune,
                              size: 18,
                              color: Colors.grey.shade600,
                            ),
                            splashRadius: 18,
                            tooltip: "Filter by Date",
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Todos list
            Expanded(
              child: Consumer<TodoProvider>(
                builder: (context, todoProvider, child) {
                  if (todoProvider.isLoading) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  // Get todos based on selected bottom index
                  List<ToDoModel> displayTodos = selectedBottomIndex == 0
                      ? todoProvider.completedTodos
                      : todoProvider.pendingTodos;

                  // Apply filters
                  displayTodos = _applyFilters(displayTodos);

                  // Apply search results if search is active
                  if (searchController.text.isNotEmpty) {
                    displayTodos = searchResult;
                  }

                  if (displayTodos.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 30),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              isSearchEmpty
                                  ? "No Results Found"
                                  : selectedBottomIndex == 0
                                  ? "No Completed Tasks"
                                  : "Add a Task",
                              style: poppins.copyWith(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF3A8F86),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              isSearchEmpty
                                  ? "No tasks match your search criteria."
                                  : selectedBottomIndex == 0
                                  ? "You haven't completed any tasks yet."
                                  : "Tap the 'Add Task' button to set a task,\n"
                                        "select a location, and get reminders\n"
                                        "when you're near.",
                              textAlign: TextAlign.center,
                              style: poppins.copyWith(
                                fontSize: 11,
                                height: 1.35,
                                fontWeight: FontWeight.w400,
                                color: Colors.grey.shade500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    itemCount: displayTodos.length,
                    itemBuilder: (context, index) {
                      final todo = displayTodos[index];
                      return _buildTodoCard(todo, poppins, context);
                    },
                  );
                },
              ),
            ),

            // Bottom navigation (UI-only)
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 6, 10, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _navItem(
                    poppins: poppins,
                    icon: Icons.check_circle_outline,
                    label: "Completed",
                    isActive: selectedBottomIndex == 0,
                    onTap: () {
                      setState(() => selectedBottomIndex = 0);
                      // Refresh search when switching tabs
                      searchItems();
                    },
                    isCenter: false,
                  ),
                  _navItem(
                    poppins: poppins,
                    icon: Icons.add,
                    label: "Add Task",
                    isActive: selectedBottomIndex == 1,
                    onTap: () async {
                      if (selectedBottomIndex == 0) {
                        // If on Completed view, switch to Pending view
                        setState(() => selectedBottomIndex = 1);
                        searchItems();
                      } else {
                        // If on Pending view, open Create Task screen
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const CreateTaskScreen(),
                          ),
                        );
                        // Refresh todos when returning from create task screen
                        _loadTodos();
                      }
                    },
                    isCenter: true,
                  ),
                  _navItem(
                    poppins: poppins,
                    icon: Icons.notifications_none,
                    label: "Notifications",
                    isActive: selectedBottomIndex == 2,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const NotificationSettingsScreen(),
                        ),
                      );
                    },
                    isCenter: false,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------- Date Filter ----------

  Future<void> _openDatePicker() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: createdOnDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: const Color(0xFF2E8B82), // Teal-green
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: Colors.black,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => createdOnDate = picked);
      // Refresh search when filter changes
      searchItems();
    }
  }

  // ---------- Todo card widget ----------

  Future<String> _getAddressFromCoordinates(
    double latitude,
    double longitude,
  ) async {
    final cacheKey = '${latitude}_$longitude';
    if (_addressCache.containsKey(cacheKey)) {
      return _addressCache[cacheKey]!;
    }

    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(
        latitude,
        longitude,
      );

      if (placemarks.isNotEmpty) {
        Placemark place = placemarks[0];
        String address = [
          place.street,
          place.subThoroughfare,
          place.thoroughfare,
          place.locality,
          place.subAdministrativeArea,
          place.administrativeArea,
          place.country,
        ].where((element) => element != null && element.isNotEmpty).join(', ');

        _addressCache[cacheKey] = address;
        return address;
      }
    } catch (e) {
      // Handle error silently
    }
    return "Location not available";
  }

  Widget _buildTodoCard(
    ToDoModel todo,
    TextStyle poppins,
    BuildContext context,
  ) {
    final todoProvider = Provider.of<TodoProvider>(context, listen: false);
    final authProvider = Provider.of<auth_provider.AuthProvider>(
      context,
      listen: false,
    );
    final isCompleted = todo.isCompleted ?? false;
    // Format date
    String dateStr = "No date";
    if (todo.createdAt != null) {
      final date = DateTime.fromMillisecondsSinceEpoch(todo.createdAt!);
      dateStr = "${date.day}/${date.month}/${date.year}";
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title and Date row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  todo.title ?? "Untitled Task",
                  style: poppins.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF111827),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                "Date created: $dateStr",
                style: poppins.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF2E8B82), // Teal-green color
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Location row
          if (todo.latitude != null && todo.longitude != null)
            FutureBuilder<String>(
              future: _getAddressFromCoordinates(
                todo.latitude!,
                todo.longitude!,
              ),
              builder: (context, snapshot) {
                final address = snapshot.data ?? "Loading address...";
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.location_on,
                      size: 16,
                      color: const Color(0xFF2E8B82), // Teal-green color
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        address,
                        style: poppins.copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                          color: Colors.grey.shade600,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),

          const SizedBox(height: 16),

          // Action buttons row
          Row(
            children: [
              // Delete button
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    if (authProvider.userModel != null) {
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text("Delete Task"),
                          content: const Text(
                            "Are you sure you want to delete this task?",
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context, false),
                              child: const Text("Cancel"),
                            ),
                            TextButton(
                              onPressed: () => Navigator.pop(context, true),
                              child: const Text(
                                "Delete",
                                style: TextStyle(color: Colors.red),
                              ),
                            ),
                          ],
                        ),
                      );
                      if (confirm == true) {
                        await todoProvider.deleteTodo(
                          todo.id,
                          authProvider.userModel!.id,
                          authProvider.userModel,
                        );
                        // Refresh task history after deletion
                        if (authProvider.userModel!.isAIAssistantEnabled ==
                            true) {
                          final taskHistoryProvider =
                              Provider.of<TaskHistoryProvider>(
                                context,
                                listen: false,
                              );
                          await taskHistoryProvider.fetchTaskHistory(
                            authProvider.userModel!.id,
                          );
                        }
                      }
                    }
                  },
                  icon: const Icon(Icons.delete, size: 16, color: Colors.red),
                  label: Text(
                    "Delete",
                    style: poppins.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.red,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.red),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // Completed button
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    if (authProvider.userModel != null) {
                      await todoProvider.toggleTodoCompletion(
                        todo,
                        authProvider.userModel!.id,
                      );
                    }
                  },
                  icon: Icon(
                    isCompleted
                        ? Icons.check_circle
                        : Icons.check_circle_outline,
                    size: 16,
                    color: Colors.green,
                  ),
                  label: Text(
                    "Completed",
                    style: poppins.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.green,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.green),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // Edit button
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => CreateTaskScreen(editingTodo: todo),
                      ),
                    );
                    // Refresh todos when returning from edit
                    _loadTodos();
                  },
                  icon: const Icon(Icons.edit, size: 16, color: Colors.blue),
                  label: Text(
                    "Edit",
                    style: poppins.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.blue,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.blue),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------- Bottom nav item ----------

  Widget _navItem({
    required TextStyle poppins,
    required IconData icon,
    required String label,
    required bool isActive,
    required VoidCallback onTap,
    required bool isCenter,
  }) {
    final inactive = const Color(0xFFB6BDC6);
    final active = const Color(0xFF6B7280);

    if (isCenter) {
      return Expanded(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GestureDetector(
              onTap: onTap,
              child: Container(
                width: 56,
                height: 56,
                decoration: const BoxDecoration(
                  color: Color(0xFF7FA3D6),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.add, size: 34, color: Colors.white),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: poppins.copyWith(
                fontSize: 10,
                fontWeight: FontWeight.w500,
                color: isActive ? active : inactive,
              ),
            ),
          ],
        ),
      );
    }

    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 24, color: isActive ? active : inactive),
            const SizedBox(height: 4),
            Text(
              label,
              style: poppins.copyWith(
                fontSize: 10,
                fontWeight: FontWeight.w500,
                color: isActive ? active : inactive,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
