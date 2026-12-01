import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 课堂作业10 · local_store
/// 步骤一：主题记忆——深浅色开关写入 shared_preferences，重启后保持。
///
/// 实现要点（AI 辅助生成后已逐条验证）：
/// 1. getInstance 是异步的，在 main() 里 await 到成员再渲染，
///    避免在 build 里同步取值得到 null 被 ?? 默认值覆盖（EX21 病根）。
/// 2. 写后立即 notifyListeners 让界面响应，落盘由插件后台完成。
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  theme.load(prefs);
  runApp(const LocalStoreApp());
}

/// 全局主题控制器：持有当前深浅色状态，切换时同步落盘。
final ThemeController theme = ThemeController();

class ThemeController extends ChangeNotifier {
  bool _darkMode = false;

  bool get darkMode => _darkMode;

  /// 从 shared_preferences 读取已保存的主题，未设置时兜底为浅色。
  void load(SharedPreferences sp) {
    _darkMode = sp.getBool('darkMode') ?? false;
    notifyListeners();
  }

  /// 切换主题并写回 shared_preferences。
  Future<void> toggle() async {
    _darkMode = !_darkMode;
    notifyListeners();
    final sp = await SharedPreferences.getInstance();
    await sp.setBool('darkMode', _darkMode);
  }
}

class LocalStoreApp extends StatelessWidget {
  const LocalStoreApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: theme,
      builder: (context, _) {
        return MaterialApp(
          title: 'local_store · 课堂作业10',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            useMaterial3: true,
            brightness: Brightness.light,
            colorSchemeSeed: Colors.teal,
          ),
          darkTheme: ThemeData(
            useMaterial3: true,
            brightness: Brightness.dark,
            colorSchemeSeed: Colors.teal,
          ),
          themeMode: theme.darkMode ? ThemeMode.dark : ThemeMode.light,
          home: const HomePage(),
        );
      },
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('local_store · 主题记忆'),
        actions: [
          IconButton(
            tooltip: '切换深浅色',
            icon: Icon(theme.darkMode ? Icons.light_mode : Icons.dark_mode),
            onPressed: theme.toggle,
          ),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                theme.darkMode ? Icons.nightlight_round : Icons.wb_sunny,
                size: 72,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 16),
              Text(
                theme.darkMode ? '当前：深色主题' : '当前：浅色主题',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              const Text(
                '切换后写入 shared_preferences，\n杀进程重开仍保持上次选择。',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: theme.toggle,
                icon: const Icon(Icons.swap_horiz),
                label: const Text('切换主题'),
              ),
              const SizedBox(height: 24),
              const Text(
                '备忘录 CRUD / 搜索 / 导出 JSON\n将在后续步骤实现。',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
