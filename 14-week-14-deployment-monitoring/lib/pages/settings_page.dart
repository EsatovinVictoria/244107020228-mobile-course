import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/monitoring_service.dart';
import '../data/prefs.dart';

final monitoringServiceProvider = Provider<MonitoringReporter>(
  (ref) => MonitoringService.instance,
);

final prefsRepositoryProvider = Provider((ref) => PrefsRepository());

final darkModeProvider = AsyncNotifierProvider<DarkModeNotifier, bool>(
  DarkModeNotifier.new,
);

final lastOpenedProvider = FutureProvider<String?>((ref) {
  return ref.watch(prefsRepositoryProvider).getLastOpened();
});

class DarkModeNotifier extends AsyncNotifier<bool> {
  @override
  Future<bool> build() => ref.watch(prefsRepositoryProvider).getDarkMode();

  Future<void> toggle() async {
    final next = !(state.value ?? false);

    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      await ref.read(prefsRepositoryProvider).setDarkMode(next);
      return next;
    });
  }
}

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final darkMode = ref.watch(darkModeProvider);
    final lastOpened = ref.watch(lastOpenedProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        children: [
          SwitchListTile(
            title: const Text('Mode Gelap'),
            subtitle: const Text('Aktifkan tema gelap aplikasi'),
            value: darkMode.value ?? false,
            onChanged: darkMode.isLoading
                ? null
                : (_) {
                    ref.read(darkModeProvider.notifier).toggle();
                  },
          ),
          ListTile(
            title: const Text('Terakhir Dibuka'),
            subtitle: lastOpened.when(
              loading: () => const Text('Memuat...'),
              error: (error, _) => Text('Error: $error'),
              data: (value) => Text(value ?? 'Belum ada data'),
            ),
          ),
          const Divider(),
          const ListTile(
            title: Text('Beta Telemetry & Monitoring'),
            subtitle: Text('Versi kandidat beta 1.2.0+3 (non-sensitif)'),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: FilledButton.icon(
              key: const Key('send_analytics_event_button'),
              onPressed: () async {
                final monitoring = ref.read(monitoringServiceProvider);
                await monitoring.logBetaFeedbackSent('settings');
                if (context.mounted) {
                  ScaffoldMessenger.of(context)
                    ..clearSnackBars()
                    ..showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Event Analytics beta_feedback_sent telah dikirim.',
                        ),
                      ),
                    );
                }
              },
              icon: const Icon(Icons.analytics_outlined),
              label: const Text('Kirim Event Analytics Uji'),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: OutlinedButton.icon(
              key: const Key('send_crashlytics_nonfatal_button'),
              onPressed: () async {
                final monitoring = ref.read(monitoringServiceProvider);
                await monitoring.recordNonFatalError(
                  StateError('Non-fatal beta verification error'),
                  StackTrace.current,
                  reason: 'Verifikasi Crashlytics beta 1.2.0+3',
                );
                if (context.mounted) {
                  ScaffoldMessenger.of(context)
                    ..clearSnackBars()
                    ..showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Laporan non-fatal Crashlytics telah dikirim.',
                        ),
                      ),
                    );
                }
              },
              icon: const Icon(Icons.bug_report_outlined),
              label: const Text('Kirim Non-Fatal Error Uji'),
            ),
          ),
        ],
      ),
    );
  }
}
