import 'package:flutter/widgets.dart';

/// Plain-text helpers used by the policy editor.
///
/// Policies are stored as plain text in Firestore. Admins keep writing in a
/// text area, while the preview turns that text into readable blocks such as
/// headings, bullets and paragraphs.

enum PolicyBlockType { title, meta, heading, bullet, paragraph }

class PolicyBlock {
  const PolicyBlock({required this.type, required this.text, this.number});

  final PolicyBlockType type;
  final String text;

  /// Section number for numbered headings such as `3. Data Storage`.
  final int? number;
}

final RegExp _numberedLine = RegExp(r'^(\d{1,2})\.\s+(.+)$');
final RegExp _numberedLineAnywhere = RegExp(
  r'^(\d{1,2})\.\s+\S',
  multiLine: true,
);
final RegExp _metaLine = RegExp(
  r'^(last updated|effective date|updated on)\s*:',
  caseSensitive: false,
);
final RegExp _bulletLine = RegExp(r'^[-•*–]\s+(.+)$');

/// Any bullet marker at the beginning of a line (used while toggling).
final RegExp _bulletPrefix = RegExp(r'^[-•*–]\s+');

int countWords(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return 0;
  return trimmed.split(RegExp(r'\s+')).length;
}

int countCharacters(String text) => text.trim().length;

int readingMinutes(int wordCount) =>
    wordCount == 0 ? 0 : (wordCount / 200).ceil();

/// Parses plain policy text into presentation blocks for the preview.
///
/// * The first non-empty line becomes the document title.
/// * `Last updated:` / `Effective date:` lines become metadata.
/// * Lines like `2. How We Use Your Information` become numbered headings
///   when they are short and start a new paragraph (preceded by a blank line).
/// * Lines beginning with `-`, `•`, `*` or `–` become bullets.
/// * Everything else becomes a body paragraph.
List<PolicyBlock> parsePolicyBlocks(String text) {
  final lines = text
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n')
      .split('\n');
  final blocks = <PolicyBlock>[];
  var hasTitle = false;
  var blankLineBefore = true;

  for (final rawLine in lines) {
    final line = rawLine.trim();
    if (line.isEmpty) {
      blankLineBefore = true;
      continue;
    }

    if (!hasTitle) {
      blocks.add(PolicyBlock(type: PolicyBlockType.title, text: line));
      hasTitle = true;
      blankLineBefore = false;
      continue;
    }

    if (_metaLine.hasMatch(line)) {
      blocks.add(PolicyBlock(type: PolicyBlockType.meta, text: line));
      blankLineBefore = false;
      continue;
    }

    final heading = _numberedLine.firstMatch(line);
    if (heading != null && blankLineBefore) {
      final headingText = heading.group(2)!.trim();
      if (countWords(headingText) <= 12) {
        blocks.add(
          PolicyBlock(
            type: PolicyBlockType.heading,
            text: headingText,
            number: int.tryParse(heading.group(1)!),
          ),
        );
        blankLineBefore = false;
        continue;
      }
    }

    final bullet = _bulletLine.firstMatch(line);
    if (bullet != null) {
      blocks.add(
        PolicyBlock(
          type: PolicyBlockType.bullet,
          text: bullet.group(1)!.trim(),
        ),
      );
      blankLineBefore = false;
      continue;
    }

    blocks.add(PolicyBlock(type: PolicyBlockType.paragraph, text: line));
    blankLineBefore = false;
  }

  return blocks;
}

/// Returns the next free top-level section number for [text].
int nextSectionNumber(String text) {
  var highest = 0;
  for (final match in _numberedLineAnywhere.allMatches(text)) {
    final number = int.tryParse(match.group(1)!) ?? 0;
    if (number > highest) highest = number;
  }
  return highest + 1;
}

class _LineSlice {
  const _LineSlice({
    required this.start,
    required this.end,
    required this.text,
    required this.cursor,
  });

  final int start;
  final int end;
  final String text;
  final int cursor;
}

_LineSlice _currentLine(TextEditingValue value) {
  final text = value.text;
  final selection = value.selection;
  var cursor = text.length;
  if (selection.isValid) {
    final extent = selection.extentOffset;
    if (extent >= 0) cursor = extent.clamp(0, text.length);
  }
  final start = cursor == 0 ? 0 : text.lastIndexOf('\n', cursor - 1) + 1;
  final nextBreak = text.indexOf('\n', cursor);
  final end = nextBreak == -1 ? text.length : nextBreak;
  return _LineSlice(
    start: start,
    end: end,
    text: text.substring(start, end),
    cursor: cursor,
  );
}

/// Adds a `- ` bullet marker to the current line, or removes it if the line
/// is already a bullet. Works with the cursor anywhere in the line.
TextEditingValue toggleBulletOnCurrentLine(TextEditingValue value) {
  final text = value.text;
  final line = _currentLine(value);
  final existing = _bulletPrefix.firstMatch(line.text);
  final String newLine;
  if (existing != null) {
    newLine = line.text.substring(existing.end);
  } else {
    newLine = '- ${line.text}';
  }
  final newText = text.replaceRange(line.start, line.end, newLine);
  final newCursor = (line.cursor + newLine.length - line.text.length).clamp(
    line.start,
    line.start + newLine.length,
  );
  return TextEditingValue(
    text: newText,
    selection: TextSelection.collapsed(offset: newCursor),
  );
}

/// Turns the current line into the next numbered section heading.
///
/// Lines that already start with a number are left untouched, and an existing
/// bullet marker is replaced. The cursor stays at the same relative position.
TextEditingValue makeNumberedHeading(TextEditingValue value) {
  final text = value.text;
  final line = _currentLine(value);
  if (RegExp(r'^\s*\d{1,2}\.\s+\S').hasMatch(line.text)) {
    return value;
  }
  var content = line.text;
  final existingBullet = _bulletPrefix.firstMatch(content);
  if (existingBullet != null) {
    content = content.substring(existingBullet.end);
  }
  final newLine = '${nextSectionNumber(text)}. $content';
  final newText = text.replaceRange(line.start, line.end, newLine);
  final newCursor = (line.cursor + newLine.length - line.text.length).clamp(
    line.start,
    line.start + newLine.length,
  );
  return TextEditingValue(
    text: newText,
    selection: TextSelection.collapsed(offset: newCursor),
  );
}

const List<String> _monthNames = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// Formats a publish timestamp as `Dec 23, 2026`, or `Not yet` when null.
String formatPolicyDate(DateTime? date) {
  if (date == null) return 'Not yet';
  final local = date.toLocal();
  return '${_monthNames[local.month - 1]} ${local.day}, ${local.year}';
}

/// Formats a publish timestamp as `Dec 23, 2026 · 10:32 AM`, or `Not yet`.
String formatPolicyTimestamp(DateTime? date) {
  if (date == null) return 'Not yet';
  final local = date.toLocal();
  final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
  final minute = local.minute.toString().padLeft(2, '0');
  final period = local.hour >= 12 ? 'PM' : 'AM';
  return '${formatPolicyDate(local)} · $hour:$minute $period';
}
