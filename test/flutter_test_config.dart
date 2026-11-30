import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Loads every bundled font once per test file, outside the fake test clock,
/// so no font finishes loading (and relayouts) after a test has ended.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;
  setUpAll(() async {
    const weights = [FontWeight.w400, FontWeight.w500, FontWeight.w600, FontWeight.w700, FontWeight.w800];
    for (final weight in weights) {
      GoogleFonts.nunito(fontWeight: weight);
      if (weight != FontWeight.w500 && weight != FontWeight.w800) GoogleFonts.notoSansDevanagari(fontWeight: weight);
      if (weight.value >= 600) {
        GoogleFonts.baloo2(fontWeight: weight);
        GoogleFonts.balooPaaji2(fontWeight: weight);
      }
    }
    await GoogleFonts.pendingFonts();
  });
  await testMain();
}
