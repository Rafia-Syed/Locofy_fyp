import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;
import 'package:googleapis_auth/auth_io.dart' as auth;
import 'dart:convert';
import '../models/todo_model.dart';
import '../screens/add_task.dart';

class NotificationService {
  FirebaseMessaging messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();
  GlobalKey<NavigatorState>? navigatorKey;
  bool _isInitialized = false;

  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'high_importance_channel',
    'High Importance Notifications',
    description: 'This channel is used for important notifications.',
    importance: Importance.max,
  );

  Future<bool> requestNotificationPermission() async {
    try {
      NotificationSettings settings = await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        carPlay: true,
        criticalAlert: true,
        provisional: false,
        announcement: true,
      );

      // Configure notification presentation options
      if (Platform.isAndroid) {
        await messaging.setForegroundNotificationPresentationOptions(
          alert: true,
          badge: true,
          sound: true,
        );
      } else {
        // iOS: Enable sound for background notifications
        // For foreground, we'll use local notifications to avoid duplicates
        await messaging.setForegroundNotificationPresentationOptions(
          alert: false, // Disable alert to prevent duplicates in foreground
          badge: true, // Keep badge enabled
          sound: true, // Enable sound for background notifications
        );
      }

      bool isAllowed = false;

      switch (settings.authorizationStatus) {
        case AuthorizationStatus.authorized:
          isAllowed = true;
          if (kDebugMode) print("✅ Notification permission granted");
          break;
        case AuthorizationStatus.provisional:
          isAllowed = true;
          if (kDebugMode)
            print("✅ Notification permission granted (provisional)");
          break;
        default:
          if (kDebugMode) print("❌ Notification permission denied");
          break;
      }

      return isAllowed;
    } catch (e) {
      if (kDebugMode) print("Error requesting notification permission: $e");
      return false;
    }
  }

  Future<String> getDeviceToken() async {
    try {
      String? deviceToken = await messaging.getToken();
      if (kDebugMode) {
        print("deviceToken");
        print(deviceToken);
      }

      return deviceToken!;
    } catch (e, stacktrace) {
      if (kDebugMode) {
        print("Error getting device token: $e - $stacktrace");
      }
      return '';
    }
  }

  void getNotification(BuildContext context) {
    FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
      if (message.notification != null) {
        await showNotification(context, message);
      }
    });
  }

  Future<void> showNotification(
    BuildContext context,
    RemoteMessage message,
  ) async {
    // Initialize notifications only once
    if (!_isInitialized) {
      await initNotifications(context, message);
    }

    AndroidNotificationChannel channel = AndroidNotificationChannel(
      'high_importance_channel',
      "High Importance Notifications",
      importance: Importance.max,
    );
    AndroidNotificationDetails androidNotificationDetails =
        AndroidNotificationDetails(
          channel.id,
          channel.name,
          channelDescription: "Iyagi Asia",
          importance: Importance.high,
          priority: Priority.high,
          ticker: "ticker",
        );

    DarwinNotificationDetails darwinNotificationDetails =
        const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
          sound: 'default',
        );

    NotificationDetails notificationDetails = NotificationDetails(
      android: androidNotificationDetails,
      iOS: darwinNotificationDetails,
    );

    Future.delayed(Duration.zero, () {
      flutterLocalNotificationsPlugin.show(
        message.hashCode,
        message.notification!.title.toString(),
        message.notification!.body.toString(),
        notificationDetails,
      );
    });
  }

  Future<void> initNotifications(
    BuildContext context,
    RemoteMessage message,
  ) async {
    if (_isInitialized) {
      return;
    }

    var androidInitializationSettings = const AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    var darwinInitializationSettings = const DarwinInitializationSettings(
      requestSoundPermission: true,
    );

    var initializationSettings = InitializationSettings(
      android: androidInitializationSettings,
      iOS: darwinInitializationSettings,
    );

    await flutterLocalNotificationsPlugin.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: (payload) {
        // Use the context from the navigator key if available, otherwise use the provided context
        final navigatorContext = navigatorKey?.currentContext ?? context;
        handleMessage(navigatorContext, message);
      },
    );

    // Create the notification channel (required for Android 8.0+)
    if (Platform.isAndroid) {
      final androidPlugin = flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();

      // Create the notification channel
      await androidPlugin?.createNotificationChannel(_channel);

      // Request notification permission for Android 13+
      await androidPlugin?.requestNotificationsPermission();
    }

    _isInitialized = true;
  }

  Future<void> setupInteractMessage(BuildContext context) async {
    RemoteMessage? initialMessage = await FirebaseMessaging.instance
        .getInitialMessage();
    if (initialMessage != null) {
      handleMessage(context, initialMessage);
    }

    FirebaseMessaging.onMessageOpenedApp.listen((event) {
      handleMessage(context, event);
    });
  }

  void handleMessage(BuildContext context, RemoteMessage message) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const AddTaskHomeScreen()),
    );
  }

  Future<String> getServerToken() async {
    final scopes = [
      'https://www.googleapis.com/auth/userinfo.email',
      'https://www.googleapis.com/auth/firebase.database',
      'https://www.googleapis.com/auth/firebase.messaging',
    ];

    final Object serverAccountJson = {
      "type": "service_account",
      "project_id": "locofy-f713b",
      "private_key_id": "23d611ad07d7ca5f9d79b061ef80040a31f0f34a",
      "private_key":
          "-----BEGIN PRIVATE KEY-----\nMIIEvQIBADANBgkqhkiG9w0BAQEFAASCBKcwggSjAgEAAoIBAQC37rjqAYBhnETc\n1URg1ZwC6FZTYfvn0X6fag6bSXkmBy1jrY1XInyQSqeSCvVN/vxkVAzlEQzqz3DD\nm7sSdnQcmSAAdNhYnZON0DX0moY3bEKjokdjzR2+v4TUmJSOZKc3vCB5OGstKJog\n+8/XxIVZjo0Fl1CDV6I7DDBIqbtpnCTnnJsXogHQh+pDr6USJAbcdV5im3HEQ7yH\nv2mybKdD4XgDsbQj+v4m3ngZn8FsogATroJ3ata9aQedzbOy6COlj3quGBQ8v1Yc\nT07n7DsIXMZq7MzygIy+P0ADTX3k17gMF6Ogrm54C21XzUzu8rx+ORhjfP8rpgb0\n+NVikhEHAgMBAAECggEASeRhLD1TLqOhdJhHAqH+LZraR2BHW5+pf3CTkqYHQhRD\nE1bfP+Cuaydav4ygdOeZzNKJZaMebdzNf//5vRaSWgTYOua2HY+cfi3l5zEG95AK\nC4P/qyP1rbJyMhhkIfpkxTrSTvCv+fHkTZjsLFIaglqG4/aglUto9NDWOvLZRDkT\nUtSTre6MhP48qTfU8ZXzDO+gqK2e4O5nBmV7Pnp5ZqwX3tpsPNLlE+BsPhNjAqm4\nrdVAxUytyUdpXN5lNH4WtXL2fblxxmH1zauzaUbgjgbNMHP3UBq2i1qU/7bO4XqP\nTE3hv8olnsPFeP2dNTw6lxuBFpUTHnSA5qDGONNY4QKBgQD10fWfT5jYkYX6Es8T\nK5e1/JJ2rulms4Lj3NL1XxwFGUGqb3Bq0NNKQNbAeoPwZQdLLfvTAKS7gLYe+JmR\ncVGKesj3zFSFqUkrQGuNXAJNICQsAH/cnSjKzGt976IQlGhq14nlgaGwUgGCczHM\nOCPQ/Gk7O2ByR6BE2lO/HpIZpwKBgQC/jKqetHmiyrgfTj3eSaOrgu4Jj3Q6DYR/\nxPtnEW/+BqcmCZLUfLnNGoQ7lNMzucHeZ8+gNSRc/wgglevEdOK0nFoHaKByM0MF\nYlG01CP6pUSQzAHRxvbW0KenlnHxIVcs5WT/I6yZgJfJuCqOEg1okJ/fZGd2KsSf\nipPtQvB5oQKBgB9AjkWuzPPbrHjao1EAnc0ZS1WjbzELaXymuntPmDRdvad5e4VY\n/0PVcngOG3AYqBC6y+VLk6Xy+zR8zqlbCs7cRWibpbNIjnDdQ884/2Hm0DJ37cmS\ngXkm/BOKv8Pz2kKbHID9Nh1Aj8iR9KbODF+pd4d8SQq+aHXYfAU0UcbJAoGBAKi+\n/GR565pNam0x2XElgImM+7Tyatrlo6+H0k5XX0jzhXcOAgstoeWdkZaHopQz9iW/\nYHrrthAzIG7MhHp62mlwQCO8uXRB0q5AkmhyZwvdYo0JHCU5WaWfBcOu1swtqgXE\nRPg77kcAsTelBeBI6QUQO7dqVXcVcEh4pZ7kVMNhAoGADhDTkMKI4270RqEN3oWO\nrDto33dPd9TTPIx3Lv0Wqh8cbTT5RSE1DrAkj0C935OgiHBlbgV8Isd/T5sCKIpR\nVmTT1vjtl7L69I2PBmUrL0KG7l7mn47tzLHFE7K31rG3C8nJ2WJsPBq9HF20AQvI\niDwx4Tf+werYBrwhN9OqnJA=\n-----END PRIVATE KEY-----\n",
      "client_email":
          "firebase-adminsdk-fbsvc@locofy-f713b.iam.gserviceaccount.com",
      "client_id": "117132613823650593036",
      "auth_uri": "https://accounts.google.com/o/oauth2/auth",
      "token_uri": "https://oauth2.googleapis.com/token",
      "auth_provider_x509_cert_url":
          "https://www.googleapis.com/oauth2/v1/certs",
      "client_x509_cert_url":
          "https://www.googleapis.com/robot/v1/metadata/x509/firebase-adminsdk-fbsvc%40locofy-f713b.iam.gserviceaccount.com",
      "universe_domain": "googleapis.com",
    };

    final client = await auth.clientViaServiceAccount(
      auth.ServiceAccountCredentials.fromJson(serverAccountJson),
      scopes,
    );

    final accessServerKey = client.credentials.accessToken.data;

    // auth.AccessCredentials accessCredentials =
    //     await auth.obtainAccessCredentialsViaServiceAccount(
    //   auth.ServiceAccountCredentials.fromJson(serverAccountJson),
    //   scopes,
    //   client,
    // );

    return accessServerKey;
  }

  Future<void> sendNotificationToSelectedUser({
    required String deviceToken,
    required ToDoModel todoModel,
  }) async {
    final String serverKey = await getServerToken();

    //log("serverKey: $serverKey");

    String firebasePostNotificationEndPoint =
        'https://fcm.googleapis.com/v1/projects/locofy-f713b/messages:send';

    final Map<String, dynamic> message = {
      'message': {
        'token': deviceToken,
        'notification': {
          'title': todoModel.title ?? "",
          'body': todoModel.description ?? "",
        },
        'data': {'type': "todo", 'notificationId': todoModel.id},
      },
    };

    final http.Response response = await http.post(
      Uri.parse(firebasePostNotificationEndPoint),
      headers: <String, String>{
        'Content-Type': 'application/Json',
        'Authorization': 'Bearer $serverKey',
      },
      body: jsonEncode(message),
    );

    if (response.statusCode == 200) {
      if (kDebugMode) {
        print("NOTIFICATION SEND SUCCESSFUL");
      }
    } else {
      if (kDebugMode) {
        print(
          "ERROR NOTIFICATION IS FAILED: ${response.statusCode} - ${response.body}",
        );
      }
    }
  }

  Future<void> sendAIReminderNotification({
    required String deviceToken,
    required String title,
    required String? locationDescription,
  }) async {
    final String serverKey = await getServerToken();

    String firebasePostNotificationEndPoint =
        'https://fcm.googleapis.com/v1/projects/locofy-f713b/messages:send';

    // Generate AI reminder message based on task title
    String reminderBody = _generateAIReminderMessage(title, locationDescription);

    final Map<String, dynamic> message = {
      'message': {
        'token': deviceToken,
        'notification': {
          'title': 'AI Reminder',
          'body': reminderBody,
        },
        'data': {'type': "ai_reminder"},
      },
    };

    final http.Response response = await http.post(
      Uri.parse(firebasePostNotificationEndPoint),
      headers: <String, String>{
        'Content-Type': 'application/Json',
        'Authorization': 'Bearer $serverKey',
      },
      body: jsonEncode(message),
    );

    if (response.statusCode == 200) {
      if (kDebugMode) {
        print("AI REMINDER NOTIFICATION SEND SUCCESSFUL");
      }
    } else {
      if (kDebugMode) {
        print(
          "ERROR AI REMINDER NOTIFICATION IS FAILED: ${response.statusCode} - ${response.body}",
        );
      }
    }
  }

  String _generateAIReminderMessage(String title, String? locationDescription) {
    // Generate contextual reminder message
    String baseMessage = "You usually ";
    
    // Extract action from title (e.g., "Buy medicine" -> "buy your medicine")
    String lowerTitle = title.toLowerCase();
    
    // Common patterns
    if (lowerTitle.contains('buy') || lowerTitle.contains('purchase')) {
      baseMessage += "buy your ${_extractItemFromTitle(title)}";
    } else if (lowerTitle.contains('pick') || lowerTitle.contains('get')) {
      baseMessage += "pick up your ${_extractItemFromTitle(title)}";
    } else if (lowerTitle.contains('visit')) {
      baseMessage += "visit ${_extractItemFromTitle(title)}";
    } else {
      // Generic fallback
      baseMessage += "perform this task: $title";
    }
    
    if (locationDescription != null && locationDescription.isNotEmpty) {
      baseMessage += " from this place.";
    } else {
      baseMessage += " at this location.";
    }
    
    return baseMessage;
  }

  String _extractItemFromTitle(String title) {
    // Simple extraction - remove common action words
    String cleaned = title
        .replaceAll(RegExp(r'\b(buy|purchase|pick|get|visit|go to|at)\b', caseSensitive: false), '')
        .trim();
    
    if (cleaned.isEmpty) {
      return "items";
    }
    
    return cleaned;
  }
}
