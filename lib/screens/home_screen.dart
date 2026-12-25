import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/cargo.dart';
import '../models/cargo_status.dart';
import '../providers/auth_provider.dart';
import '../providers/cargo_provider.dart';
import '../widgets/cargo_dialog.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String query = '';
  CargoStatus? status;
  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final p = context.watch<CargoProvider>();
    final rows = p.filter(query, status);
    final all = p.items;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          p.admin ? 'Админы самбар' : 'Миний ачаа',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        actions: [
          IconButton(
            tooltip: 'Шинэчлэх',
            onPressed: p.loading || p.saving ? null : p.retry,
            icon: const Icon(Icons.refresh),
          ),
          TextButton.icon(
            onPressed: auth.busy ? null : auth.logout,
            icon: const Icon(Icons.logout),
            label: const Text('Гарах'),
          ),
        ],
      ),
      floatingActionButton: p.admin || p.loading || p.failed
          ? null
          : FloatingActionButton(
              tooltip: 'Ачаа бүртгэх',
              onPressed: () => cargoDialog(context, ActionType.create),
              child: const Icon(Icons.add),
            ),
      body: SafeArea(
        child: ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
          itemCount: 1 + (p.failed || p.loading ? 0 : rows.length),
          itemBuilder: (context, i) {
            if (i > 0) {
              final c = rows[i - 1];
              return CargoCard(
                c,
                onTap: () => context.go(
                  '/${p.admin ? 'admin' : 'home'}/cargo/${Uri.encodeComponent(c.id)}',
                ),
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${auth.user?.phone ?? ''}   •   Нийт ачаа: ${all.length}',
                ),
                if (!p.admin && !p.loading && !p.failed)
                  Text('Олгогдоогүй ачааны нийт төлбөр: ${p.total} ₮'),
                if (auth.error != null) Text(auth.error!),
                const SizedBox(height: 16),
                TextField(
                  onChanged: (v) => setState(() => query = v),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    labelText: p.admin
                        ? 'Хяналтын код эсвэл утас'
                        : 'Хяналтын кодоор хайх',
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  children: [
                    for (final s in [null, ...CargoStatus.values])
                      ChoiceChip(
                        showCheckmark: false,
                        label: Text(
                          '${s?.label ?? 'Бүгд'}${p.admin ? ' · ${s == null ? all.length : all.where((c) => c.status == s).length}' : ''}',
                        ),
                        selected: status == s,
                        onSelected: (_) => setState(() => status = s),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                if (p.loading || p.failed)
                  _LoadState(p)
                else if (rows.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: Text(
                      all.isEmpty
                          ? 'Бүртгэлтэй ачаа байхгүй байна.'
                          : 'Тохирох ачаа олдсонгүй.',
                      textAlign: TextAlign.center,
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _LoadState extends StatelessWidget {
  final CargoProvider p;
  const _LoadState(this.p);
  @override
  Widget build(BuildContext context) => Center(
    child: p.loading
        ? const CircularProgressIndicator()
        : Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Ачааны мэдээллийг уншиж чадсангүй.'),
              TextButton(
                onPressed: p.retry,
                child: const Text('Дахин оролдох'),
              ),
            ],
          ),
  );
}

Color _color(CargoStatus s) => [
  Colors.blueGrey.shade700,
  Colors.deepOrange.shade800,
  Colors.blue.shade800,
  Colors.indigo,
  Colors.teal.shade800,
][s.index];

class CargoCard extends StatelessWidget {
  final Cargo cargo;
  final VoidCallback? onTap;
  const CargoCard(this.cargo, {super.key, this.onTap});
  @override
  Widget build(BuildContext context) {
    final c = cargo;
    final phone = context.watch<CargoProvider>().phone(c);
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      c.trackingCode,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  if (onTap != null) const Icon(Icons.chevron_right),
                ],
              ),
              if (c.description.isNotEmpty) Text(c.description),
              if (phone != null)
                Text(
                  "Эзэмшигч: ${context.read<CargoProvider>().name(c) ?? 'Нэр бүртгээгүй'}",
                ),
              if (phone != null) Text('Утас: $phone'),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    Icons.inventory_2_outlined,
                    color: _color(c.status),
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      c.status.label,
                      style: TextStyle(
                        color: _color(c.status),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const Divider(height: 24),
              Wrap(
                spacing: 20,
                children: [
                  Text('Жин: ${c.weightKg ?? '—'} кг'),
                  Text('Төлбөр: ${c.priceMnt ?? '—'} ₮'),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CargoDetails extends StatelessWidget {
  final String id;
  const CargoDetails(this.id, {super.key});
  @override
  Widget build(BuildContext context) {
    final p = context.watch<CargoProvider>();
    final c = p.items.where((e) => e.id == id).firstOrNull;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Буцах',
          onPressed: () => context.go(p.admin ? '/admin' : '/home'),
        ),
        title: const Text('Ачааны мэдээлэл'),
      ),
      body: p.failed || p.loading
          ? _LoadState(p)
          : c == null
          ? const Center(child: Text('Ачаа олдсонгүй.'))
          : SafeArea(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  CargoCard(c),
                  if (p.admin) ...[
                    OutlinedButton.icon(
                      onPressed: c.canWeigh && !p.saving
                          ? () => cargoDialog(context, ActionType.weight, c)
                          : null,
                      icon: const Icon(Icons.scale),
                      label: Text(
                        c.weightKg == null ? 'Жин бүртгэх' : 'Жин засах',
                      ),
                    ),
                    if (c.canWeigh && c.weightKg == null)
                      const Text('Тээвэрлэхийн өмнө жинг бүртгэнэ үү.'),
                    FilledButton(
                      onPressed: c.canAdvance && !p.saving
                          ? () => cargoDialog(context, ActionType.advance, c)
                          : null,
                      child: Text(
                        c.status.next == null
                            ? 'Олгосон'
                            : 'Дараах төлөвт шилжүүлэх: ${c.status.next!.label}',
                      ),
                    ),
                  ] else
                    Wrap(
                      spacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: c.canEdit && !p.saving
                              ? () => cargoDialog(context, ActionType.edit, c)
                              : null,
                          icon: const Icon(Icons.edit_outlined),
                          label: const Text('Ачаа засах'),
                        ),
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            foregroundColor: Theme.of(context)
                                .colorScheme
                                .error,
                          ),
                          onPressed: c.canDelete && !p.saving
                              ? () => cargoDialog(context, ActionType.delete, c)
                              : null,
                          icon: const Icon(Icons.delete_outline),
                          label: const Text('Устгах'),
                        ),
                      ],
                    ),
                  const SizedBox(height: 24),
                  Text(
                    'Төлөвийн түүх',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  _Timeline(c, key: ObjectKey(c)),
                ],
              ),
            ),
    );
  }
}

class _Timeline extends StatefulWidget {
  final Cargo cargo;
  const _Timeline(this.cargo, {super.key});
  @override
  State<_Timeline> createState() => _TimelineState();
}

class _TimelineState extends State<_Timeline> {
  late var entries = context.read<CargoProvider>().history(widget.cargo);
  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: entries,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return TextButton(
          onPressed: () => setState(
            () => entries = context.read<CargoProvider>().history(widget.cargo),
          ),
          child: const Text('Түүхийг дахин ачаалах'),
        );
      }
      final rows = snapshot.data;
      if (rows == null) return const LinearProgressIndicator();
      if (rows.isEmpty) return const Text('Түүх байхгүй байна.');
      return Column(
        children: [
          for (final e in rows)
            IntrinsicHeight(
              child: Row(
                children: [
                  Column(
                    children: [
                      Icon(Icons.check_circle, color: _color(e.status)),
                      if (e != rows.last)
                        const Expanded(child: VerticalDivider(thickness: 2)),
                    ],
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(e.status.label),
                          Text(
                            e.changedAt.toLocal().toString().substring(0, 16),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      );
    },
  );
}
