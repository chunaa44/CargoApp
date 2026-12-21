import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../models/user_role.dart';
import '../providers/auth_provider.dart';
import '../screens/login_screen.dart';
import '../screens/register_screen.dart';
import '../screens/home_screen.dart';

GoRouter createRouter(AuthProvider auth) => GoRouter(
  refreshListenable: auth,
  redirect: (_, state) {
    final path = state.uri.path;
    if (auth.restoring) return path == '/' ? null : '/';
    if (auth.user == null) {
      return {'/login', '/register'}.contains(path) ? null : '/login';
    }
    final target = auth.user!.role == UserRole.admin ? '/admin' : '/home';
    return path == target ? null : target;
  },
  routes: [
    GoRoute(
      path: '/',
      builder: (_, _) =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
    ),
    GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
    GoRoute(path: '/register', builder: (_, _) => const RegisterScreen()),
    GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),
    GoRoute(path: '/admin', builder: (_, _) => const HomeScreen(admin: true)),
  ],
);
