import 'dart:typed_data';

import 'package:diary/app/i18n.dart';
import 'package:diary/data/models/diary_entry.dart';
import 'package:diary/services/storage_service.dart';
import 'package:diary/ui/widgets/surfaces.dart';
import 'package:flutter/material.dart';
import 'package:signature/signature.dart';

class DoodlePage extends StatefulWidget {
  const DoodlePage({super.key});

  @override
  State<DoodlePage> createState() => _DoodlePageState();
}

class _DoodlePageState extends State<DoodlePage> {
  late SignatureController _controller;
  Color _penColor = Colors.teal;
  double _strokeWidth = 3.5;

  @override
  void initState() {
    super.initState();
    _controller = SignatureController(
      penColor: _penColor,
      penStrokeWidth: _strokeWidth,
      exportBackgroundColor: Colors.white,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _updateController() {
    final points = [..._controller.points];
    _controller.dispose();
    _controller = SignatureController(
      points: points,
      penColor: _penColor,
      penStrokeWidth: _strokeWidth,
      exportBackgroundColor: Colors.white,
    );
    setState(() {});
  }

  Future<void> _save() async {
    final png = await _controller.toPngBytes();
    if (png == null || png.isEmpty) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr(context, zh: '请先绘制内容', en: 'Draw something first')),
        ),
      );
      return;
    }
    final saved = await const StorageService().saveDoodleAttachment(
      Uint8List.fromList(png),
    );
    if (!mounted) {
      return;
    }
    Navigator.of(context).pop(
      DiaryAttachment(
        path: saved.path,
        type: AttachmentType.doodle,
        hash: saved.hash,
        thumbnailPath: saved.thumbnailPath,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr(context, zh: '涂鸦', en: 'Doodle')),
        actions: [
          FilledButton(
            onPressed: _save,
            child: Text(tr(context, zh: '保存', en: 'Save')),
          ),
        ],
      ),
      body: SafeArea(
        child: ContentWidth(
          width: 960,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            child: Column(
              children: [
                Expanded(
                  child: Card(
                    color: Colors.white,
                    child: Signature(
                      controller: _controller,
                      backgroundColor: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                GlassPanel(
                  radius: 28,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.gesture_rounded),
                            Expanded(
                              child: Slider(
                                min: 1,
                                max: 12,
                                value: _strokeWidth,
                                onChanged: (value) {
                                  _strokeWidth = value;
                                  _updateController();
                                },
                              ),
                            ),
                            IconButton(
                              tooltip: tr(context, zh: '清空', en: 'Clear'),
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => _controller.clear(),
                            ),
                          ],
                        ),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              for (final color in [
                                Colors.teal,
                                Colors.deepOrange,
                                Colors.blue,
                                Colors.purple,
                                Colors.black,
                              ])
                                IconButton(
                                  isSelected: _penColor == color,
                                  icon: CircleAvatar(
                                    radius: 16,
                                    backgroundColor: color,
                                    child: _penColor == color
                                        ? const Icon(
                                            Icons.check,
                                            size: 18,
                                            color: Colors.white,
                                          )
                                        : null,
                                  ),
                                  onPressed: () {
                                    _penColor = color;
                                    _updateController();
                                  },
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
