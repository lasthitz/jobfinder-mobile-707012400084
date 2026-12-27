import '../models/lamaran.dart';

class LamaranState {
  final List<Lamaran> lamaran;
  final bool isLoading;
  final String? lastSync;
  final String? errorText;
  final int? statusCode;
  const LamaranState({
    this.lamaran = const [],
    this.isLoading = false,
    this.lastSync,
    this.errorText,
    this.statusCode,
  });
}
