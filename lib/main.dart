import 'package:flutter/material.dart';

import 'app.dart';
import 'cubits/theme_cubit.dart';
import 'services/api_service.dart';
import 'services/device_services.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final api = ApiService();
  final theme = await ThemeCubit.loadSavedTheme(api.db);
  runApp(
    MyApp(
      api: api,
      initialTheme: theme,
      network: networkChanges(),
      chooseCv: pickCv,
    ),
  );
}
