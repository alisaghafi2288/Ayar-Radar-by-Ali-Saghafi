import 'package:flutter_test/flutter_test.dart';
import 'package:ayar_radar/main.dart';

void main() {
  testWidgets('dashboard starts the Rahavard market feed', (tester) async {
    await tester.pumpWidget(const AyarRadarApp());

    expect(find.text('AYAR RADAR'), findsOneWidget);
    expect(find.text('RAHAVARD'), findsOneWidget);
    expect(find.text('MARKET OVERVIEW'), findsOneWidget);
    expect(find.text('Signal Radar'), findsOneWidget);
    expect(find.text('Connecting to Rahavard365…'), findsOneWidget);
  });
}
