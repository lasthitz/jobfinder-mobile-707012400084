import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubits/lowongan_cubit.dart';
import '../models/lowongan.dart';
import '../utils/helpers.dart';

class LowonganForm extends StatefulWidget {
  final Lowongan? row;
  const LowonganForm({super.key, this.row});
  @override
  State<LowonganForm> createState() => _LowonganFormState();
}

class _LowonganFormState extends State<LowonganForm> {
  final form = GlobalKey<FormState>();
  late String posisi, perusahaan, lokasi, deskripsi, gaji;
  bool busy = false;
  @override
  void initState() {
    super.initState();
    final row = widget.row;
    posisi = row?.posisi ?? '';
    perusahaan = row?.perusahaan ?? '';
    lokasi = row?.lokasiKerja ?? '';
    deskripsi = row?.deskripsi ?? '';
    gaji = row?.gaji?.toString() ?? '';
  }

  Future<void> submit() async {
    if (!form.currentState!.validate()) return;
    form.currentState!.save();
    setState(() => busy = true);
    final cubit = context.read<LowonganCubit>();
    final ok = await saveChange(
      context,
      () => cubit.save(
        widget.row?.id,
        posisi,
        perusahaan,
        lokasi,
        deskripsi.isEmpty ? null : deskripsi,
        int.tryParse(gaji),
      ),
      'Lowongan disimpan',
    );
    if (!mounted) return;
    setState(() => busy = false);
    if (ok) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    String? requiredText(String? text) =>
        text == null || text.trim().isEmpty ? 'Wajib diisi' : null;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.row == null ? 'Tambah lowongan' : 'Ubah lowongan'),
      ),
      body: Form(
        key: form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              initialValue: posisi,
              decoration: const InputDecoration(labelText: 'Posisi'),
              validator: requiredText,
              onSaved: (v) => posisi = v!.trim(),
            ),
            TextFormField(
              initialValue: perusahaan,
              decoration: const InputDecoration(labelText: 'Perusahaan'),
              validator: requiredText,
              onSaved: (v) => perusahaan = v!.trim(),
            ),
            TextFormField(
              initialValue: lokasi,
              decoration: const InputDecoration(labelText: 'Lokasi kerja'),
              validator: requiredText,
              onSaved: (v) => lokasi = v!.trim(),
            ),
            TextFormField(
              initialValue: gaji,
              decoration: const InputDecoration(labelText: 'Gaji (Rp)'),
              keyboardType: TextInputType.number,
              validator: (v) =>
                  v != null &&
                      v.trim().isNotEmpty &&
                      int.tryParse(v.trim()) == null
                  ? 'Gaji harus berupa angka'
                  : null,
              onSaved: (v) => gaji = v!.trim(),
            ),
            TextFormField(
              initialValue: deskripsi,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Deskripsi'),
              onSaved: (v) => deskripsi = v!.trim(),
            ),
            const SizedBox(height: 16),
            if (busy) const LinearProgressIndicator(),
            FilledButton(
              onPressed: busy ? null : submit,
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }
}
