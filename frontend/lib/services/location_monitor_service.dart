import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import '../models/todo_model.dart';
import '../models/user_model.dart';
import '../utils/utils.dart';
import 'notification_service.dart';
import 'todo_service.dart';

class LocationMonitorService {
  static final LocationMonitorService _instance =
      LocationMonitorService._internal();
  factory LocationMonitorService() => _instance;
  LocationMonitorService._internal();

  StreamSubscription<Position>? _positionStream;
  final NotificationService _notificationService = NotificationService();
  final ToDoService _todoService = ToDoService();

  String? _currentUserId;
  UserModel? _currentUser;
  bool _isMonitoring = false;

  // Track last check time to prevent too frequent checks
  DateTime? _lastCheckTime;
  static const int _minCheckInterval = 60; // Minimum 60 seconds between checks

  // Track notified todos to prevent duplicate notifications
  final Set<String> _recentlyNotifiedTodos = {};
  static const int _notificationCooldown = 300; // 5 minutes in seconds

  // Default radius in kilometers (500 meters = 0.5 km)
  static const double _notificationRadius = 0.5;

  // Minimum time between location updates (in seconds)
  static const int _locationUpdateInterval = 60; // Increased to 60 seconds

  // Minimum distance to trigger location update (in meters)
  static const int _locationUpdateDistance = 100; // Increased to 100 meters

