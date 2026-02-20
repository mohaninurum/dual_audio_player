import 'package:flutter_test/flutter_test.dart';
import 'package:dual_audio_player/main.dart';

void main() {
  testWidgets('Dual Audio Player UI test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const MyApp());

    // Verify that the title is present.
    expect(find.text('Dual Audio Player'), findsOneWidget);

    // Verify that audio buttons are present.
    expect(find.text('Audio 1 (Bluetooth)'), findsOneWidget);
    expect(find.text('Audio 2 (Phone Speaker)'), findsOneWidget);
  });
}
