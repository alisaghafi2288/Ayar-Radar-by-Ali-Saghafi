import 'package:flutter_test/flutter_test.dart';
import 'package:ayar_radar/main.dart';

void main() {
  testWidgets('dashboard clearly reports offline market data',
      (WidgetTester tester) async {
    await tester.pumpWidget(const AyarRadarApp());

    expect(find.text('AYAR RADAR'), findsOneWidget);
    expect(find.text('DATA OFFLINE'), findsOneWidget);
    expect(find.text('Market feed not connected'), findsOneWidget);
    expect(find.text('SIGNAL RADAR'), findsNothing);
    expect(find.text('Signal Radar'), findsOneWidget);
  });
}
