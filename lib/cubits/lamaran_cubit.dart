import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/lamaran.dart';
import '../models/upload_file.dart';
import '../models/user.dart';
import '../services/api_service.dart';
import 'lamaran_state.dart';

class LamaranCubit extends Cubit<LamaranState> {
  final ApiService api;
  final User user;
  int _revision = 0;
  LamaranCubit(this.api, this.user) : super(const LamaranState());

  Future<void> loadLamaran({bool hasNetwork = true}) async {
    final revision = ++_revision;
    final cached = await api.db.getLamaran();
    final lastSync = await api.db.getSetting('last_sync_lamaran');
    if (isClosed || revision != _revision) return;
    emit(
      LamaranState(
        lamaran: _visible(cached),
        lastSync: lastSync,
        isLoading: hasNetwork,
      ),
    );
    if (!hasNetwork) return;
    try {
      final rows = _visible(await api.getLamaran());
      if (isClosed || revision != _revision) return;
      final sync = DateTime.now().toIso8601String();
      await api.db.replaceLamaran(rows, sessionUserId: user.id, syncedAt: sync);
      if (!isClosed && revision == _revision) {
        emit(LamaranState(lamaran: rows, lastSync: sync, statusCode: 200));
      }
    } on ApiException catch (e) {
      if (!isClosed && revision == _revision) {
        emit(
          LamaranState(
            lamaran: state.lamaran,
            lastSync: lastSync,
            errorText: e.message,
            statusCode: e.statusCode,
          ),
        );
      }
    }
  }

  List<Lamaran> _visible(List<Lamaran> rows) => user.role == 'admin'
      ? rows
      : rows.where((row) => row.userId == user.id).toList();

  Future<void> save(
    int? id,
    int lowonganId,
    String description,
    UploadFile? cv,
  ) async {
    if (cv != null) {
      final message = validateCv(cv.name, cv.bytes.length);
      if (message != null) throw ApiException(message, 422);
    }
    final row = id == null
        ? await api.createLamaran(lowonganId, description, cv: cv)
        : await api.updateLamaran(id, lowonganId, description, cv: cv);
    if (isClosed) return;
    await api.db.saveLamaran(row, sessionUserId: user.id);
    if (!isClosed) await loadLamaran();
  }

  Future<void> remove(int id) async {
    await api.deleteLamaran(id);
    if (isClosed) return;
    await api.db.deleteLamaran(id);
    if (!isClosed) await loadLamaran();
  }
}
