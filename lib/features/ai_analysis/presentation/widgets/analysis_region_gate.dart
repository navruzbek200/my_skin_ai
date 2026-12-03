import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:real_beauty_ai/services/analysis_region_service.dart';

class AnalysisRegionBuilder extends StatefulWidget {
  const AnalysisRegionBuilder({super.key, required this.builder});

  final Widget Function(
    BuildContext context,
    AnalysisRegionStatus status,
    VoidCallback retry,
  )
  builder;

  @override
  State<AnalysisRegionBuilder> createState() => _AnalysisRegionBuilderState();
}

class _AnalysisRegionBuilderState extends State<AnalysisRegionBuilder>
    with WidgetsBindingObserver {
  static const _region = AnalysisRegionService();

  AnalysisRegionStatus _status = AnalysisRegionStatus.checking;
  int _checkId = 0;
  bool _wasPaused = false;

  @override
  void initState() {
    super.initState();
    if (!_region.usesStorefront) {
      _status = AnalysisRegionStatus.available;
      return;
    }
    WidgetsBinding.instance.addObserver(this);
    unawaited(_check());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) _wasPaused = true;
    if (state == AppLifecycleState.resumed && _wasPaused) {
      _wasPaused = false;
      unawaited(_check());
    }
  }

  Future<void> _check() async {
    final checkId = ++_checkId;
    final pending = switch (_status) {
      AnalysisRegionStatus.available ||
      AnalysisRegionStatus.refreshing => AnalysisRegionStatus.refreshing,
      _ => AnalysisRegionStatus.checking,
    };
    if (_status != pending) setState(() => _status = pending);
    final status = await _region.check();
    if (mounted && checkId == _checkId) setState(() => _status = status);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, _status, _check);
}

class AnalysisRegionGate extends StatelessWidget {
  const AnalysisRegionGate({super.key, required this.analysisBuilder});

  final WidgetBuilder analysisBuilder;

  @override
  Widget build(BuildContext context) {
    return AnalysisRegionBuilder(
      builder: (context, status, retry) {
        final refreshing = status == AnalysisRegionStatus.refreshing;
        if (status == AnalysisRegionStatus.available || refreshing) {
          return ExcludeFocus(
            excluding: refreshing,
            child: AbsorbPointer(
              absorbing: refreshing,
              child: analysisBuilder(context),
            ),
          );
        }
        return Scaffold(
          appBar: AppBar(title: const Text('Tahlil')),
          body: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnalysisRegionNotice(status: status, retry: retry),
                    if (status != AnalysisRegionStatus.checking) ...[
                      const SizedBox(height: 16),
                      OutlinedButton(
                        onPressed: () => context.go('/quiz'),
                        child: const Text('Savollar orqali tahlil'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class AnalysisRegionNotice extends StatelessWidget {
  const AnalysisRegionNotice({
    super.key,
    required this.status,
    required this.retry,
  });

  final AnalysisRegionStatus status;
  final VoidCallback retry;

  @override
  Widget build(BuildContext context) {
    final message = switch (status) {
      AnalysisRegionStatus.checking ||
      AnalysisRegionStatus.refreshing => 'App Store hududi tekshirilmoqda…',
      AnalysisRegionStatus.unknown => 'App Store hududini aniqlab bo‘lmadi.',
      _ => 'Yuz va mahsulot tahlili bu App Store hududida mavjud emas.',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(message, style: Theme.of(context).textTheme.bodyMedium),
        if (status == AnalysisRegionStatus.unknown)
          TextButton(onPressed: retry, child: const Text('Qayta tekshirish')),
      ],
    );
  }
}
