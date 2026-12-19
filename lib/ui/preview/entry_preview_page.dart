import 'dart:convert';
import 'dart:io';

import 'package:diary/app/app_state.dart';
import 'package:diary/app/i18n.dart';
import 'package:diary/data/models/diary_entry.dart';
import 'package:diary/services/storage_service.dart';
import 'package:diary/ui/editor/editor_page.dart';
import 'package:diary/ui/motion/motion_dialog.dart';
import 'package:diary/ui/motion/motion_route.dart';
import 'package:diary/ui/preview/attachment_preview_page.dart';
import 'package:diary/ui/widgets/diary_text.dart';
import 'package:diary/ui/widgets/entry_meta_icons.dart';
import 'package:diary/ui/widgets/surfaces.dart';
import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

class EntryPreviewPage extends StatefulWidget {
  const EntryPreviewPage({required this.entry, super.key});

  final DiaryEntry entry;

  @override
  State<EntryPreviewPage> createState() => _EntryPreviewPageState();
}

class _EntryPreviewPageState extends State<EntryPreviewPage> {
  late DiaryEntry _entry;
  late QuillController _previewController;
  final _previewScrollController = ScrollController();
  final _previewFocusNode = FocusNode();
  final StorageService _storageService = const StorageService();
  final Map<String, Future<String?>> _resolvedPathCache = {};
  final Map<String, String?> _resolvedPaths = {};
  int _pathCacheGeneration = 0;
  bool _deleting = false;

  @override
  void initState() {
    super.initState();
    _entry = widget.entry;
    _previewController = _buildPreviewController(_entry);
  }

  QuillController _buildPreviewController(DiaryEntry entry) {
    try {
      final raw = jsonDecode(entry.deltaJson) as List<dynamic>;
      final controller = QuillController(
        document: Document.fromJson(raw),
        selection: const TextSelection.collapsed(offset: 0),
      );
      controller.readOnly = true;
      return controller;
    } catch (_) {
      final controller = QuillController.basic();
      controller.document.insert(0, entry.plainText);
      controller.readOnly = true;
      return controller;
    }
  }

  Future<void> _editEntry() async {
    final changed = await Navigator.of(
      context,
    ).push<bool>(buildPageTransitionRoute(EditorPage(initialEntry: _entry)));
    if (changed != true || !mounted) {
      return;
    }
    final list = context.read<DiaryAppState>().entries;
    final matches = list.where((item) => item.id == _entry.id).toList();
    if (matches.isEmpty) {
      Navigator.of(context).pop(true);
      return;
    }

    final nextEntry = matches.first;
    final nextController = _buildPreviewController(nextEntry);
    setState(() {
      _entry = nextEntry;
      _resolvedPathCache.clear();
      _resolvedPaths.clear();
      _pathCacheGeneration++;
      _previewController.dispose();
      _previewController = nextController;
    });
  }

