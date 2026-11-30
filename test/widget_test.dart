import 'package:flutter_test/flutter_test.dart';
import 'package:trekmate_ai/main.dart';

void main() {
  testWidgets('TrekMate AI opens successfully', (WidgetTester tester) async {
    await tester.pumpWidget(const TrekMateApp());

    await tester.pumpAndSettle();

    expect(find.text('TrekMate AI'), findsOneWidget);
    expect(find.text('Hello, Trekker 👋'), findsOneWidget);
    expect(find.text('Discover your next adventure.'), findsOneWidget);
    expect(find.text('AI Trek Assistant 🤖'), findsOneWidget);
    expect(find.text('Popular Treks'), findsOneWidget);
  });
}