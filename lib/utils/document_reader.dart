import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

class DocumentReadResult {
  const DocumentReadResult({required this.title, required this.text, required this.kind});

  final String title;
  final String text;
  final String kind;
}

const int _maxDocumentBytes = 25 * 1024 * 1024;

Future<DocumentReadResult> readDocumentFromPath(String path) async {
  final file = File(path);
  if (!await file.exists()) {
    throw const FormatException('File not found.');
  }
  final bytes = await file.readAsBytes();
  if (bytes.length > _maxDocumentBytes) {
    throw const FormatException('File is larger than the 25 MB limit.');
  }
  final name = path.split(RegExp(r'[\\/]')).last;
  return readDocumentFromBytes(name, bytes);
}

Future<DocumentReadResult> readDocumentFromBytes(String name, List<int> input) async {
  final bytes = Uint8List.fromList(input);
  if (bytes.length > _maxDocumentBytes) {
    throw const FormatException('File is larger than the 25 MB limit.');
  }
  final safeName = name.trim().isEmpty ? 'document' : name.trim();
  final ext = safeName.contains('.') ? safeName.split('.').last.toLowerCase() : '';

  if (ext == 'docx') {
    final text = _readDocxText(bytes);
    if (text.trim().isEmpty) {
      throw const FormatException('DOCX file contained no readable text.');
    }
    return DocumentReadResult(title: safeName, text: text, kind: 'docx');
  }
  if (ext == 'pdf') {
    final text = _readPdfText(bytes);
    return DocumentReadResult(title: safeName, text: text, kind: 'pdf');
  }
  final raw = utf8.decode(bytes, allowMalformed: true);
  if (ext == 'html' || ext == 'htm' || ext == 'xml') {
    return DocumentReadResult(title: safeName, text: _htmlToText(raw), kind: ext);
  }
  if (ext == 'csv' || ext == 'tsv') {
    return DocumentReadResult(title: safeName, text: _csvToText(raw), kind: ext);
  }
  return DocumentReadResult(title: safeName, text: raw, kind: ext.isEmpty ? 'txt' : ext);
}

String _decodeEntities(String text) {
  return text
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'");
}

