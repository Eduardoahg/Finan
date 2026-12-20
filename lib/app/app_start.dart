import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:material_ui/material_ui.dart';

import '../core/supabase/cloud_start.dart';
import '../core/theme/app_theme.dart';
import '../core/widgets/common.dart';
import '../features/auth/providers.dart';
import '../l10n/l10n.dart';
import 'app.dart';

/// Root of the app. Shows it once the cloud part started (or is off in this
/// build). If that failed, shows a screen to try again instead, outside any
/// provider scope: opening the app without its session would show the data
/// from before accounts, without the sign-in gate.
class AppStart extends StatefulWidget {
  const AppStart({
    required this.initial,
    required this.retry,
    this.overrides = const [],
    super.key,
  });

  final CloudStart initial;
  final Future<CloudStart> Function() retry;
  final List<Override> overrides;

  @override
  State<AppStart> createState() => _AppStartState();
}

class _AppStartState extends State<AppStart> {
  late CloudStart _start = widget.initial;
  bool _busy = false;

  Future<void> _retry() async {
    setState(() => _busy = true);
    final start = await widget.retry();
    if (!mounted) return;
    setState(() {
      _start = start;
      _busy = false;
    });
  }

  @override
  Widget build(BuildContext context) => switch (_start) {
    CloudStart.failed => MaterialApp(
      title: 'Finan',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      locale: const Locale('es'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: _StartFailedPage(onRetry: _busy ? null : _retry),
    ),
    CloudStart.off || CloudStart.ready => ProviderScope(
      overrides: [
        cloudEnabledProvider.overrideWithValue(_start == CloudStart.ready),
        ...widget.overrides,
      ],
      child: const FinanApp(),
    ),
  };
}

class _StartFailedPage extends StatelessWidget {
  const _StartFailedPage({required this.onRetry});

  /// Null while a retry is under way.
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Insets.lg),
            child: ConstrainedContent(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(Icons.error_outline, size: 40),
                  const SizedBox(height: Insets.lg),
                  Text(l10n.startFailed, textAlign: TextAlign.center),
                  const SizedBox(height: Insets.xl),
                  FilledButton(
                    key: const ValueKey('start-retry'),
                    onPressed: onRetry,
                    child: Text(l10n.setupRetry),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
