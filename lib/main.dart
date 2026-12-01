import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

/// 课堂作业10 · local_store
/// 步骤二：备忘录 CRUD——sqflite 建 notes 表，完成新增、列表、编辑、删除。
///
/// 实现要点（AI 辅助生成后已逐条验证）：
/// 1. sqflite 全家都是 Future，所有读写都 await，杜绝“查了个寂寞”（EX22 病根）。
/// 2. 查询一律参数化（where + whereArgs），用户输入只是值，成不了 SQL 代码（EX23）。
/// 3. 表结构变更必须升 version 并写 onUpgrade；本例 version=1，保持稳定（EX24 纪律）。
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  theme.load(prefs);
  runApp(const LocalStoreApp());
}

/* ------------------------------ 主题记忆 ------------------------------ */

final ThemeController theme = ThemeController();

class ThemeController extends ChangeNotifier {
  bool _darkMode = false;

  bool get darkMode => _darkMode;

  void load(SharedPreferences sp) {
    _darkMode = sp.getBool('darkMode') ?? false;
    notifyListeners();
  }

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
          home: const NotesListPage(),
        );
      },
    );
  }
}

/* ------------------------------ 数据模型 ------------------------------ */

class Note {
  final int? id;
  final String title;
  final String body;
  final bool pinned;
  final DateTime updatedAt;

  const Note({
    this.id,
    required this.title,
    required this.body,
    required this.pinned,
    required this.updatedAt,
  });

  Note copyWith({
    int? id,
    String? title,
    String? body,
    bool? pinned,
    DateTime? updatedAt,
  }) {
    return Note(
      id: id ?? this.id,
      title: title ?? this.title,
      body: body ?? this.body,
      pinned: pinned ?? this.pinned,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// sqflite 存盘结构：pinned 用 0/1，updatedAt 存 ISO 字符串。
  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'title': title,
    'body': body,
    'pinned': pinned ? 1 : 0,
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory Note.fromMap(Map<String, Object?> map) {
    return Note(
      id: map['id'] as int?,
      title: map['title'] as String? ?? '',
      body: map['body'] as String? ?? '',
      pinned: (map['pinned'] as int?) == 1,
      updatedAt:
          DateTime.tryParse(map['updatedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

/* ------------------------------ 数据库 ------------------------------ */

class NotesDb {
  static Database? _db;

  static Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await openDatabase(
      p.join(await getDatabasesPath(), 'notes.db'),
      version: 1,
      onCreate: (db, v) => db.execute(
        'CREATE TABLE notes('
        'id INTEGER PRIMARY KEY AUTOINCREMENT, '
        'title TEXT NOT NULL, '
        'body TEXT, '
        'pinned INT DEFAULT 0, '
        'updatedAt TEXT)',
      ),
    );
    return _db!;
  }

  /// 列表：置顶优先，其余按更新时间倒序。
  static Future<List<Note>> all() async {
    final db = await database;
    final rows = await db.query(
      'notes',
      orderBy: 'pinned DESC, updatedAt DESC',
    );
    return [for (final r in rows) Note.fromMap(r)];
  }

  static Future<int> insert(Note note) async {
    final db = await database;
    return db.insert('notes', note.toMap());
  }

  static Future<int> update(Note note) async {
    final db = await database;
    return db.update(
      'notes',
      note.toMap(),
      where: 'id = ?',
      whereArgs: [note.id],
    );
  }

  static Future<int> delete(int id) async {
    final db = await database;
    return db.delete('notes', where: 'id = ?', whereArgs: [id]);
  }

  /// 关键词搜索：参数化 LIKE，用户输入只作为值，无法改写 SQL（EX23 防线）。
  static Future<List<Note>> search(String keyword) async {
    final db = await database;
    final like = '%$keyword%';
    final rows = await db.query(
      'notes',
      where: 'title LIKE ? OR body LIKE ?',
      whereArgs: [like, like],
      orderBy: 'pinned DESC, updatedAt DESC',
    );
    return [for (final r in rows) Note.fromMap(r)];
  }

  /// 首次空库时注入示例数据，方便演示 CRUD 与搜索。
  static Future<void> seedIfEmpty() async {
    final list = await all();
    if (list.isNotEmpty) return;
    final now = DateTime.now();
    await insert(
      Note(
        title: '买 Flutter 实战',
        body: '第 11 章文件与网络是数据层重点，记得做笔记。',
        pinned: true,
        updatedAt: now.subtract(const Duration(hours: 2)),
      ),
    );
    await insert(
      Note(
        title: '提交作业十',
        body: '三步提交：主题记忆 / 备忘录 CRUD / 搜索与导出。',
        pinned: false,
        updatedAt: now.subtract(const Duration(hours: 5)),
      ),
    );
    await insert(
      Note(
        title: '复习三种存储选型',
        body: '文件存整体快照；sp 存少量配置；sqflite 存结构化记录。',
        pinned: false,
        updatedAt: now.subtract(const Duration(days: 1)),
      ),
    );
  }
}

/* ------------------------------ 列表页 ------------------------------ */

class NotesListPage extends StatefulWidget {
  const NotesListPage({super.key});

  @override
  State<NotesListPage> createState() => _NotesListPageState();
}

class _NotesListPageState extends State<NotesListPage> {
  final TextEditingController _searchCtrl = TextEditingController();
  List<Note> _notes = [];
  List<Note> _displayed = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    setState(() => _loading = true);
    await NotesDb.seedIfEmpty();
    final list = await NotesDb.all();
    if (!mounted) return;
    setState(() {
      _notes = list;
      _displayed = list;
      _loading = false;
    });
  }

  /// 实时搜索：走 sqflite 参数化 LIKE，空关键词回退全量列表。
  Future<void> _onSearch(String raw) async {
    final kw = raw.trim();
    if (kw.isEmpty) {
      setState(() => _displayed = _notes);
      return;
    }
    final hits = await NotesDb.search(kw);
    if (!mounted || kw != _searchCtrl.text.trim()) return;
    setState(() => _displayed = hits);
  }

  /// 导出全部 notes 到应用文档目录（文件与数据库两种方式同台）。
  Future<void> _exportJson() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, 'notes_export.json'));
    final data = jsonEncode(_notes.map((n) => n.toMap()).toList());
    await file.writeAsString(data);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('已导出 ${_notes.length} 条到 ${file.path}')),
    );
  }