String _htmlToText(String html) {
  final withoutHidden = html
      .replaceAll(RegExp(r'<script[\s\S]*?</script>', caseSensitive: false), ' ')
      .replaceAll(RegExp(r'<style[\s\S]*?</style>', caseSensitive: false), ' ');
  final withBreaks = withoutHidden
      .replaceAll(RegExp(r'</p>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'</(div|li|tr|h[1-6])>', caseSensitive: false), '\n');
  final stripped = withBreaks.replaceAll(RegExp(r'<[^>]+>'), ' ');
  return _decodeEntities(stripped)
      .split('\n')
      .map((line) => line.replaceAll(RegExp(r'\s+'), ' ').trim())
      .where((line) => line.isNotEmpty)
      .join('\n');
}

List<String> _splitCsvRow(String row) {
  final cells = <String>[];
  final cur = StringBuffer();
  var quoted = false;
  for (var i = 0; i < row.length; i++) {
    final ch = row[i];
    if (ch == '"') {
      if (quoted && i + 1 < row.length && row[i + 1] == '"') {
        cur.write('"');
        i++;
      } else {
        quoted = !quoted;
      }
    } else if ((ch == ',' || ch == '\t' || ch == ';') && !quoted) {
      cells.add(cur.toString().trim());
      cur.clear();
    } else {
      cur.write(ch);
    }
  }
  cells.add(cur.toString().trim());
  return cells;
}

String _csvToText(String text) {
  final lines = text
      .split(RegExp(r'\r?\n'))
      .map((l) => l.trim())
      .where((l) => l.isNotEmpty)
      .toList();
  if (lines.length <= 1) return text.trim();
  final headers = _splitCsvRow(lines.first);
  final out = <String>[];
  for (var r = 1; r < lines.length && r <= 500; r++) {
    final cells = _splitCsvRow(lines[r]);
    final pairs = <String>[];
    for (var c = 0; c < headers.length; c++) {
      final value = c < cells.length ? cells[c] : '';
      if (value.isNotEmpty) pairs.add('${headers[c]}: $value');
    }
    out.add(pairs.join(' | '));
  }
  return out.join('\n');
}

class _ZipEntry {
  const _ZipEntry(this.name, this.method, this.compressedSize, this.localHeaderOffset);

  final String name;
  final int method;
  final int compressedSize;
  final int localHeaderOffset;
}

List<_ZipEntry> _readZipEntries(Uint8List bytes) {
  final bd = ByteData.sublistView(bytes);
  int? eocd;
  final minPos = bytes.length - 65557 < 0 ? 0 : bytes.length - 65557;
  for (var i = bytes.length - 22; i >= minPos; i--) {
    if (bd.getUint32(i, Endian.little) == 0x06054b50) {
      eocd = i;
      break;
    }
  }
  if (eocd == null) {
    throw const FormatException('Not a valid ZIP container.');
  }
  final count = bd.getUint16(eocd + 10, Endian.little);
  var offset = bd.getUint32(eocd + 16, Endian.little);
  final entries = <_ZipEntry>[];
  for (var i = 0; i < count; i++) {
    if (offset + 46 > bytes.length) break;
    if (bd.getUint32(offset, Endian.little) != 0x02014b50) break;
    final method = bd.getUint16(offset + 10, Endian.little);
    final compressedSize = bd.getUint32(offset + 20, Endian.little);
    final nameLen = bd.getUint16(offset + 28, Endian.little);
    final extraLen = bd.getUint16(offset + 30, Endian.little);
    final commentLen = bd.getUint16(offset + 32, Endian.little);
    final localHeaderOffset = bd.getUint32(offset + 42, Endian.little);
    final name = utf8.decode(
      bytes.sublist(offset + 46, offset + 46 + nameLen),
      allowMalformed: true,
    );
    entries.add(_ZipEntry(name, method, compressedSize, localHeaderOffset));
    offset += 46 + nameLen + extraLen + commentLen;
  }
  return entries;
}

Uint8List _extractZipEntry(Uint8List bytes, _ZipEntry entry) {
  final bd = ByteData.sublistView(bytes);
  final lh = entry.localHeaderOffset;
  if (lh + 30 > bytes.length || bd.getUint32(lh, Endian.little) != 0x04034b50) {
    throw const FormatException('Damaged ZIP local header.');
  }
  final nameLen = bd.getUint16(lh + 26, Endian.little);
  final extraLen = bd.getUint16(lh + 28, Endian.little);
  final start = lh + 30 + nameLen + extraLen;
  final end = start + entry.compressedSize;
  if (end > bytes.length) {
    throw const FormatException('Damaged ZIP entry size.');
  }
  final data = bytes.sublist(start, end);
  if (entry.method == 0) return data;
  if (entry.method == 8) {
    final raw = ZLibDecoder(raw: true);
    return Uint8List.fromList(raw.convert(data));
  }
  throw FormatException('Unsupported ZIP compression method ${entry.method}.');
}

String _readDocxText(Uint8List bytes) {
  final entries = _readZipEntries(bytes);
  _ZipEntry? docEntry;
  for (final e in entries) {
    if (e.name == 'word/document.xml') {
      docEntry = e;
      break;
    }
  }
  if (docEntry == null) {
    throw const FormatException('DOCX file has no word/document.xml part.');
  }
  final xmlBytes = _extractZipEntry(bytes, docEntry);
  final xml = utf8.decode(xmlBytes, allowMalformed: true);
  final withBreaks = xml
      .replaceAll('<w:tab/>', ' ')
      .replaceAll('<w:br/>', '\n')
      .replaceAll('</w:p>', '\n')
      .replaceAll('</w:tr>', '\n');
  final text = _decodeEntities(withBreaks.replaceAll(RegExp(r'<[^>]+>'), ''));
  return text
      .split('\n')
      .map((line) => line.replaceAll(RegExp(r'\s+'), ' ').trim())
      .where((line) => line.isNotEmpty)
      .join('\n');
}

String _extractPdfOperators(String text) {
  final parts = <String>[];
  final units = text.codeUnits;
  final cur = StringBuffer();
  var i = 0;
  while (i < units.length) {
    if (units[i] == 0x28) {
      var depth = 1;
      final s = StringBuffer();
      i++;
      while (i < units.length && depth > 0) {
        final c = units[i];
        if (c == 0x5C && i + 1 < units.length) {
          final n = units[i + 1];
          if (n == 0x6E || n == 0x72 || n == 0x74) {
            s.write(' ');
          } else if (n == 0x28 || n == 0x29 || n == 0x5C) {
            s.writeCharCode(n);
          } else {
            s.writeCharCode(n);
          }
          i += 2;
          continue;
        }
        if (c == 0x28) {
          depth++;
          s.write('(');
        } else if (c == 0x29) {
          depth--;
          if (depth > 0) s.write(')');
        } else {
          s.writeCharCode(c);
        }
        i++;
      }
      final cleaned = s.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
      if (cleaned.isNotEmpty) {
        if (cur.isNotEmpty) cur.write(' ');
        cur.write(cleaned);
      }
    } else if (units[i] == 0x45 && i + 1 < units.length && units[i + 1] == 0x54) {
      if (cur.isNotEmpty) {
        parts.add(cur.toString());
        cur.clear();
      }
      i++;
    } else {
      i++;
    }
  }
  if (cur.isNotEmpty) parts.add(cur.toString());
  return parts.join('\n');
}

String _readPdfText(Uint8List bytes) {
  final latin1Text = latin1.decode(bytes.map((b) => b & 0xFF).toList());
  final chunks = <String>[];
  var i = 0;
  while (true) {
    final pos = latin1Text.indexOf('stream', i);
    if (pos < 0) break;
    var dataStart = pos + 6;
    if (dataStart < bytes.length && bytes[dataStart] == 13) dataStart++;
    if (dataStart < bytes.length && bytes[dataStart] == 10) dataStart++;
    final endIdx = latin1Text.indexOf('endstream', dataStart);
    if (endIdx < 0) break;
    final dictStart = latin1Text.lastIndexOf('<<', pos);
    final dict = dictStart >= 0 ? latin1Text.substring(dictStart, pos) : '';
    final data = bytes.sublist(dataStart, endIdx);
    if (dict.contains('/FlateDecode')) {
      try {
        final inflated = ZLibDecoder().convert(data);
        final text = _extractPdfOperators(latin1.decode(inflated, allowInvalid: true));
        if (text.isNotEmpty) chunks.add(text);
      } catch (_) {}
    } else if (!dict.contains('/Image') &&
        !dict.contains('/DCTDecode') &&
        !dict.contains('/JPXDecode')) {
      final text = _extractPdfOperators(latin1.decode(data, allowInvalid: true));
      if (text.isNotEmpty) chunks.add(text);
    }
    i = endIdx + 9;
  }
  var collected = chunks.join('\n').trim();
  if (collected.isEmpty) {
    collected = _extractPdfOperators(latin1Text).trim();
  }
  if (collected.isEmpty) {
    throw const FormatException('No extractable text found in PDF. The file may be a scanned image.');
  }
  return collected;
}
