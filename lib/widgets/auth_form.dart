import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/validators.dart';
import '../providers/auth_provider.dart';

class AuthForm extends StatefulWidget {
  final bool register;
  const AuthForm({super.key, required this.register});
  @override
  State<AuthForm> createState() => _AuthFormState();
}

class _AuthFormState extends State<AuthForm> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController();
  final phone = TextEditingController();
  final password = TextEditingController();
  bool hidden = true;

  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    password.dispose();
    super.dispose();
  }

  void submit() {
    final auth = context.read<AuthProvider>();
    if (auth.busy || !form.currentState!.validate()) return;
    if (widget.register) {
      auth.register(phone.text, password.text, name.text.trim());
    } else {
      auth.login(phone.text, password.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final theme = Theme.of(context);
    final register = widget.register;
    final title = register ? 'Бүртгүүлэх' : 'Нэвтрэх';
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Form(
                key: form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Icon(
                      Icons.inventory_2_outlined,
                      size: 52,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Ачаа хянах',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      register
                          ? 'Шинэ бүртгэл үүсгэх'
                          : 'Утасны дугаараараа нэвтэрнэ үү',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 32),
                    if (register) ...[
                      TextFormField(
                        controller: name,
                        enabled: !auth.busy,
                        decoration: const InputDecoration(labelText: 'Нэр'),
                        validator: (v) => (v ?? '').trim().isEmpty
                            ? 'Нэрээ оруулна уу.'
                            : null,
                      ),
                      const SizedBox(height: 12),
                    ],
                    TextFormField(
                      controller: phone,
                      enabled: !auth.busy,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Утасны дугаар',
                        prefixIcon: Icon(Icons.phone_outlined),
                      ),
                      validator: (v) => Validators.isPhone(v ?? '')
                          ? null
                          : '6–9 цифрээр эхэлсэн 8 оронтой дугаар оруулна уу.',
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: password,
                      enabled: !auth.busy,
                      obscureText: hidden,
                      autocorrect: false,
                      enableSuggestions: false,
                      onFieldSubmitted: (_) => submit(),
                      decoration: InputDecoration(
                        labelText: 'Нууц үг',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          tooltip: hidden ? 'Нууц үг харах' : 'Нууц үг нуух',
                          onPressed: () => setState(() => hidden = !hidden),
                          icon: Icon(
                            hidden
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                        ),
                      ),
                      validator: (v) => Validators.isPassword(v ?? '')
                          ? null
                          : 'Доод тал нь 6 тэмдэгт оруулна уу.',
                    ),
                    if (auth.error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: Text(
                          auth.error!,
                          style: TextStyle(color: theme.colorScheme.error),
                        ),
                      ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: auth.busy ? null : submit,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: auth.busy
                            ? const SizedBox.square(
                                dimension: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(title),
                      ),
                    ),
                    TextButton(
                      onPressed: auth.busy
                          ? null
                          : () {
                              auth.clearError();
                              context.go(register ? '/login' : '/register');
                            },
                      child: Text(
                        register
                            ? 'Бүртгэлтэй бол нэвтрэх'
                            : 'Шинээр бүртгүүлэх',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
