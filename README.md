# local_store · 课堂作业10（本地数据存储）

> 学号：20251060003　姓名：李桐

一个「主题记忆 + 备忘录」应用，演示 Flutter 本地数据存储的三种方式与选型：
`shared_preferences`（轻量配置）、`sqflite`（结构化记录）、`path_provider` + `dart:io`（整体文件导出）。

## 功能

- **主题记忆**：深浅色开关写入 `shared_preferences`，杀进程重开仍保持上次选择（未设置时兜底为浅色）。
- **备忘录 CRUD**：`sqflite` 建 `notes` 表，完成新增、列表（置顶优先、按更新时间倒序）、编辑、删除；新增/编辑表单复用第 8 课校验（标题必填、至少 2 字符）。
- **关键词搜索**：参数化 `LIKE` 条件查询（`title LIKE ? OR body LIKE ?`），输入即查，空结果有友好提示。
- **导出 JSON**：把全部 notes 写到应用文档目录 `notes_export.json`，文件与数据库两种方式同台。

## 三种存储的选型理由

| 数据 | 选用方式 | 理由 |
| --- | --- | --- |
| 深浅色开关 | shared_preferences | 单个布尔配置，轻量、读在 initState 异步加载后渲染 |
| 备忘录记录 | sqflite | 结构化多条记录，需要按关键词条件查询与排序 |
| 全部快照导出 | 文件（path_provider + dart:io） | 整体一份 JSON 快照，适合导出/备份，不需要按条查询 |

## 运行

```bash
flutter pub get
flutter run -d <device>   # sqflite / path_provider 需原生平台（Android / 桌面）
```

首次空库会自动注入 3 条示例数据，便于演示 CRUD 与搜索。

## Git 提交（按步骤）

```
chore: flutter create scaffold
feat: theme persistence via shared_preferences
feat: notes crud with sqflite
feat: keyword search & json export
```

`flutter analyze` 结果：**No issues found!**

## AI 使用标注

本仓库代码在 Trae（AI）辅助下生成，关键实现（异步时机、参数化查询、表结构迁移纪律）均依据课程实践指南十的 EX21~EX25 病根说明逐条人工验证：
- 主题读值放在 `main()` 中 `await getInstance()` 后再渲染，避免 build 内同步取 null 被默认值覆盖（EX21）。
- sqflite 全部读写 `await`（EX22）。
- 搜索 `where` + `whereArgs` 参数化，杜绝 SQL 注入（EX23）。
- version=1 保持稳定，未在未升版本的情况下改 DDL（EX24）。
