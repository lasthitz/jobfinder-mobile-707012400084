import '../models/lowongan.dart';

class LowonganState {
  final List<Lowongan> lowongan;
  final bool isLoading;
  final String? lastSync;
  final String? errorText;
  final int? statusCode;
  const LowonganState({
    this.lowongan = const [],
    this.isLoading = false,
    this.lastSync,
    this.errorText,
    this.statusCode,
  });
}
