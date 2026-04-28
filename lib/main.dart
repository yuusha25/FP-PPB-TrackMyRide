import 'package:flutter/material.dart';
import 'package:trackmyride/pages/login.dart';
import 'package:trackmyride/pages/register.dart';
import 'package:trackmyride/layout/main_scaffold.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'firebase_options.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

const String ACCESS_TOKEN = String.fromEnvironment("ACCESS_TOKEN");

void main() async{
  WidgetsFlutterBinding.ensureInitialized();
  FlutterForegroundTask.initCommunicationPort();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  if (ACCESS_TOKEN.isEmpty) {
    throw Exception("ACCESS_TOKEN tidak ada");
  }

  MapboxOptions.setAccessToken(ACCESS_TOKEN);
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
   Widget build(BuildContext context) {
    return MaterialApp(
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          }
          if (snapshot.hasData) {
            return const MainScaffold();
          }
          return const LoginScreen();
        },
      ),
      routes: {
        'home': (context) => const MainScaffold(),
        'login': (context) => const LoginScreen(),
        'register': (context) => const RegisterScreen(),
      },
    );
  }
}
