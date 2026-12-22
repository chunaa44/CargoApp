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
    return path == target ||
            (path.startsWith('$target/cargo/') &&
                state.pathParameters['id'] != null)
        ? null
        : target;
  },
  routes: [
    GoRoute(
      path: '/',
      builder: (_, _) =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
    ),
    GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
    GoRoute(path: '/register', builder: (_, _) => const RegisterScreen()),
    for (final path in ['/home', '/admin'])
      GoRoute(
        path: path,
        builder: (_, _) => HomeScreen(key: ValueKey(auth.user?.id)),
        routes: [
          GoRoute(
            path: 'cargo/:id',
            builder: (_, state) => CargoDetails(state.pathParameters['id']!),
          ),
        ],
      ),
  ],
);
