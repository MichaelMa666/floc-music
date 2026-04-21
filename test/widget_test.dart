import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:floc_music/app.dart';

void main() {
  testWidgets('bootstrap page renders', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: FlocMusicApp()));

    expect(find.text('Floc Music'), findsWidgets);
    expect(find.text('M0 bootstrap — UI pending'), findsOneWidget);
  });
}
