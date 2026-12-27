import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubits/auth_cubit.dart';
import '../cubits/connectivity_cubit.dart';
import '../services/api_service.dart';

final messengerKey = GlobalKey<ScaffoldMessengerState>();
const offlineChange = 'Perubahan hanya dapat dilakukan saat online';

void showMessage(String text, {bool isError = false}) {
  messengerKey.currentState
    ?..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: isError ? Colors.red : Colors.green,
      ),
    );
}

void reportLoad(BuildContext context, int? code, String? error) {
  if (code != null) context.read<ConnectivityCubit>().updateFromStatus(code);
  if (code == 401) {
    context.read<AuthCubit>().expire();
  } else if (error != null) {
    showMessage(error, isError: true);
  }
}

bool canChange(BuildContext context) {
  if (context.read<ConnectivityCubit>().state) return true;
  showMessage(offlineChange, isError: true);
  return false;
}

Future<bool> saveChange(
  BuildContext context,
  Future<void> Function() action,
  String success,
) async {
  if (!canChange(context)) return false;
  try {
    await action();
    if (context.mounted) showMessage(success);
    return true;
  } on ApiException catch (e) {
    if (context.mounted) {
      reportLoad(
        context,
        e.statusCode,
        e.statusCode == 0 ? offlineChange : e.message,
      );
    }
    return false;
  }
}

Future<bool> confirmDelete(BuildContext context, String item) async {
  return await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Hapus $item?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Hapus'),
            ),
          ],
        ),
      ) ??
      false;
}

String rupiah(int? value) {
  if (value == null) return 'Gaji belum dicantumkan';
  final amount = value.toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => '.',
  );
  return 'Rp $amount';
}

String syncTime(String? value) {
  final date = DateTime.tryParse(value ?? '')?.toLocal();
  if (date == null) return 'belum pernah';
  final time = date.toString().substring(11, 16);
  return '${date.day}/${date.month}/${date.year} $time';
}
