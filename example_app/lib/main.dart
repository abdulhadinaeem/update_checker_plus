import 'package:flutter/material.dart';
import 'package:update_checker_plus/update_checker_plus.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Entry point
// ─────────────────────────────────────────────────────────────────────────────

void main() {
  // Configure once — all subsequent check() calls use this.
  UpdateChecker.configure(
    const UpdateConfig(
      // Replace with your real IDs when testing against live stores.
      androidPackageName: 'com.kegel.training.men.health.exercise',
      iosAppId: '6749843035',
      debugMode: true, // prints internal logs to console
      checkInterval: Duration.zero, // always check (good for demo)
    ),
  );

  runApp(const DemoApp());
}

// ─────────────────────────────────────────────────────────────────────────────
// App
// ─────────────────────────────────────────────────────────────────────────────

class DemoApp extends StatelessWidget {
  const DemoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'update_checker_plus Demo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: Colors.deepPurple,
        useMaterial3: true,
        brightness: Brightness.light,
      ),
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.deepPurple,
        useMaterial3: true,
        brightness: Brightness.dark,
      ),
      themeMode: ThemeMode.system,
      home: const HomePage(),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Home page
// ─────────────────────────────────────────────────────────────────────────────

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  UpdateResult? _lastResult;
  bool _loading = false;

  // ── Helpers ────────────────────────────────────────────────────────────────

  Future<void> _run(Future<void> Function() fn) async {
    setState(() => _loading = true);
    await fn();
    if (mounted) setState(() => _loading = false);
  }

  void _setResult(UpdateResult r) {
    if (mounted) setState(() => _lastResult = r);
  }

  // ── Demo scenarios ─────────────────────────────────────────────────────────

  /// 1. One-liner — uses the global config set in main().
  Future<void> _checkDefault() => _run(() async {
        final r = await UpdateChecker.check(context: context);
        _setResult(r);
      });

  /// 2. HTTP remote config pointing to a mock endpoint.
  Future<void> _checkHttp() => _run(() async {
        final r = await UpdateChecker.check(
          context: context,
          config: const UpdateConfig(
            remoteConfigSource: HttpRemoteConfigSource(
              // Replace with your own URL. The JSON must match RemoteConfigSchema.
              url: 'https://raw.githubusercontent.com/abdulhadinaeem/'
                  'update_checker_plus/main/example_app/assets/mock_config.json',
            ),
            debugMode: true,
          ),
        );
        _setResult(r);
      });

  /// 3. Simulate a soft update with a bottom sheet.
  Future<void> _simulateSoftSheet() => _run(() async {
        const info = UpdateInfo(
          latestVersion: '2.5.0',
          currentVersion: '2.3.1',
          updateType: UpdateType.soft,
          releaseNotes:
              '• Brand-new home screen\n• 40% faster startup\n• Dark mode fixes',
          storeUrl: 'https://play.google.com/store',
        );

        await showUpdateBottomSheet(
          context: context,
          info: info,
          strings: const UpdateStrings(),
          theme: UpdateTheme.branded(
            Theme.of(context).colorScheme.primary,
          ),
        );
      });

  /// 4. Simulate a force update — cannot be dismissed.
  Future<void> _simulateForce() => _run(() async {
        const info = UpdateInfo(
          latestVersion: '9.9.9',
          currentVersion: '1.0.0',
          updateType: UpdateType.force,
          releaseNotes:
              '• Critical security patch\n• Breaking API changes\n• Performance improvements',
          storeUrl: 'https://play.google.com/store',
          canDismiss: false,
        );

        await showUpdateDialog(
          context: context,
          info: info,
          strings: const UpdateStrings(),
        );
      });

  /// 5. Simulate maintenance mode.
  Future<void> _simulateMaintenance() => _run(() async {
        const info = UpdateInfo(
          latestVersion: '2.0.0',
          currentVersion: '2.0.0',
          updateType: UpdateType.maintenance,
          maintenanceMessage:
              'We are performing scheduled maintenance.\nBack in ~30 minutes.',
          canDismiss: false,
        );

        await showUpdateDialog(
          context: context,
          info: info,
          strings: const UpdateStrings(),
        );
      });

  /// 6. Dark theme preset.
  Future<void> _simulateDark() => _run(() async {
        const info = UpdateInfo(
          latestVersion: '3.0.0',
          currentVersion: '2.8.0',
          updateType: UpdateType.soft,
          releaseNotes: '• Redesigned UI\n• New widgets\n• Stability fixes',
          storeUrl: 'https://apps.apple.com/app/id123',
        );

        await showUpdateDialog(
          context: context,
          info: info,
          strings: const UpdateStrings(),
          theme: UpdateTheme.dark(),
        );
      });

  /// 7. Custom UI builder.
  Future<void> _simulateCustomUi() => _run(() async {
        const info = UpdateInfo(
          latestVersion: '4.0.0',
          currentVersion: '3.5.0',
          updateType: UpdateType.soft,
          releaseNotes: 'Totally rebuilt from the ground up.',
          storeUrl: 'https://play.google.com/store',
        );

        await showDialog<void>(
          context: context,
          builder: (ctx) => _CustomUpdateDialog(
            info: info,
            onUpdate: () {
              Navigator.of(ctx).pop();
              UpdateChecker.launchStore(info.storeUrl!);
            },
            onDismiss: () => Navigator.of(ctx).pop(),
          ),
        );
      });

  /// 8. Silent check — no UI shown.
  Future<void> _silentCheck() => _run(() async {
        final r = await UpdateChecker.checkSilently(
          config: const UpdateConfig(
            androidPackageName: 'com.example.myapp',
            debugMode: true,
          ),
        );
        _setResult(r);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Silent check → ${r.status.name}'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      });

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('update_checker_plus'),
        centerTitle: true,
        actions: [
          if (_loading)
            const Padding(
              padding: EdgeInsets.only(right: 16),
              child: Center(
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Result card
          if (_lastResult != null) ...[
            _ResultCard(result: _lastResult!),
            const SizedBox(height: 16),
          ],

          _Section(
            title: '🚀 Quick Start',
            tiles: [
              _Tile(
                icon: Icons.flash_on_rounded,
                title: 'One-liner check',
                subtitle: 'UpdateChecker.check(context: context)',
                onTap: _loading ? null : _checkDefault,
              ),
              _Tile(
                icon: Icons.wifi_off_rounded,
                title: 'Silent check (no UI)',
                subtitle: 'UpdateChecker.checkSilently()',
                onTap: _loading ? null : _silentCheck,
              ),
            ],
          ),

          _Section(
            title: '🌐 Remote Config',
            tiles: [
              _Tile(
                icon: Icons.cloud_download_rounded,
                title: 'HTTP endpoint',
                subtitle: 'HttpRemoteConfigSource',
                onTap: _loading ? null : _checkHttp,
              ),
            ],
          ),

          _Section(
            title: '🎨 UI Styles',
            tiles: [
              _Tile(
                icon: Icons.warning_amber_rounded,
                title: 'Force update dialog',
                subtitle: 'Non-dismissible · Material 3',
                onTap: _loading ? null : _simulateForce,
              ),
              _Tile(
                icon: Icons.arrow_upward_rounded,
                title: 'Soft update — bottom sheet',
                subtitle: 'Branded theme · "Don\'t ask again"',
                onTap: _loading ? null : _simulateSoftSheet,
              ),
              _Tile(
                icon: Icons.build_rounded,
                title: 'Maintenance mode',
                subtitle: 'Non-dismissible · no update button',
                onTap: _loading ? null : _simulateMaintenance,
              ),
              _Tile(
                icon: Icons.dark_mode_rounded,
                title: 'Dark theme preset',
                subtitle: 'UpdateTheme.dark()',
                onTap: _loading ? null : _simulateDark,
              ),
              _Tile(
                icon: Icons.brush_rounded,
                title: 'Custom UI builder',
                subtitle: 'Your own widget, package logic intact',
                onTap: _loading ? null : _simulateCustomUi,
              ),
            ],
          ),

          _Section(
            title: '🔧 Utilities',
            tiles: [
              _Tile(
                icon: Icons.refresh_rounded,
                title: 'Clear skipped version',
                subtitle: 'Resets "Don\'t ask again" state',
                onTap: _loading
                    ? null
                    : () async {
                        await UpdateChecker.clearSkippedVersion();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Skipped version cleared.'),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        }
                      },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Supporting widgets
// ─────────────────────────────────────────────────────────────────────────────

class _Section extends StatelessWidget {
  final String title;
  final List<Widget> tiles;

  const _Section({required this.title, required this.tiles});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            title,
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
        ),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (int i = 0; i < tiles.length; i++) ...[
                tiles[i],
                if (i < tiles.length - 1)
                  const Divider(height: 1, indent: 56),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  const _Tile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ListTile(
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: cs.primaryContainer,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 18, color: cs.onPrimaryContainer),
      ),
      title: Text(title),
      subtitle: Text(
        subtitle,
        style: TextStyle(
          fontSize: 11,
          fontFamily: 'monospace',
          color: cs.outline,
        ),
      ),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
  }
}

class _ResultCard extends StatelessWidget {
  final UpdateResult result;

  const _ResultCard({required this.result});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isError = result.status == UpdateStatus.error;
    final isGood = result.status == UpdateStatus.upToDate ||
        result.status == UpdateStatus.skipped;

    final bg = isError
        ? cs.errorContainer
        : isGood
            ? cs.secondaryContainer
            : cs.tertiaryContainer;
    final fg = isError
        ? cs.onErrorContainer
        : isGood
            ? cs.onSecondaryContainer
            : cs.onTertiaryContainer;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            isError
                ? Icons.error_outline_rounded
                : isGood
                    ? Icons.check_circle_outline_rounded
                    : Icons.info_outline_rounded,
            color: fg,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Last result: ${result.status.name}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: fg,
                    fontSize: 13,
                  ),
                ),
                if (result.updateInfo != null)
                  Text(
                    'v${result.updateInfo!.currentVersion} → '
                    'v${result.updateInfo!.latestVersion}',
                    style: TextStyle(fontSize: 12, color: fg),
                  ),
                if (result.error != null)
                  Text(
                    '${result.error}',
                    style: TextStyle(fontSize: 11, color: fg),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Custom UI dialog example
// ─────────────────────────────────────────────────────────────────────────────

class _CustomUpdateDialog extends StatelessWidget {
  final UpdateInfo info;
  final VoidCallback onUpdate;
  final VoidCallback onDismiss;

  const _CustomUpdateDialog({
    required this.info,
    required this.onUpdate,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Gradient icon
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [cs.primary, cs.tertiary],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.rocket_launch_rounded,
                color: Colors.white,
                size: 36,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              '✨ v${info.latestVersion} is here!',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            if (info.releaseNotes != null)
              Text(
                info.releaseNotes!,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: cs.onSurfaceVariant,
                    ),
              ),
            const SizedBox(height: 28),
            ElevatedButton.icon(
              onPressed: onUpdate,
              icon: const Icon(Icons.download_rounded),
              label: const Text('Update Now'),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                shape: const StadiumBorder(),
                backgroundColor: cs.primary,
                foregroundColor: cs.onPrimary,
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: onDismiss,
              child: const Text('Maybe later'),
            ),
          ],
        ),
      ),
    );
  }
}
