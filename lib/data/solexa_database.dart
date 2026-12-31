import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../models/solexa_models.dart';

class MobileAuditRecord {
  const MobileAuditRecord({
    required this.seq,
    required this.timestamp,
    required this.actor,
    required this.action,
    required this.targetId,
    required this.detail,
    required this.prevHash,
    required this.entryHash,
  });

  final int seq;
  final String timestamp;
  final String actor;
  final String action;
  final String targetId;
  final String detail;
  final String prevHash;
  final String entryHash;
}

class SolexaMobileDatabase {
  Database? _db;

  Future<Database> _open() async {
    if (_db != null) return _db!;
    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, 'solexa_mobile.db');
    _db = await openDatabase(
      fullPath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE investigations (
            id TEXT PRIMARY KEY,
            payload_json TEXT NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE sources (
            id TEXT PRIMARY KEY,
            investigation_id TEXT,
            content_sha256 TEXT,
            payload_json TEXT NOT NULL,
            created_at TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE policy_rules (
            id TEXT PRIMARY KEY,
            priority INTEGER NOT NULL,
            payload_json TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE audit_log (
            seq INTEGER PRIMARY KEY AUTOINCREMENT,
            timestamp TEXT NOT NULL,
            actor TEXT NOT NULL,
            action TEXT NOT NULL,
            target_id TEXT NOT NULL,
            detail TEXT NOT NULL,
            prev_hash TEXT NOT NULL,
            entry_hash TEXT NOT NULL
          )
        ''');
      },
    );
    return _db!;
  }

  Future<void> upsertInvestigation(Investigation inv) async {
    final db = await _open();
    await db.insert(
      'investigations',
      {
        'id': inv.id,
        'payload_json': jsonEncode(inv.toJson()),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> upsertSource(EvidenceSource src) async {
    final db = await _open();
    await db.insert(
      'sources',
      {
        'id': src.id,
        'investigation_id': src.investigationId ?? '',
        'content_sha256': src.contentSha256 ?? '',
        'payload_json': jsonEncode(src.toJson()),
        'created_at': src.retrievedAt,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<MobileAuditRecord> appendAudit({
    required String actor,
    required String action,
    required String targetId,
    required String detail,
  }) async {
    final db = await _open();
    final rows = await db.query(
      'audit_log',
      columns: ['entry_hash'],
      orderBy: 'seq DESC',
      limit: 1,
    );
    final prevHash = rows.isNotEmpty
        ? (rows.first['entry_hash'] as String)
        : ('0' * 64);
    final timestamp = DateTime.now().toUtc().toIso8601String();
    final raw = '$prevHash|$timestamp|$actor|$action|$targetId|$detail';
    final entryHash = sha256.convert(utf8.encode(raw)).toString();
    final seq = await db.insert('audit_log', {
      'timestamp': timestamp,
      'actor': actor,
      'action': action,
      'target_id': targetId,
      'detail': detail,
      'prev_hash': prevHash,
      'entry_hash': entryHash,
    });
    return MobileAuditRecord(
      seq: seq,
      timestamp: timestamp,
      actor: actor,
      action: action,
      targetId: targetId,
      detail: detail,
      prevHash: prevHash,
      entryHash: entryHash,
    );
  }

  Future<bool> verifyAuditChain() async {
    final db = await _open();
    final rows = await db.query('audit_log', orderBy: 'seq ASC');
    var expectedPrev = '0' * 64;
    for (final row in rows) {
      final prevHash = row['prev_hash'] as String;
      final timestamp = row['timestamp'] as String;
      final actor = row['actor'] as String;
      final action = row['action'] as String;
      final targetId = row['target_id'] as String;
      final detail = row['detail'] as String;
      final entryHash = row['entry_hash'] as String;
      if (prevHash != expectedPrev) return false;
      final recomputed = sha256
          .convert(utf8.encode('$prevHash|$timestamp|$actor|$action|$targetId|$detail'))
          .toString();
      if (recomputed != entryHash) return false;
      expectedPrev = entryHash;
    }
    return true;
  }

  Future<List<Investigation>> loadInvestigations() async {
    final db = await _open();
    final rows = await db.query('investigations', orderBy: 'updated_at DESC');
    final out = <Investigation>[];
    for (final row in rows) {
      try {
        out.add(
          Investigation.fromJson(
            jsonDecode(row['payload_json'] as String) as Map<String, dynamic>,
          ),
        );
      } catch (_) {}
    }
    return out;
  }

  Future<List<EvidenceSource>> loadSources() async {
    final db = await _open();
    final rows = await db.query('sources', orderBy: 'created_at DESC');
    final out = <EvidenceSource>[];
    for (final row in rows) {
      try {
        out.add(
          EvidenceSource.fromJson(
            jsonDecode(row['payload_json'] as String) as Map<String, dynamic>,
          ),
        );
      } catch (_) {}
    }
    return out;
  }

  Future<void> deleteInvestigation(String id) async {
    final db = await _open();
    await db.delete('investigations', where: 'id = ?', whereArgs: [id]);
    await db.delete('sources', where: 'investigation_id = ?', whereArgs: [id]);
  }

  Future<void> upsertPolicyRule(SourcePolicyRule rule) async {
    final db = await _open();
    await db.insert(
      'policy_rules',
      {
        'id': rule.id,
        'priority': rule.priority,
        'payload_json': jsonEncode(rule.toJson()),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deletePolicyRule(String id) async {
    final db = await _open();
    await db.delete('policy_rules', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<SourcePolicyRule>> loadPolicyRules() async {
    final db = await _open();
    final rows = await db.query('policy_rules', orderBy: 'priority ASC');
    final out = <SourcePolicyRule>[];
    for (final row in rows) {
      try {
        out.add(
          SourcePolicyRule.fromJson(
            jsonDecode(row['payload_json'] as String) as Map<String, dynamic>,
          ),
        );
      } catch (_) {}
    }
    return out;
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}
