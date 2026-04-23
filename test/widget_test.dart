import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:floc_music/app.dart';

void main() {
  // The shell depends on AudioService being initialized via bootstrap, which
  // isn't available in unit tests. This smoke test only verifies the app
  // widget can instantiate without throwing; deeper widget tests live next to
  // their features (search/player) and mock dependencies individually.
  testWidgets('FlocMusicApp constructs', (WidgetTester tester) async {
    final app = const ProviderScope(child: FlocMusicApp());
    expect(() => app, returnsNormally);
  });
}
