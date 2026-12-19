import 'dart:io';

import 'package:diary/app/i18n.dart';
import 'package:diary/data/models/diary_entry.dart';
import 'package:diary/ui/motion/pressable_scale.dart';
import 'package:diary/ui/widgets/entry_meta_icons.dart';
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
    final mood = parseMoodMeta(entry.mood);
    final weather = parseWeatherMeta(entry.weather);
    final title = entry.title.trim();
    final summary = entry.summary;
    final showAttachmentCount =
        entry.attachments.isNotEmpty &&
        (path == null || entry.attachments.length > 1);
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
              fontSize: 15,
              height: 1.55,
              color: title.isEmpty ? c.onSurface : c.onSurfaceVariant,
            ),
          ),
        ],
        if (mood.hasValue ||
            weather.hasValue ||
            entry.location.trim().isNotEmpty ||
            showAttachmentCount) ...[
          const SizedBox(height: 14),
          IconTheme(
            data: IconThemeData(size: 16, color: c.primary),
            child: Row(
              children: [
                if (mood.hasValue)
                  Tooltip(
                    message: mood.notes.isEmpty
                        ? tr(context, zh: '心情', en: 'Mood')
                        : mood.notes,
                    child: Icon(mood.icon),
                  ),
                if (weather.hasValue) ...[
                  if (mood.hasValue) const SizedBox(width: 8),
                  Tooltip(
                    message: weather.notes.isEmpty
                        ? tr(context, zh: '天气', en: 'Weather')
                        : weather.notes,
                    child: Icon(weather.icon),
                  ),
                ],
                Expanded(
                  child: entry.location.trim().isEmpty
                      ? const SizedBox()
                      : Row(
                          children: [
                            if (mood.hasValue || weather.hasValue)
                              const SizedBox(width: 8),
                            Icon(
                              LucideIcons.mapPin,
                              size: 14,
                              color: c.onSurfaceVariant,
                            ),
                            const SizedBox(width: 3),
                            Expanded(
                              child: Text(
                                entry.location,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: t.textTheme.bodySmall!.copyWith(
                                  color: c.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
                if (showAttachmentCount) ...[
                  Icon(
                    LucideIcons.paperclip,
                    size: 14,
                    color: c.onSurfaceVariant,
                  ),
                  const SizedBox(width: 3),
                  Text(
                    '${entry.attachments.length}',
                    style: t.textTheme.bodySmall!.copyWith(
                      color: c.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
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
