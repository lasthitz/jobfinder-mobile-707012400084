import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/lowongan.dart';

import '../services/api_service.dart';
import 'lowongan_state.dart';

class LowonganCubit extends Cubit<LowonganState> {
  final ApiService api;

  int _revision = 0;
  LowonganCubit(this.api) : super(const LowonganState());

  Future<void> loadLowongan({bool hasNetwork = true}) async {
    final revision = ++_revision;
    final cached = await api.db.getLowongan();
    final lastSync = await api.db.getSetting('last_sync_lowongan');
    if (isClosed || revision != _revision) return;
    emit(
      LowonganState(
        lowongan: cached,
        lastSync: lastSync,
        isLoading: hasNetwork,
      ),
    );
    if (!hasNetwork) return;
    try {
      final rows = await api.getLowongan();
      if (isClosed || revision != _revision) return;
      final sync = DateTime.now().toIso8601String();
      await api.db.replaceLowongan(rows, syncedAt: sync);
      if (!isClosed && revision == _revision) {
        emit(LowonganState(lowongan: rows, lastSync: sync, statusCode: 200));
      }
    } on ApiException catch (e) {
      if (!isClosed && revision == _revision) {
        emit(
          LowonganState(
            lowongan: state.lowongan,
            lastSync: lastSync,
            errorText: e.message,
            statusCode: e.statusCode,
          ),
        );
      }
    }
  }

  Future<Lowongan> detail(Lowongan row, bool online) async {
    if (!online) return row;
    try {
      return await api.getLowonganDetail(row.id);
    } on ApiException catch (e) {
      if (e.statusCode == 0) return row;
      rethrow;
    }
  }

  Future<void> save(
    int? id,
    String posisi,
    String perusahaan,
    String lokasi,
    String? deskripsi,
    int? gaji,
  ) async {
    final row = id == null
        ? await api.createLowongan(
            posisi,
            perusahaan,
            lokasi,
            deskripsi: deskripsi,
            gaji: gaji,
          )
        : await api.updateLowongan(
            id,
            posisi,
            perusahaan,
            lokasi,
            deskripsi: deskripsi,
            gaji: gaji,
          );
    if (isClosed) return;
    await api.db.saveLowongan(row);
    if (!isClosed) await loadLowongan();
  }

  Future<void> remove(int id) async {
    await api.deleteLowongan(id);
    if (isClosed) return;
    await api.db.deleteLowongan(id);
    if (!isClosed) await loadLowongan();
  }
}
