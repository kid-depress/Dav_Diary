import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';

DefaultStyles diaryText(BuildContext context) {
  final base = DefaultStyles.getInstance(context);
  final t = Theme.of(context);
  final body = t.textTheme.bodyLarge!.copyWith(
    color: t.colorScheme.onSurface,
    fontSize: 17,
    height: 1.7,
    letterSpacing: .1,
  );
  return DefaultStyles(
    paragraph: base.paragraph?.copyWith(style: body),
    placeHolder: base.placeHolder?.copyWith(
      style: body.copyWith(color: t.colorScheme.outline),
    ),
  );
}
