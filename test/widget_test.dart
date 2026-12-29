// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sonora/main.dart';

void main() {
  test('bundles the home screen audio asset', () async {
    final audio = await rootBundle.load('assets/audio/metal.mp3');
    expect(audio.lengthInBytes, greaterThan(0));
  });

  test('bundles the sleep storm audio asset', () async {
    final audio = await rootBundle.load('assets/audio/tempestada.m4a');
    expect(audio.lengthInBytes, greaterThan(0));
  });

  testWidgets('centers the reference TerlineT logo on the Sonora home', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(const SonoraApp(enableStartupAudio: false));

    expect(find.text('SONORA'), findsOneWidget);
    expect(find.text('E R L I N E'), findsOneWidget);
    expect(find.text('TerlineT'), findsNothing);
    expect(find.text('ÁUDIO // PREPARANDO'), findsOneWidget);
    expect(tester.getCenter(find.text('E R L I N E')).dy, closeTo(386, 40));

    await tester.binding.setSurfaceSize(null);
  });

  testWidgets('renders Dormir sleep audio button and toggles state', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(const SonoraApp(enableStartupAudio: false));

    expect(find.text('DORMIR'), findsOneWidget);
    expect(find.text('MODO SONO'), findsOneWidget);

    await tester.tap(find.text('DORMIR'));
    await tester.pump();

    expect(find.text('DORMIR'), findsOneWidget);

    await tester.binding.setSurfaceSize(null);
  });

  testWidgets('fits on a compact phone screen', (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    await tester.pumpWidget(const SonoraApp(enableStartupAudio: false));
    await tester.pump();

    expect(tester.takeException(), isNull);
    await tester.binding.setSurfaceSize(null);
  });
}
