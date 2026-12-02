import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../shared/widgets/error_message.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, this.onRestore});

  final Future<void> Function()? onRestore;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _restoreFailed = false;

  @override
  void initState() {
    super.initState();
    if (widget.onRestore != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_restore());
      });
    }
  }

  Future<void> _restore() async {
    setState(() => _restoreFailed = false);
    try {
      await widget.onRestore?.call();
    } catch (_) {
      if (mounted) setState(() => _restoreFailed = true);
    }
  }

  @override
  Widget build(BuildContext context) =>
      Scaffold(
        body: Center(
          child: _restoreFailed
              ? ErrorMessage(
                  message: 'No pudimos restaurar la sesión',
                  onRetry: _restore,
                )
              : const CircularProgressIndicator(
                  semanticsLabel: 'Restaurando sesión',
                ),
        ),
      );
}
