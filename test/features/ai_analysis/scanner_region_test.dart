import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:real_beauty_ai/features/ai_analysis/presentation/widgets/analysis_region_gate.dart';
import 'package:real_beauty_ai/features/scanner/presentation/pages/scanner_page.dart';
import 'package:real_beauty_ai/services/local_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _storefront = MethodChannel('uz.realbeauty.app/storefront');

void _switchApps(WidgetTester tester) {
  for (final state in [
    AppLifecycleState.resumed,
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
}

void main() {
  setUp(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
    await LocalStore.instance.init();
  });

  for (final (country, analysisAvailable) in [
    ('UZB', true),
    ('USA', true),
    ('GBR', false),
    ('CHE', false),
    ('DEU', false),
    ('NOR', false),
    ('GLP', false),
    ('RUS', false),
    ('XXX', false),
    (null, false),
  ]) {
    testWidgets('Scanner uses the iOS storefront $country', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(_storefront, (call) async {
        expect(call.method, 'countryCode');
        return country;
      });

      try {
        await tester.pumpWidget(const MaterialApp(home: ScannerScreen()));
        await tester.pumpAndSettle();

        final analysisFinder = analysisAvailable
            ? findsOneWidget
            : findsNothing;
        expect(find.text('Yuz tahlili'), analysisFinder);
        expect(find.text('Mahsulot tarkibi tahlili'), analysisFinder);
        expect(find.text('Savollar orqali tahlil'), findsOneWidget);
      } finally {
        messenger.setMockMethodCallHandler(_storefront, null);
        debugDefaultTargetPlatformOverride = null;
      }
    });
  }

  testWidgets('Opening an analysis route waits for the storefront', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    final pending = Completer<String>();
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(_storefront, (_) => pending.future);

    try {
      var openings = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: AnalysisRegionGate(
            analysisBuilder: (_) {
              openings++;
              return const Text('Photo capture flow');
            },
          ),
        ),
      );
      expect(openings, 0);

      pending.complete('GBR');
      await tester.pumpAndSettle();

      expect(openings, 0);
      expect(find.text('Savollar orqali tahlil'), findsOneWidget);
    } finally {
      messenger.setMockMethodCallHandler(_storefront, null);
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('Returning from another app rechecks the storefront', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    var country = 'UZB';
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(_storefront, (_) async => country);

    try {
      await tester.pumpWidget(
        MaterialApp(
          home: AnalysisRegionGate(
            analysisBuilder: (_) => const Text('Photo capture flow'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Photo capture flow'), findsOneWidget);

      country = 'CHE';
      _switchApps(tester);
      await tester.pumpAndSettle();

      expect(find.text('Photo capture flow'), findsNothing);
      expect(find.text('Savollar orqali tahlil'), findsOneWidget);
    } finally {
      messenger.setMockMethodCallHandler(_storefront, null);
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('A permitted storefront refresh preserves work in progress', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    Future<String> country = Future.value('UZB');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(_storefront, (_) => country);

    try {
      await tester.pumpWidget(
        MaterialApp(
          home: AnalysisRegionGate(
            analysisBuilder: (_) => const Scaffold(body: TextField()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Ingredients from label');

      final pending = Completer<String>();
      country = pending.future;
      _switchApps(tester);
      await tester.pump();

      expect(find.text('Ingredients from label'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) => widget is AbsorbPointer && widget.absorbing,
        ),
        findsOneWidget,
      );

      pending.complete('UZB');
      await tester.pumpAndSettle();

      expect(find.text('Ingredients from label'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) => widget is AbsorbPointer && widget.absorbing,
        ),
        findsNothing,
      );
    } finally {
      messenger.setMockMethodCallHandler(_storefront, null);
      debugDefaultTargetPlatformOverride = null;
    }
  });
}
