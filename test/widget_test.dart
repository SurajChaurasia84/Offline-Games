import 'package:flutter_test/flutter_test.dart';
import 'package:offlinegames/main.dart';

void main() {
  testWidgets('Offline Games home screen renders tabs', (WidgetTester tester) async {
    await tester.pumpWidget(const OfflineGamesApp());
    expect(find.text('All Games'), findsOneWidget);
    expect(find.text('Favorite'), findsOneWidget);
  });
}
