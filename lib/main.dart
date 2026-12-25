import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuth;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'data/database_helper.dart';
import 'providers/auth_provider.dart';
import 'providers/cargo_provider.dart';
import 'repositories/auth_repository.dart';
import 'repositories/cargo_repository.dart';
import 'repositories/firebase_cargo_repository.dart';
import 'repositories/user_repository.dart';
import 'router/app_router.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
  } catch (_) {
    runApp(
      const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Firebase эхлүүлж чадсангүй. google-services.json файлыг шалгана уу.',
              ),
            ),
          ),
        ),
      ),
    );
    return;
  }
  final db = await DatabaseHelper.open();
  runApp(
    CargoApp(
      auth: AuthRepository(
        FirebaseAuth.instance,
        FirebaseFirestore.instance,
        UserRepository(db),
      ),
      cargo: FirebaseCargoRepository(db, FirebaseFirestore.instance),
    ),
  );
}

class CargoApp extends StatefulWidget {
  final AuthRepository auth;
  final CargoRepository? cargo;
  const CargoApp({super.key, required this.auth, this.cargo});
  @override
  State<CargoApp> createState() => _CargoAppState();
}

class _CargoAppState extends State<CargoApp> {
  late final auth = AuthProvider(widget.auth)..restore();
  late final router = createRouter(auth);
  @override
  void dispose() {
    router.dispose();
    auth.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: auth),
      ChangeNotifierProxyProvider<AuthProvider, CargoProvider>(
        create: (_) => CargoProvider(widget.cargo),
        update: (_, session, provider) => provider!..setSession(session.user),
      ),
    ],
    child: MaterialApp.router(
      title: 'Ачаа хянах',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.teal,
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
        ),
      ),
      routerConfig: router,
    ),
  );
}
