import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/cargo_provider.dart';

class HomeScreen extends StatelessWidget {
  final bool admin;
  const HomeScreen({super.key, this.admin = false});
  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final cargo = context.watch<CargoProvider>();
    final count = cargo.items.length;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ачаа хянах'),
        actions: [
          TextButton.icon(
            onPressed: auth.busy ? null : auth.logout,
            icon: const Icon(Icons.logout),
            label: const Text('Гарах'),
          ),
        ],
      ),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              admin
                  ? Icons.admin_panel_settings_outlined
                  : Icons.inventory_2_outlined,
              size: 64,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text(
              admin ? 'Админы самбар' : 'Миний ачаа',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            Text(auth.user?.phone ?? ''),
            const SizedBox(height: 8),
            if (!admin)
              Text(
                cargo.failed
                    ? 'Ачааны мэдээллийг уншиж чадсангүй.'
                    : count == 0
                    ? 'Бүртгэлтэй ачаа байхгүй байна.'
                    : 'Нийт ачаа: $count',
              ),
            if (auth.busy) const CircularProgressIndicator(),
            if (auth.error != null) Text(auth.error!),
          ],
        ),
      ),
    );
  }
}
