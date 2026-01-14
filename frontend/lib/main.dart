import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:locofy/firebase_options.dart';
import 'package:locofy/screens/auth/splash_screen.dart';
import 'package:locofy/provider/auth_provider.dart';
import 'package:locofy/provider/todo_provider.dart';
import 'package:locofy/provider/task_history_provider.dart';
import 'package:provider/provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  FirebaseMessaging.onBackgroundMessage(_firebaseMessageingBackgroundHandler);
  runApp(const MyApp());
}

@pragma('vm:entry-point')
Future<void> _firebaseMessageingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => TodoProvider()),
        ChangeNotifierProvider(create: (_) => TaskHistoryProvider()),
      ],
      child: MaterialApp(
        title: 'LOCOFY',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(useMaterial3: false, primaryColor: Color(0xFF7FA9D9)),
        home: const SplashScreen(),
      ),
    );
  }
}