  Future<void> _togglePin(Note note) async {
    await NotesDb.update(
      note.copyWith(pinned: !note.pinned, updatedAt: DateTime.now()),
    );
    await _reload();
  }

  Future<void> _confirmDelete(Note note) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('删除备忘录'),
        content: Text('确定删除「${note.title}」吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await NotesDb.delete(note.id!);
      await _reload();
    }
  }

  Future<void> _openEditor({Note? note}) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => NoteEditorPage(existing: note)),
    );
    await _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('备忘录 · 课堂作业10'),
        actions: [
          IconButton(
            tooltip: '导出 JSON',
            icon: const Icon(Icons.ios_share),
            onPressed: _exportJson,
          ),
          IconButton(
            tooltip: '切换深浅色',
            icon: Icon(theme.darkMode ? Icons.light_mode : Icons.dark_mode),
            onPressed: theme.toggle,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(),
        icon: const Icon(Icons.add),
        label: const Text('新增'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: TextField(
              controller: _searchCtrl,
              onChanged: _onSearch,
              decoration: InputDecoration(
                hintText: '搜索标题或内容（LIKE 查询）',
                prefixIcon: const Icon(Icons.search),
                border: const OutlineInputBorder(),
                isDense: true,
                suffixIcon: _searchCtrl.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchCtrl.clear();
                          _onSearch('');
                        },
                      ),
              ),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _displayed.isEmpty
                ? Center(
                    child: Text(
                      _notes.isEmpty
                          ? '暂无备忘录，点右下角新增'
                          : '没有匹配「${_searchCtrl.text.trim()}」的记录',
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: _displayed.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, i) {
                      final n = _displayed[i];
                      return ListTile(
                        leading: IconButton(
                          icon: Icon(
                            n.pinned ? Icons.push_pin : Icons.push_pin_outlined,
                            color: n.pinned ? Colors.red : null,
                          ),
                          onPressed: () => _togglePin(n),
                        ),
                        title: Text(
                          n.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          n.body.isEmpty ? '（无内容）' : n.body,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => _confirmDelete(n),
                        ),
                        onTap: () => _openEditor(note: n),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

/* ------------------------------ 新增/编辑页 ------------------------------ */

class NoteEditorPage extends StatefulWidget {
  final Note? existing;
  const NoteEditorPage({super.key, this.existing});

  @override
  State<NoteEditorPage> createState() => _NoteEditorPageState();
}

class _NoteEditorPageState extends State<NoteEditorPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _bodyCtrl;
  late bool _pinned;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.existing?.title ?? '');
    _bodyCtrl = TextEditingController(text: widget.existing?.body ?? '');
    _pinned = widget.existing?.pinned ?? false;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _bodyCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final now = DateTime.now();
    final note = Note(
      id: widget.existing?.id,
      title: _titleCtrl.text.trim(),
      body: _bodyCtrl.text.trim(),
      pinned: _pinned,
      updatedAt: now,
    );
    if (widget.existing == null) {
      await NotesDb.insert(note);
    } else {
      await NotesDb.update(note);
    }
    if (!mounted) return;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.existing == null ? '新增备忘录' : '编辑备忘录')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _titleCtrl,
              decoration: const InputDecoration(
                labelText: '标题',
                border: OutlineInputBorder(),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return '标题不能为空';
                if (v.trim().length < 2) return '标题至少 2 个字符';
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _bodyCtrl,
              maxLines: 6,
              decoration: const InputDecoration(
                labelText: '内容',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              title: const Text('置顶'),
              value: _pinned,
              onChanged: (v) => setState(() => _pinned = v),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.save),
              label: Text(widget.existing == null ? '保存' : '更新'),
            ),
          ],
        ),
      ),
    );
  }
}
