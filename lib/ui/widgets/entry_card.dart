import 'dart:io';

import 'package:diary/app/i18n.dart';
import 'package:diary/data/models/diary_entry.dart';
import 'package:diary/ui/motion/pressable_scale.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

class EntryCard extends StatelessWidget {
  const EntryCard({
    required this.entry,
    required this.onTap,
    this.compact = false,
    super.key,
  });
  final DiaryEntry entry;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final c = t.colorScheme;
    final path = entry.firstImagePath;
    final title = entry.title.trim();
    final summary = entry.summary;
    final date = entry.eventAt;
    final sameYear = date.year == DateTime.now().year;
    final formatted = DateFormat(
      isZh(context)
          ? (sameYear ? 'M月d日' : 'yyyy/M/d')
          : (sameYear ? 'MMM d' : 'MMM d, y'),
      'en_US',
    ).format(date);
    final clock = DateFormat('HH:mm').format(date);
    final image = path == null
        ? null
        : Hero(
            tag: 'entry_hero_${entry.id}',
            child: Image.file(
              File(path),
              width: double.infinity,
              height: double.infinity,
              fit: BoxFit.cover,
              cacheWidth: compact ? 260 : 640,
              errorBuilder: (context, error, stack) => ColoredBox(
                color: c.surfaceContainer,
                child: const Center(child: Icon(LucideIcons.imageOff)),
              ),
            ),
          );
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 3,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              formatted,
              style: t.textTheme.labelMedium!.copyWith(
                fontWeight: FontWeight.w600,
                color: c.primary,
              ),
            ),
            Text(
              clock,
              style: t.textTheme.bodySmall!.copyWith(color: c.onSurfaceVariant),
            ),
          ],
        ),
        if (title.isNotEmpty) ...[
          const SizedBox(height: 9),
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: t.textTheme.titleMedium,
          ),
        ],
        if (summary.isNotEmpty) ...[
          SizedBox(height: title.isEmpty ? 9 : 5),
          Text(
            summary,
            maxLines: compact
                ? 3
                : image != null
                ? 3
                : 6,
            overflow: TextOverflow.ellipsis,
            style: t.textTheme.bodyMedium!.copyWith(
              fontSize: 13,
              height: 1.55,
              color: title.isEmpty ? c.onSurface : c.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
    return PressableScale(
      child: Card(
        child: InkWell(
          onTap: onTap,
          child: compact
              ? Padding(
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    children: [
                      Expanded(child: text),
                      if (image != null) ...[
                        const SizedBox(width: 14),
                        SizedBox.square(
                          dimension: 84,
                          child: ClipRSuperellipse(
                            borderRadius: BorderRadius.circular(19),
                            child: image,
                          ),
                        ),
                      ],
                    ],
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (image != null)
                      AspectRatio(aspectRatio: 1.43, child: image),
                    Padding(padding: const EdgeInsets.all(16), child: text),
                  ],
                ),
        ),
      ),
    );
  }
}
