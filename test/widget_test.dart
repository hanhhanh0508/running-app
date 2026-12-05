import 'package:flutter_test/flutter_test.dart';
import 'package:running_app/main.dart';

void main() {
  testWidgets('Shows login screen when logged out', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp(isLoggedIn: false));

    expect(find.text('RUNNING TRACKER'), findsOneWidget);
    expect(find.text('ĐĂNG NHẬP'), findsOneWidget);
  });
}
