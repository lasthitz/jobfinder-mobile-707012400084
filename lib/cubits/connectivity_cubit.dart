import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

class ConnectivityCubit extends Cubit<bool> {
  ConnectivityCubit() : super(true);
  StreamSubscription<bool>? _subscription;
  Future<void> Function()? onReconnect;
  bool hasNetwork = true;
  void monitor(Stream<bool> changes) {
    _subscription = changes.distinct().listen((available) {
      final restored = !hasNetwork && available;
      hasNetwork = available;
      emit(available);
      if (restored) onReconnect?.call();
    });
  }

  void updateFromStatus(int code) => emit(hasNetwork && code != 0);
  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
