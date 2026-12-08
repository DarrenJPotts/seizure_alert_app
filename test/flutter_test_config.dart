import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Layout checks must measure the same glyphs as the shipped app.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  await (FontLoader('DMSans')
        ..addFont(rootBundle.load('assets/fonts/DMSans-Regular.ttf'))
        ..addFont(rootBundle.load('assets/fonts/DMSans-Medium.ttf'))
        ..addFont(rootBundle.load('assets/fonts/DMSans-SemiBold.ttf'))
        ..addFont(rootBundle.load('assets/fonts/DMSans-Bold.ttf')))
      .load();
  await testMain();
}
