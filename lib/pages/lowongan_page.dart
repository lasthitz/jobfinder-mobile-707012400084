import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubits/connectivity_cubit.dart';
import '../cubits/lowongan_cubit.dart';
import '../models/lowongan.dart';
import '../services/api_service.dart';
import '../utils/helpers.dart';
import 'lowongan_form.dart';

class LowonganPage extends StatefulWidget {
  final bool admin;
  final Future<void> Function() refresh;
  const LowonganPage({super.key, required this.admin, required this.refresh});
  @override
  State<LowonganPage> createState() => _LowonganPageState();
}

class _LowonganPageState extends State<LowonganPage> {
  String query = '';
  bool deleting = false;

  void form([Lowongan? row]) {
    if (!canChange(context)) return;
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => LowonganForm(row: row)),
    );
  }

  Future<void> remove(Lowongan row) async {
    if (!canChange(context) ||
        !await confirmDelete(context, row.posisi) ||
        !mounted) {
      return;
    }
    setState(() => deleting = true);
    final cubit = context.read<LowonganCubit>();
    final ok = await saveChange(
      context,
      () => cubit.remove(row.id),
      'Lowongan dihapus',
    );
    if (ok && mounted) await widget.refresh();
    if (mounted) setState(() => deleting = false);
  }

  Future<void> detail(Lowongan row) async {
    try {
      final item = await context.read<LowonganCubit>().detail(
        row,
        context.read<ConnectivityCubit>().state,
      );
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => Scaffold(
            appBar: AppBar(title: const Text('Detail lowongan')),
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  item.posisi,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                Text(item.perusahaan),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.location_on_outlined),
                  title: Text(item.lokasiKerja),
                ),
                ListTile(
                  leading: const Icon(Icons.payments_outlined),
                  title: Text(rupiah(item.gaji)),
                ),
                ListTile(
                  title: const Text('Deskripsi'),
                  subtitle: Text(item.deskripsi ?? 'Belum dicantumkan'),
                ),
                ListTile(
                  title: const Text('Tanggal publikasi'),
                  subtitle: Text(item.createdAt),
                ),
              ],
            ),
          ),
        ),
      );
    } on ApiException catch (e) {
      if (mounted) reportLoad(context, e.statusCode, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<LowonganCubit>().state;
    final rows = state.lowongan.where(
      (r) => [
        r.posisi,
        r.perusahaan,
        r.lokasiKerja,
      ].any((s) => s.toLowerCase().contains(query)),
    );
    return RefreshIndicator(
      onRefresh: widget.refresh,
      child: ListView(
        padding: const EdgeInsets.all(16),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          Text(
            'Lowongan kerja',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          TextField(
            decoration: const InputDecoration(
              labelText: 'Cari lowongan',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (s) => setState(() => query = s.trim().toLowerCase()),
          ),
          if (widget.admin)
            FilledButton.icon(
              onPressed: form,
              icon: const Icon(Icons.add),
              label: const Text('Tambah lowongan'),
            ),
          if (state.errorText != null) ...[
            Text(state.errorText!),
            OutlinedButton(
              onPressed: widget.refresh,
              child: const Text('Coba Lagi'),
            ),
          ],
          if (rows.isEmpty && !state.isLoading && state.errorText == null)
            Text(
              query.isEmpty ? 'Belum ada lowongan' : 'Lowongan tidak ditemukan',
            ),
          for (final row in rows)
            Card(
              child: Column(
                children: [
                  ListTile(
                    onTap: () => detail(row),
                    title: Text(row.posisi),
                    subtitle: Text(
                      '${row.perusahaan}\n${row.lokasiKerja}\n${rupiah(row.gaji)}',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                  ),
                  if (widget.admin)
                    OverflowBar(
                      children: [
                        TextButton(
                          onPressed: () => form(row),
                          child: const Text('Ubah'),
                        ),
                        TextButton(
                          onPressed: deleting ? null : () => remove(row),
                          child: const Text('Hapus'),
                        ),
                      ],
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
