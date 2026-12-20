import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/cargo_provider.dart';
import 'router/app_router.dart';

void main() => runApp(const CargoApp());

class CargoApp extends StatelessWidget {
  const CargoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => CargoProvider(),
      child: MaterialApp.router(
        title: 'Ачаа хянах',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorSchemeSeed: Colors.teal),
        routerConfig: appRouter,
      ),
    );
  }
}
