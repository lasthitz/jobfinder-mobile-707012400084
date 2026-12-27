import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/api_config.dart';
import '../cubits/lamaran_cubit.dart';
import '../models/lamaran.dart';
import '../models/upload_file.dart';
import '../models/user.dart';
import '../utils/helpers.dart';
import 'lamaran_form.dart';

class LamaranPage extends StatefulWidget {
  final User user;
  final Future<void> Function() refresh;
  final Future<UploadFile?> Function() chooseCv;
  const LamaranPage({
    super.key,
    required this.user,
    required this.refresh,
    required this.chooseCv,
  });
  @override
  State<LamaranPage> createState() => _LamaranPageState();
}

class _LamaranPageState extends State<LamaranPage> {
  bool deleting = false;
  void form([Lamaran? row]) {
    if (!canChange(context)) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => LamaranForm(row: row, chooseCv: widget.chooseCv),
      ),
    );
  }

  Future<void> remove(Lamaran row) async {
    if (!canChange(context) ||
        !await confirmDelete(context, 'lamaran ini') ||
        !mounted) {
      return;
    }
    setState(() => deleting = true);
    final cubit = context.read<LamaranCubit>();
    await saveChange(context, () => cubit.remove(row.id), 'Lamaran dihapus');
    if (mounted) setState(() => deleting = false);
  }

  Future<void> openCv(String url) async {
    try {
      final uri = Uri.parse(ApiConfig.baseUrl).resolve(url);
      if ((uri.scheme == 'https' || uri.scheme == 'http') &&
          await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        return;
      }
    } catch (_) {
      showMessage('Tidak bisa membuka CV', isError: true);
      return;
    }
    showMessage('Tidak bisa membuka CV', isError: true);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<LamaranCubit>().state;
    final admin = widget.user.role == 'admin';
    return RefreshIndicator(
      onRefresh: widget.refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            admin ? 'Semua lamaran' : 'Lamaran saya',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          if (widget.user.role == 'pelamar')
            FilledButton.icon(
              onPressed: form,
              icon: const Icon(Icons.add),
              label: const Text('Tambah lamaran'),
            ),
          if (state.errorText != null) ...[
            Text(state.errorText!),
            OutlinedButton(
              onPressed: widget.refresh,
              child: const Text('Coba Lagi'),
            ),
          ],
          if (state.lamaran.isEmpty &&
              !state.isLoading &&
              state.errorText == null)
            const Text('Belum ada lamaran'),
          for (final row in state.lamaran)
            Card(
              child: Column(
                children: [
                  ListTile(
                    title: Text(
                      row.lowongan?.posisi ?? 'Lowongan #${row.lowonganId}',
                    ),
                    subtitle: Text(
                      [
                        if (admin) row.user?.name ?? 'Pelamar #${row.userId}',
                        if (row.lowongan != null) row.lowongan!.perusahaan,
                        row.deskripsiLamaran,
                        if (row.namaCv != null) row.namaCv!,
                        if (row.createdAt.isNotEmpty) row.createdAt,
                      ].join('\n'),
                    ),
                  ),
                  OverflowBar(
                    children: [
                      if (row.cvUrl?.isNotEmpty == true)
                        TextButton(
                          onPressed: () => openCv(row.cvUrl!),
                          child: const Text('Lihat CV'),
                        ),
                      if (!admin && row.userId == widget.user.id)
                        TextButton(
                          onPressed: () => form(row),
                          child: const Text('Ubah'),
                        ),
                      if (admin || row.userId == widget.user.id)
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
