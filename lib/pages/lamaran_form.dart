import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubits/lamaran_cubit.dart';
import '../cubits/lowongan_cubit.dart';
import '../models/lamaran.dart';
import '../models/upload_file.dart';
import '../utils/helpers.dart';

class LamaranForm extends StatefulWidget {
  final Lamaran? row;
  final Future<UploadFile?> Function() chooseCv;
  const LamaranForm({super.key, this.row, required this.chooseCv});
  @override
  State<LamaranForm> createState() => _LamaranFormState();
}

class _LamaranFormState extends State<LamaranForm> {
  final form = GlobalKey<FormState>();
  int? job;
  String description = '';
  UploadFile? cv;
  bool busy = false;
  @override
  void initState() {
    super.initState();
    job = widget.row?.lowonganId;
    description = widget.row?.deskripsiLamaran ?? '';
  }

  Future<void> pick() async {
    try {
      final picked = await widget.chooseCv();
      if (!mounted || picked == null) return;
      final problem = validateCv(picked.name, picked.bytes.length);
      if (problem != null) throw FormatException(problem);
      setState(() => cv = picked);
    } on FormatException catch (e) {
      showMessage(e.message, isError: true);
    } catch (_) {
      showMessage('Tidak bisa membaca file CV', isError: true);
    }
  }

  Future<void> submit() async {
    if (!form.currentState!.validate()) return;
    form.currentState!.save();
    setState(() => busy = true);
    final cubit = context.read<LamaranCubit>();
    final ok = await saveChange(
      context,
      () => cubit.save(widget.row?.id, job!, description, cv),
      widget.row == null
          ? 'Lamaran berhasil dikirim'
          : 'Lamaran berhasil diubah',
    );
    if (!mounted) return;
    setState(() => busy = false);
    if (ok) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final jobs = context.watch<LowonganCubit>().state.lowongan;
    final selected = jobs.any((item) => item.id == job) ? job : null;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.row == null ? 'Kirim lamaran' : 'Ubah lamaran'),
      ),
      body: Form(
        key: form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DropdownButtonFormField<int>(
              initialValue: selected,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Lowongan'),
              items: [
                for (final row in jobs)
                  DropdownMenuItem(
                    value: row.id,
                    child: Text(
                      '${row.posisi} · ${row.perusahaan}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (v) => setState(() => job = v),
              validator: (v) => v == null || !jobs.any((item) => item.id == v)
                  ? 'Pilih lowongan terlebih dahulu'
                  : null,
            ),
            TextFormField(
              initialValue: description,
              maxLines: 4,
              decoration: const InputDecoration(labelText: 'Deskripsi lamaran'),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Wajib diisi' : null,
              onSaved: (v) => description = v!.trim(),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: busy ? null : pick,
              icon: const Icon(Icons.attach_file),
              label: const Text('Pilih CV'),
            ),
            Text(
              cv?.name ??
                  widget.row?.namaCv ??
                  'PDF, DOC, atau DOCX (maksimal 2 MB)',
            ),
            const SizedBox(height: 16),
            if (busy) const LinearProgressIndicator(),
            FilledButton(
              onPressed: busy ? null : submit,
              child: Text(widget.row == null ? 'Kirim' : 'Simpan'),
            ),
          ],
        ),
      ),
    );
  }
}
