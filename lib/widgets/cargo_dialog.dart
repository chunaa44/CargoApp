import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/pricing.dart';
import '../models/cargo.dart';
import '../providers/cargo_provider.dart';

enum ActionType {
  create('Ачаа бүртгэх', 'Ачаа бүртгэлээ.'),
  edit('Ачаа засах', 'Ачааг шинэчиллээ.'),
  weight('Ачааны жин', 'Жинг хадгаллаа.'),
  advance('Төлөв солих', 'Төлөв шинэчлэгдлээ.'),
  delete('Ачаа устгах', 'Ачааг устгалаа.');

  const ActionType(this.title, this.message);
  final String title, message;
}

Future<void> cargoDialog(
  BuildContext context,
  ActionType action, [
  Cargo? c,
]) async {
  final p = context.read<CargoProvider>();
  final weight = action == ActionType.weight;
  final deleting = action == ActionType.delete;
  final advancing = action == ActionType.advance;
  var description = c?.description ?? '';
  var value = weight ? c?.weightKg?.toString() ?? '' : c?.trackingCode ?? '';
  double? kg() => double.tryParse(value.replaceAll(',', '.'));
  String? error;
  bool busy = false;
  final saved = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (dialog) => StatefulBuilder(
      builder: (ctx, update) {
        Future<void> submit() async {
          if (!weight &&
              !deleting &&
              !advancing &&
              description.trim().isEmpty) {
            update(() => error = 'Барааны тайлбар оруулна уу.');
            return;
          }
          update(() {
            busy = true;
            error = null;
          });
          try {
            await switch (action) {
              ActionType.create => p.register(value, description.trim()),
              ActionType.edit => p.edit(c!, value, description.trim()),
              ActionType.delete => p.delete(c!),
              ActionType.advance => p.advance(c!),
              ActionType.weight => p.weigh(c!, kg() ?? 0),
            };
            if (dialog.mounted) Navigator.pop(dialog, true);
            return;
          } on DuplicateCode {
            error = 'Энэ код бүртгэлтэй байна.';
          } on FormatException {
            error = '8–20 латин үсэг, цифр оруулна уу.';
          } on ArgumentError {
            error = 'Жин 0-ээс их, 1000 кг-аас хэтрэхгүй байна.';
          } catch (_) {
            error = 'Хадгалж чадсангүй. Дахин оролдоно уу.';
          }
          if (ctx.mounted) update(() => busy = false);
        }

        int? fee;
        if (weight && kg() != null) {
          try {
            fee = Pricing.calculate(kg()!);
          } on ArgumentError {
            fee = null;
          }
        }
        return PopScope(
          canPop: !busy,
          child: AlertDialog(
            scrollable: true,
            title: Text(action.title),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (deleting)
                  Text('${c!.trackingCode} ачаа болон түүхийг устгах уу?')
                else if (advancing)
                  Text(
                    '${c!.trackingCode} ачааг «${c.status.next!.label}» төлөвт шилжүүлэх үү?',
                  )
                else
                  TextFormField(
                    initialValue: value,
                    enabled: !busy,
                    autofocus: true,
                    keyboardType: weight
                        ? const TextInputType.numberWithOptions(decimal: true)
                        : TextInputType.text,
                    decoration: InputDecoration(
                      labelText: weight ? 'Жин (кг)' : 'Хяналтын код',
                    ),
                    onChanged: (v) => update(() {
                      value = v;
                      error = null;
                    }),
                  ),
                if (!weight && !deleting && !advancing) ...[
                  const SizedBox(height: 12),
                  TextFormField(
                    initialValue: description,
                    enabled: !busy,
                    decoration: const InputDecoration(
                      labelText: 'Барааны тайлбар',
                    ),
                    onChanged: (v) => description = v,
                  ),
                ],
                if (weight) Text('Төлбөр: ${fee ?? '—'} ₮'),
                if (error != null)
                  Text(
                    error!,
                    style: TextStyle(color: Theme.of(ctx).colorScheme.error),
                  ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: busy ? null : () => Navigator.pop(dialog),
                child: const Text('Болих'),
              ),
              FilledButton(
                onPressed: busy ? null : submit,
                child: Text(
                  deleting
                      ? 'Устгах'
                      : advancing
                      ? 'Шилжүүлэх'
                      : 'Хадгалах',
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
  if (saved == true && context.mounted) {
    if (deleting) context.go('/home');
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(action.message)));
  }
}