  Future<void> _deleteEntry() async {
    if (_deleting) {
      return;
    }
    final confirm = await showMotionDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr(context, zh: '确认删除这篇日记？', en: 'Delete this entry?')),
        content: Text(
          tr(
            context,
            zh: '删除后将进入回收站。',
            en: 'The entry will be moved to trash.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(tr(context, zh: '取消', en: 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(tr(context, zh: '删除', en: 'Delete')),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) {
      return;
    }

    setState(() => _deleting = true);
    await context.read<DiaryAppState>().deleteEntry(_entry.id);
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(tr(context, zh: '日记已删除', en: 'Deleted')),
      ),
    );
    Navigator.of(context).pop(true);
  }

  Future<void> _openAttachment(DiaryAttachment attachment) async {
    if (!attachment.isVisualImage && !attachment.isVideo) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              context,
              zh: '当前附件类型不支持预览',
              en: 'This attachment type is not supported',
            ),
          ),
        ),
      );
      return;
    }
    final resolvedAttachment = await _ensureAttachmentReady(attachment);
    if (!mounted) {
      return;
    }
    final resolvedPath = resolvedAttachment?.path ?? '';
    if (resolvedPath.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(context, zh: '附件文件不存在', en: 'Attachment file is missing'),
          ),
        ),
      );
      return;
    }
    await Navigator.of(context).push<void>(
      buildPageTransitionRoute(
        AttachmentPreviewPage(attachment: resolvedAttachment!),
      ),
    );
  }

  Future<DiaryAttachment?> _ensureAttachmentReady(
    DiaryAttachment attachment,
  ) async {
    final appState = context.read<DiaryAppState>();
    final localPath = await _resolveAttachmentPath(attachment.path);
    if (localPath != null && localPath.isNotEmpty) {
      return attachment.copyWith(path: localPath);
    }
    if (attachment.remotePath.trim().isEmpty) {
      return null;
    }

    final restored = await appState.restoreAttachmentForEntry(
      _entry.id,
      attachment,
    );
    if (restored == null) {
      return null;
    }

    _resolvedPathCache.clear();
    _resolvedPaths.clear();
    _pathCacheGeneration++;
    final reloaded = appState.entries.firstWhere(
      (item) => item.id == _entry.id,
      orElse: () => _entry,
    );
    if (!mounted) {
      return restored;
    }
    final nextController = _buildPreviewController(reloaded);
    setState(() {
      _entry = reloaded;
      _previewController.dispose();
      _previewController = nextController;
    });
    return restored;
  }

  Future<String?> _resolveAttachmentPath(String rawPath) {
    if (rawPath.trim().isEmpty) {
      return Future.value(null);
    }
    final generation = _pathCacheGeneration;
    return _resolvedPathCache.putIfAbsent(rawPath, () async {
      final path = await _storageService.resolveAttachmentPath(rawPath);
      if (generation == _pathCacheGeneration) {
        _resolvedPaths[rawPath] = path;
      }
      return path;
    });
  }

  Widget _buildBrokenAttachment({required double size}) {
    return Container(
      width: size,
      height: size,
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: const Icon(Icons.broken_image_outlined),
    );
  }

  Widget _buildAttachment(DiaryAttachment attachment, {double size = 120}) {
    final previewPath = attachment.thumbnailPath.isNotEmpty
        ? attachment.thumbnailPath
        : attachment.path;

    if (attachment.isVisualImage) {
      return InkWell(
        onTap: () => _openAttachment(attachment),
        borderRadius: BorderRadius.circular(16),
        child: ClipRSuperellipse(
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            width: size,
            height: size,
            child: FutureBuilder<String?>(
              future: _resolveAttachmentPath(previewPath),
              // Hero remounts this subtree at landing. A completed Future alone
              // still has a waiting frame; seed it with the already resolved path.
              initialData: _resolvedPaths[previewPath],
              builder: (context, snapshot) {
                final resolvedPath =
                    snapshot.data ?? _resolvedPaths[previewPath];
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    if (snapshot.connectionState == ConnectionState.waiting &&
                        resolvedPath == null)
                      Container(
                        color: Theme.of(
                          context,
                        ).colorScheme.surfaceContainerHighest,
                      )
                    else if (resolvedPath == null)
                      _buildBrokenAttachment(size: size)
                    else
                      Image.file(
                        File(resolvedPath),
                        cacheWidth:
                            (size * MediaQuery.devicePixelRatioOf(context))
                                .ceil(),
                        width: size,
                        height: size,
                        fit: BoxFit.cover,
                        errorBuilder: (context, _, _) =>
                            _buildBrokenAttachment(size: size),
                      ),
                    Positioned(
                      right: 8,
                      bottom: 8,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Padding(
                          padding: EdgeInsets.all(4),
                          child: Icon(
                            Icons.zoom_in_outlined,
                            size: 16,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      );
    }
    return InkWell(
      onTap: () => _openAttachment(attachment),
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        width: size,
        height: size,
        child: FutureBuilder<String?>(
          future: _resolveAttachmentPath(previewPath),
          initialData: _resolvedPaths[previewPath],
          builder: (context, snapshot) {
            final exists =
                (snapshot.data ?? _resolvedPaths[previewPath]) != null;
            return Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
              ),
              child: Icon(
                exists
                    ? (attachment.isVideo
                          ? Icons.videocam_outlined
                          : Icons.attach_file)
                    : Icons.broken_image_outlined,
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final c = t.colorScheme;
    final dateText = DateFormat(
      isZh(context) ? 'yyyy年M月d日 EEEE  ·  HH:mm' : 'EEE, MMM d, y  ·  HH:mm',
      isZh(context) ? 'zh_CN' : 'en_US',
    ).format(_entry.eventAt);
    final mood = parseMoodMeta(_entry.mood);
    final weather = parseWeatherMeta(_entry.weather);
    final location = _entry.location.trim();
    final heroIndex = _entry.attachments.indexWhere(
      (a) =>
          a.isVisualImage && (a.path.isNotEmpty || a.thumbnailPath.isNotEmpty),
    );
    final wide = MediaQuery.sizeOf(context).width >= 700;
    final size = wide ? 168.0 : 124.0;
    return Scaffold(
      appBar: AppBar(
        title: Text(tr(context, zh: '日记详情', en: 'Entry details')),
        actions: [
          IconButton(
            onPressed: _deleting ? null : _deleteEntry,
            tooltip: tr(context, zh: '删除', en: 'Delete'),
            icon: _deleting
                ? const SizedBox.square(
                    dimension: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(LucideIcons.trash2, size: 20, color: c.error),
          ),
          const SizedBox(width: 6),
          FilledButton.tonal(
            onPressed: _deleting ? null : _editEntry,
            child: Text(tr(context, zh: '编辑', en: 'Edit')),
          ),
        ],
      ),
      body: SafeArea(
        child: ContentWidth(
          width: 820,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
            child: Card(
              child: Padding(
                padding: EdgeInsets.all(wide ? 36 : 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      dateText,
                      style: t.textTheme.labelLarge!.copyWith(color: c.primary),
                    ),
                    if (_entry.title.trim().isNotEmpty) ...[
                      const SizedBox(height: 12),
                      SelectableText(
                        _entry.title,
                        style: t.textTheme.headlineMedium,
                      ),
                    ],
                    if (mood.hasValue ||
                        weather.hasValue ||
                        location.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          if (mood.hasValue)
                            Chip(
                              avatar: Icon(mood.icon),
                              label: Text(
                                mood.notes.isEmpty
                                    ? tr(context, zh: '心情', en: 'Mood')
                                    : mood.notes,
                              ),
                            ),
                          if (weather.hasValue)
                            Chip(
                              avatar: Icon(weather.icon),
                              label: Text(
                                weather.notes.isEmpty
                                    ? tr(context, zh: '天气', en: 'Weather')
                                    : weather.notes,
                              ),
                            ),
                          if (location.isNotEmpty)
                            Chip(
                              avatar: const Icon(LucideIcons.mapPin),
                              label: Text(
                                location,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                      ),
                    ],
                    if (_entry.attachments.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      SizedBox(
                        height: size,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: _entry.attachments.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 12),
                          itemBuilder: (context, i) {
                            final tile = _buildAttachment(
                              _entry.attachments[i],
                              size: size,
                            );
                            return i == heroIndex
                                ? Hero(
                                    tag: 'entry_hero_${_entry.id}',
                                    child: tile,
                                  )
                                : tile;
                          },
                        ),
                      ),
                    ],
                    if (_entry.plainText.trim().isNotEmpty) ...[
                      const SizedBox(height: 20),
                      const Divider(),
                      const SizedBox(height: 20),
                      QuillEditor.basic(
                        controller: _previewController,
                        focusNode: _previewFocusNode,
                        scrollController: _previewScrollController,
                        config: QuillEditorConfig(
                          scrollable: false,
                          customStyles: diaryText(context),
                          showCursor: false,
                          padding: const EdgeInsets.only(bottom: 22),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _previewController.dispose();
    _previewScrollController.dispose();
    _previewFocusNode.dispose();
    super.dispose();
  }
}
