import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../auth/presentation/auth_providers.dart';
import '../../../auth/presentation/widgets/account_link_dialog.dart';
import '../providers/settings_providers.dart';

/// Halaman Pengaturan: tema terang/gelap, bahasa, akun, dan tentang aplikasi.
class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final settingsNotifier = ref.read(settingsProvider.notifier);
    final authAsync = ref.watch(authControllerProvider);
    final isDemo = ref.watch(isMockBackendProvider);
    final user = authAsync.asData?.value;

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const _SectionTitle(title: 'Tampilan & Bahasa'),
          Card(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Tema Aplikasi',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<ThemeMode>(
                          segments: const [
                            ButtonSegment(
                              value: ThemeMode.system,
                              label: Text('Sistem'),
                              icon: Icon(Icons.brightness_auto_outlined),
                            ),
                            ButtonSegment(
                              value: ThemeMode.light,
                              label: Text('Terang'),
                              icon: Icon(Icons.light_mode_outlined),
                            ),
                            ButtonSegment(
                              value: ThemeMode.dark,
                              label: Text('Gelap'),
                              icon: Icon(Icons.dark_mode_outlined),
                            ),
                          ],
                          selected: {settings.themeMode},
                          onSelectionChanged: (set) {
                            if (set.isNotEmpty) {
                              settingsNotifier.setThemeMode(set.first);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                const ListTile(
                  leading: Icon(Icons.language_rounded),
                  title: Text('Bahasa Antarmuka'),
                  subtitle: Text('Bahasa Indonesia (Default)'),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.notifications_active_outlined),
                  title: const Text('Notifikasi Banjir Berat Sekitar'),
                  subtitle: const Text(
                    'Terima peringatan bila ada laporan banjir berat di area Anda',
                  ),
                  value: settings.alertsEnabled,
                  onChanged: (enabled) async {
                    try {
                      await settingsNotifier.toggleFloodAlerts(enabled);
                    } catch (e) {
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(mapToAppFailure(e).message)),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const _SectionTitle(title: 'Akun Warga'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.person_outline_rounded),
                  title: Text(user?.label ?? 'Belum terhubung'),
                  subtitle: Text(
                    user == null
                        ? 'Menyiapkan sesi...'
                        : user.isAnonymous
                        ? 'Mode anonim (tautkan email agar riwayat tersimpan lintas perangkat)'
                        : (user.email ?? 'Terverifikasi'),
                  ),
                ),
                const Divider(height: 1),
                if (user == null || user.isAnonymous)
                  ListTile(
                    leading: const Icon(Icons.link_rounded),
                    title: const Text('Tautkan atau Masuk Email'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => AccountAuthDialog.show(
                      context,
                      isLinking: user?.isAnonymous ?? false,
                    ),
                  )
                else
                  ListTile(
                    leading: Icon(
                      Icons.logout_rounded,
                      color: Theme.of(context).colorScheme.error,
                    ),
                    title: const Text('Keluar & Kembali ke Mode Anonim'),
                    onTap: () => ref
                        .read(authControllerProvider.notifier)
                        .signOutAndUseAnonymous(),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const _SectionTitle(title: 'Tentang Aplikasi'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.cloud_done_outlined),
                  title: const Text('Sumber Data'),
                  subtitle: Text(
                    isDemo
                        ? 'Mode Demo Lokal (data contoh di perangkat)'
                        : AppConfig.useFirebaseStorage
                        ? 'Firebase Auth, Firestore & Storage'
                        : 'Firebase Auth & Cloud Firestore (Gratis / Spark)',
                  ),
                ),
                const Divider(height: 1),
                const ListTile(
                  leading: Icon(Icons.info_outline_rounded),
                  title: Text('${AppConfig.appName} v${AppConfig.appVersion}'),
                  subtitle: Text(
                    'Pemetaan banjir berbasis laporan warga. Peta menggunakan OpenStreetMap contributors. Selalu utamakan keselamatan dan ikuti arahan petugas setempat.',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w700,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  }
}
