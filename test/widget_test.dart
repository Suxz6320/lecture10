import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:local_store/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('app boots and shows theme toggle', (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    theme.load(await SharedPreferences.getInstance());
    await tester.pumpWidget(const LocalStoreApp());
    expect(find.text('local_store · 主题记忆'), findsOneWidget);
  });
}
