import 'package:flutter/material.dart';

/// Renders text with `@mentions` highlighted in teal.
class MentionText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final int? maxLines;

  const MentionText(this.text, {super.key, this.style, this.maxLines});

  static final _re = RegExp(r'(@[A-Za-z0-9_]{2,})');

  @override
  Widget build(BuildContext context) {
    final base = style ?? DefaultTextStyle.of(context).style;
    final spans = <TextSpan>[];
    var last = 0;
    for (final m in _re.allMatches(text)) {
      if (m.start > last) {
        spans.add(TextSpan(text: text.substring(last, m.start)));
      }
      spans.add(TextSpan(
        text: m.group(0),
        style: base.copyWith(color: Colors.teal, fontWeight: FontWeight.w600),
      ));
      last = m.end;
    }
    if (last < text.length) spans.add(TextSpan(text: text.substring(last)));

    return Text.rich(
      TextSpan(style: base, children: spans),
      maxLines: maxLines,
      overflow: maxLines != null ? TextOverflow.ellipsis : TextOverflow.clip,
    );
  }
}