  /// Start monitoring user location and checking for nearby todos
  Future<void> startMonitoring(String userId, UserModel user) async {
    if (_isMonitoring) {
      if (kDebugMode) {
        print("Location Monitor: Already monitoring, updating user info");
      }
      // Update user info even if already monitoring
      _currentUserId = userId;
      _currentUser = user;
      return;
    }

    _currentUserId = userId;
    _currentUser = user;
    _isMonitoring = true;

    if (kDebugMode) {
      print("Location Monitor: Starting location monitoring for user: $userId");
      print(
        "Location Monitor: AI Power Reminder: ${user.isAIAssistantEnabled ?? false}",
      );
    }

    try {
      // Check location permission
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission != LocationPermission.whileInUse &&
          permission != LocationPermission.always) {
        if (kDebugMode) print("Location permission not granted");
        _isMonitoring = false;
        return;
      }

      // Start listening to position stream
      _positionStream =
          Geolocator.getPositionStream(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high,
              distanceFilter: _locationUpdateDistance,
              timeLimit: Duration(seconds: _locationUpdateInterval),
            ),
          ).listen(
            (Position position) {
              _checkNearbyTodos(position);
            },
            onError: (error) {
              if (kDebugMode) print("Location stream error: $error");
            },
          );
    } catch (e) {
      if (kDebugMode) print("Error starting location monitoring: $e");
      _isMonitoring = false;
    }
  }

  /// Stop monitoring location
  void stopMonitoring() {
    if (kDebugMode) print("Stopping location monitoring");
    _positionStream?.cancel();
    _positionStream = null;
    _isMonitoring = false;
    _currentUserId = null;
    _currentUser = null;
  }

  /// Check if user is near any todo locations and send notifications
  Future<void> _checkNearbyTodos(Position userPosition) async {
    if (_currentUserId == null || _currentUser == null) {
      if (kDebugMode) {
        print("Location Monitor: Skipping - user not set");
      }
      return;
    }

    // Prevent too frequent checks
    final now = DateTime.now();
    if (_lastCheckTime != null) {
      final timeSinceLastCheck = now.difference(_lastCheckTime!).inSeconds;
      if (timeSinceLastCheck < _minCheckInterval) {
        if (kDebugMode) {
          print(
            "Location Monitor: Skipping check - too soon since last check ($timeSinceLastCheck seconds)",
          );
        }
        return;
      }
    }
    _lastCheckTime = now;

    try {
      if (kDebugMode) {
        print(
          "Location Monitor: Checking nearby todos for user: $_currentUserId",
        );
        print(
          "Location Monitor: User position - Lat: ${userPosition.latitude}, Lng: ${userPosition.longitude}",
        );
      }

      // Fetch all pending todos for the user
      final todos = await _todoService.getAllTodo(_currentUserId!);

      if (kDebugMode) {
        print("Location Monitor: Found ${todos.length} total todos");
      }

      // Filter todos that:
      // 1. Have location set
      // 2. Are not completed
      // 3. Have not been notified yet
      final pendingTodosWithLocation = todos.where((todo) {
        // Check if we recently notified this todo (within cooldown period)
        if (_recentlyNotifiedTodos.contains(todo.id)) {
          if (kDebugMode) {
            print(
              "Location Monitor: Skipping todo '${todo.title}' - recently notified",
            );
          }
          return false;
        }

        final hasLocation = todo.latitude != null && todo.longitude != null;
        final isNotCompleted = todo.isCompleted != true;
        final isNotNotified = todo.isNotified != true;

        if (kDebugMode && hasLocation && isNotCompleted) {
          print(
            "Location Monitor: Todo '${todo.title}' - hasLocation: $hasLocation, isNotCompleted: $isNotCompleted, isNotNotified: $isNotNotified",
          );
        }

        return hasLocation && isNotCompleted && isNotNotified;
      }).toList();

      if (kDebugMode) {
        print(
          "Location Monitor: ${pendingTodosWithLocation.length} todos with location and eligible for notification",
        );
      }

      if (pendingTodosWithLocation.isEmpty) {
        return;
      }

      // Check distance for each todo
      for (var todo in pendingTodosWithLocation) {
        final distance = Utils.calculateDistance(
          userPosition.latitude,
          userPosition.longitude,
          todo.latitude!,
          todo.longitude!,
        );

        if (kDebugMode) {
          print(
            "Location Monitor: Distance to '${todo.title}': ${(distance * 1000).toStringAsFixed(0)}m (radius: ${(_notificationRadius * 1000).toStringAsFixed(0)}m)",
          );
        }

        // If user is within notification radius
        if (distance <= _notificationRadius) {
          if (kDebugMode) {
            print(
              "Location Monitor: ✅ User is within ${(distance * 1000).toStringAsFixed(0)}m of todo: ${todo.title} - Sending notification",
            );
          }

          // Send notification
          await _sendNotificationForTodo(todo);

          // Update todo as notified
          await _markTodoAsNotified(todo);

          // Add to recently notified set
          _recentlyNotifiedTodos.add(todo.id);

          // Remove from recently notified set after cooldown period
          Future.delayed(const Duration(seconds: _notificationCooldown), () {
            _recentlyNotifiedTodos.remove(todo.id);
          });
        }
      }
    } catch (e) {
      if (kDebugMode)
        print("Location Monitor: Error checking nearby todos: $e");
    }
  }

  /// Send notification for a todo
  Future<void> _sendNotificationForTodo(ToDoModel todo) async {
    try {
      if (_currentUser?.deviceToken == null ||
          _currentUser!.deviceToken!.isEmpty) {
        if (kDebugMode) print("Device token not available");
        return;
      }

      await _notificationService.sendNotificationToSelectedUser(
        deviceToken: _currentUser!.deviceToken!,
        todoModel: todo,
      );

      if (kDebugMode) {
        print("Notification sent for todo: ${todo.title}");
      }
    } catch (e) {
      if (kDebugMode) print("Error sending notification: $e");
    }
  }

  /// Mark todo as notified in Firebase
  Future<void> _markTodoAsNotified(ToDoModel todo) async {
    try {
      final updatedTodo = todo.copyWith(
        isNotified: true,
        updatedAt: DateTime.now().millisecondsSinceEpoch,
      );

      await _todoService.updateTodo(updatedTodo);

      if (kDebugMode) {
        print("Todo marked as notified: ${todo.id}");
      }
    } catch (e) {
      if (kDebugMode) print("Error marking todo as notified: $e");
    }
  }

  /// Update current user info (for device token updates)
  void updateUser(UserModel user) {
    _currentUser = user;
  }

  /// Check if monitoring is active
  bool get isMonitoring => _isMonitoring;
}
