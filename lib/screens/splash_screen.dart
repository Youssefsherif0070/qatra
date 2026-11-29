import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../providers/app_state.dart';
import '../widgets/brand.dart';
import '../widgets/common.dart';

/// Plays the brand animation while the app prepares (notifications, saved data).
/// Calls [onDone] once BOTH the animation and the real startup work have finished.
class SplashScreen extends StatefulWidget {
  final Duration duration;
  final VoidCallback onDone;
  const SplashScreen({
    super.key,
    required this.onDone,
    this.duration = const Duration(milliseconds: 1900),
  });
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: widget.duration,
  );

  @override
  void initState() {
    super.initState();
    _c.forward();
    _run();
  }

  Future<void> _run() async {
    final app = context.read<AppState>();
    await Future.wait([
      app.bootstrap(),
      _c.forward().orCancel.catchError((_) {}),
    ]);
    if (mounted) widget.onDone();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = T(context.watch<AppState>().settings.arabic);
    return Scaffold(
      body: BrandBackground(
        child: Center(
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) {
              final v = _c.value;
              final logo = Curves.elasticOut.transform(min(1, v / 0.55));
              final text = Curves.easeOut.transform(
                ((v - 0.45) / 0.4).clamp(0, 1),
              );
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 220,
                    height: 220,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        for (var i = 0; i < 2; i++)
                          Builder(
                            builder: (_) {
                              final p = ((v * 1.6) - i * 0.35).clamp(0.0, 1.0);
                              return Opacity(
                                opacity: (1 - p) * 0.35,
                                child: Container(
                                  width: 110 + 110 * p,
                                  height: 110 + 110 * p,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 2,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        Transform.scale(
                          scale: 0.3 + 0.7 * logo,
                          child: Opacity(
                            opacity: min(1, v / 0.25),
                            child: const QatraMark(size: 124),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Opacity(
                    opacity: text,
                    child: Transform.translate(
                      offset: Offset(0, 12 * (1 - text)),
                      child: Column(
                        children: [
                          Text(
                            t.appTitle,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 40,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            t.tagline,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.85),
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),
                  Opacity(
                    opacity: text,
                    child: const SizedBox(
                      width: 26,
                      height: 26,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white70,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Shown instead of the app when saved readings are damaged.
class LoadErrorScreen extends StatelessWidget {
  const LoadErrorScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = T(app.settings.arabic);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: EmptyState(
                icon: Icons.error_outline,
                title: t.loadErrorTitle,
                body: t.loadErrorBody,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  FilledButton(onPressed: app.retryLoad, child: Text(t.retry)),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: app.startFresh,
                    child: Text(t.startFresh),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
