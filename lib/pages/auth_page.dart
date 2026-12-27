import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubits/auth_cubit.dart';

class AuthPage extends StatefulWidget {
  const AuthPage({super.key});
  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  final confirmation = TextEditingController();
  bool registering = false;

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    password.dispose();
    confirmation.dispose();
    super.dispose();
  }

  void switchMode() {
    form.currentState?.reset();
    password.clear();
    confirmation.clear();
    setState(() => registering = !registering);
  }

  Future<void> submit() async {
    if (!form.currentState!.validate()) return;
    final auth = context.read<AuthCubit>();
    if (registering) {
      final success = await auth.register(
        name.text.trim(),
        email.text.trim(),
        password.text,
        confirmation.text,
      );
      if (success && mounted) switchMode();
    } else {
      await auth.login(email.text.trim(), password.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AuthCubit>().state;
    final title = registering ? 'Daftar akun pelamar' : 'Masuk ke JobFinder';
    String? requiredText(String? value) =>
        value == null || value.trim().isEmpty ? 'Wajib diisi' : null;
    return Scaffold(
      appBar: AppBar(title: const Text('JobFinder')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Form(
              key: form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(title, style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 16),
                  if (registering)
                    TextFormField(
                      controller: name,
                      decoration: const InputDecoration(labelText: 'Nama'),
                      validator: requiredText,
                    ),
                  TextFormField(
                    controller: email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'Email'),
                    validator: requiredText,
                  ),
                  TextFormField(
                    controller: password,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'Password'),
                    validator: requiredText,
                  ),
                  if (registering)
                    TextFormField(
                      controller: confirmation,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Konfirmasi password',
                      ),
                      validator: (v) => v == password.text
                          ? null
                          : 'Konfirmasi password berbeda',
                    ),
                  const SizedBox(height: 24),
                  if (state.isLoading) const LinearProgressIndicator(),
                  if (state.statusCode == 0)
                    const Text('Gagal terhubung ke server'),
                  FilledButton(
                    onPressed: state.isLoading ? null : submit,
                    child: Text(
                      state.statusCode == 0
                          ? 'Coba Lagi'
                          : registering
                          ? 'Daftar'
                          : 'Masuk',
                    ),
                  ),
                  TextButton(
                    onPressed: state.isLoading ? null : switchMode,
                    child: Text(
                      registering ? 'Kembali ke login' : 'Daftar akun pelamar',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
