import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sign_saya/main.dart';
import 'package:sign_saya/providers/progress_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Sign Saya app smoke test - renders navigation bar and home', (WidgetTester tester) async {
    final progressController = ProgressController();
    await progressController.init();

    await tester.pumpWidget(SignSayaApp(progressController: progressController));
    await tester.pumpAndSettle();

    expect(find.text('Sign Saya'), findsWidgets);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Learn'), findsOneWidget);
    expect(find.text('Practice'), findsOneWidget);
    expect(find.text('Dictionary'), findsOneWidget);
  });
}
