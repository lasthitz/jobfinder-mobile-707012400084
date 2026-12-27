import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubits/auth_cubit.dart';
import '../cubits/connectivity_cubit.dart';
import '../cubits/lamaran_cubit.dart';
import '../cubits/lowongan_cubit.dart';
import '../cubits/theme_cubit.dart';
import '../models/upload_file.dart';
import '../utils/helpers.dart';
import 'lamaran_page.dart';
import 'lowongan_page.dart';

class HomePage extends StatefulWidget {
  final Future<UploadFile?> Function() chooseCv;
  const HomePage({super.key, required this.chooseCv});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int tab = 0;
  late ConnectivityCubit connection;
  @override
  void initState() {
    super.initState();
    connection = context.read<ConnectivityCubit>();
    connection.onReconnect = refresh;
    refresh();
  }

  @override
  void dispose() {
    connection.onReconnect = null;
    super.dispose();
  }

  Future<void> refresh() async {
    final online = connection.hasNetwork;
    await Future.wait([
      context.read<LowonganCubit>().loadLowongan(hasNetwork: online),
      context.read<LamaranCubit>().loadLamaran(hasNetwork: online),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthCubit>().state.user!;
    final jobs = context.watch<LowonganCubit>().state;
    final applications = context.watch<LamaranCubit>().state;
    final online = context.watch<ConnectivityCubit>().state;
    final theme = context.watch<ThemeCubit>();
    final admin = user.role == 'admin';
    final pages = [
      ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Text('Dashboard', style: Theme.of(context).textTheme.headlineMedium),
          Text('Halo, ${user.name}'),
          const SizedBox(height: 16),
          if (admin) ...[
            Card(
              child: ListTile(
                leading: const Icon(Icons.work_outline),
                title: const Text('Jumlah lowongan'),
                trailing: Text('${jobs.lowongan.length}'),
                onTap: () => setState(() => tab = 1),
              ),
            ),
            Card(
              child: ListTile(
                leading: const Icon(Icons.description_outlined),
                title: const Text('Jumlah lamaran'),
                trailing: Text('${applications.lamaran.length}'),
                onTap: () => setState(() => tab = 2),
              ),
            ),
          ] else ...[
            Text('Lamaran saya', style: Theme.of(context).textTheme.titleLarge),
            if (applications.lamaran.isEmpty &&
                !applications.isLoading &&
                applications.errorText == null)
              const ListTile(title: Text('Belum ada lamaran')),
            for (final row in applications.lamaran)
              Card(
                child: ListTile(
                  title: Text(
                    row.lowongan?.posisi ?? 'Lowongan #${row.lowonganId}',
                  ),
                  subtitle: Text(row.deskripsiLamaran),
                  onTap: () => setState(() => tab = 2),
                ),
              ),
          ],
          if (jobs.errorText != null || applications.errorText != null) ...[
            Text(applications.errorText ?? jobs.errorText!),
            OutlinedButton(onPressed: refresh, child: const Text('Coba Lagi')),
          ],
        ],
      ),
      LowonganPage(admin: admin, refresh: refresh),
      LamaranPage(user: user, chooseCv: widget.chooseCv, refresh: refresh),
      ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Profil', style: Theme.of(context).textTheme.headlineMedium),
          ListTile(
            title: Text(user.name),
            subtitle: Text(user.email),
            leading: const Icon(Icons.person_outline),
          ),
          ListTile(title: const Text('Peran'), subtitle: Text(user.role)),
          OutlinedButton.icon(
            onPressed: context.read<AuthCubit>().logout,
            icon: const Icon(Icons.logout),
            label: const Text('Logout'),
          ),
        ],
      ),
    ];
    final status = tab == 2 ? applications.lastSync : jobs.lastSync;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 76,
        title: const Text(
          'JobFinder – Portal Lowongan Kerja Kabupaten Bandung',
          maxLines: 3,
          style: TextStyle(fontSize: 17),
        ),
        actions: [
          IconButton(
            tooltip: theme.isDark ? 'Mode terang' : 'Mode gelap',
            onPressed: theme.toggleTheme,
            icon: Icon(theme.isDark ? Icons.light_mode : Icons.dark_mode),
          ),
        ],
      ),
      body: Column(
        children: [
          ListTile(
            dense: true,
            leading: Icon(online ? Icons.wifi : Icons.wifi_off),
            title: Text(
              online ? 'Online' : 'Mode Offline – menampilkan data tersimpan',
            ),
            subtitle: Text('Sinkron terakhir: ${syncTime(status)}'),
          ),
          if (jobs.isLoading || applications.isLoading)
            const LinearProgressIndicator(),
          Expanded(
            child: tab == 0
                ? RefreshIndicator(onRefresh: refresh, child: pages[tab])
                : pages[tab],
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.work_outline),
            label: 'Lowongan',
          ),
          NavigationDestination(
            icon: Icon(Icons.description_outlined),
            label: 'Lamaran',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}
