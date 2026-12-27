import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'cubits/auth_cubit.dart';
import 'cubits/auth_state.dart';
import 'cubits/connectivity_cubit.dart';
import 'cubits/lamaran_cubit.dart';
import 'cubits/lamaran_state.dart';
import 'cubits/lowongan_cubit.dart';
import 'cubits/lowongan_state.dart';
import 'cubits/theme_cubit.dart';
import 'models/upload_file.dart';
import 'pages/auth_page.dart';
import 'pages/home_page.dart';
import 'services/api_service.dart';
import 'utils/helpers.dart';

class MyApp extends StatelessWidget {
  final ApiService api;
  final ThemeMode initialTheme;
  final Stream<bool>? network;
  final Future<UploadFile?> Function() chooseCv;
  const MyApp({
    super.key,
    required this.api,
    required this.chooseCv,
    this.network,
    this.initialTheme = ThemeMode.light,
  });

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => AuthCubit(api)..checkLogin()),
        BlocProvider(create: (_) => ThemeCubit(api.db, initialTheme)),
        BlocProvider(
          create: (_) {
            final connection = ConnectivityCubit();
            if (network != null) connection.monitor(network!);
            return connection;
          },
        ),
      ],
      child: BlocListener<AuthCubit, AuthState>(
        listener: (context, state) {
          if (state.message != null) {
            showMessage(state.message!, isError: state.isError);
          }
        },
        child: BlocBuilder<AuthCubit, AuthState>(
          builder: (context, auth) {
            final user = auth.user;
            final app = MaterialApp(
              title: 'JobFinder',
              debugShowCheckedModeBanner: false,
              scaffoldMessengerKey: messengerKey,
              theme: ThemeData(
                colorSchemeSeed: Colors.teal,
                useMaterial3: true,
              ),
              darkTheme: ThemeData(
                colorSchemeSeed: Colors.teal,
                brightness: Brightness.dark,
                useMaterial3: true,
              ),
              themeMode: context.watch<ThemeCubit>().state,
              home: auth.isChecking || (auth.isLoading && user != null)
                  ? const Scaffold(
                      body: Center(child: CircularProgressIndicator()),
                    )
                  : user == null
                  ? const AuthPage()
                  : HomePage(chooseCv: chooseCv),
            );
            if (user == null || auth.isLoading) return app;
            return MultiBlocProvider(
              key: ValueKey((user.id, user.role)),
              providers: [
                BlocProvider(create: (_) => LowonganCubit(api)),
                BlocProvider(create: (_) => LamaranCubit(api, user)),
              ],
              child: MultiBlocListener(
                listeners: [
                  BlocListener<LowonganCubit, LowonganState>(
                    listener: (context, state) {
                      reportLoad(context, state.statusCode, state.errorText);
                    },
                  ),
                  BlocListener<LamaranCubit, LamaranState>(
                    listener: (context, state) {
                      reportLoad(context, state.statusCode, state.errorText);
                    },
                  ),
                ],
                child: app,
              ),
            );
          },
        ),
      ),
    );
  }
}
