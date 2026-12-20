import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/cargo_provider.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final count = context.watch<CargoProvider>().items.length;
    return Scaffold(
      appBar: AppBar(title: const Text('Ачаа хянах')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.inventory_2_outlined,
              size: 64,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text(
              'Миний ачаа',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              count == 0
                  ? 'Бүртгэлтэй ачаа байхгүй байна.'
                  : 'Нийт ачаа: $count',
            ),
          ],
        ),
      ),
    );
  }
}
