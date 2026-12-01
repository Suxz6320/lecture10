import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:local_store/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Note 模型 toMap/fromMap 往返一致', () {
    final n = Note(
      id: 3,
      title: '测试标题',
      body: '测试内容',
      pinned: true,
      updatedAt: DateTime(2024, 1, 2, 3, 4, 5),
    );
    final back = Note.fromMap(n.toMap());
    expect(back.id, 3);
    expect(back.title, '测试标题');
    expect(back.body, '测试内容');
    expect(back.pinned, true);
    expect(back.updatedAt, n.updatedAt);
  });

  test('主题从 shared_preferences 读取，未设置兜底为浅色', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    theme.load(await SharedPreferences.getInstance());
    expect(theme.darkMode, false);
  });
}
