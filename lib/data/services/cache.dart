import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';

import '../models/wire.dart';

class Cache extends GeneratedDatabase {
  Cache(super.executor, {required this.directory, required this.downloads});
  final Directory directory, downloads;

  @override
  int get schemaVersion => 1;
  @override
  Iterable<TableInfo<Table, Object?>> get allTables => const [];
  @override
  MigrationStrategy get migration => MigrationStrategy(
    beforeOpen: (_) async {
      await customStatement('PRAGMA secure_delete=ON');
      await customStatement(
        'CREATE TABLE IF NOT EXISTS records (section TEXT, key TEXT, value TEXT NOT NULL, PRIMARY KEY(section,key))',
      );
    },
  );

  Future<void> put(String section, String key, Json value) => customStatement(
    'INSERT INTO records VALUES(?,?,?) ON CONFLICT(section,key) DO UPDATE SET value=excluded.value',
    [section, key, jsonEncode(value)],
  );

  Future<void> remove(String section, String key) => customStatement(
    'DELETE FROM records WHERE section=? AND key=?',
    [section, key],
  );

  Future<Map<String, Json>> read(String section) async {
    final rows = await customSelect(
      'SELECT key,value FROM records WHERE section=? ORDER BY rowid',
      variables: [Variable.withString(section)],
    ).get();
    return {
      for (final row in rows)
        row.read<String>('key'): decodeObject(row.read<String>('value')),
    };
  }

  Future<Map<Thread, List<int>>> inventory() async {
    final rows = await customSelect(
      "SELECT key FROM records WHERE section='turns'",
    ).get();
    final result = <Thread, List<int>>{};
    for (final row in rows) {
      final parts = row.read<String>('key').split('/').map(int.parse).toList();
      result
          .putIfAbsent((member: parts[0], conversation: parts[1]), () => [])
          .add(parts[2]);
    }
    return result;
  }

  Future<Json?> record(String section, String key) async {
    final row = await customSelect(
      'SELECT value FROM records WHERE section=? AND key=?',
      variables: [Variable.withString(section), Variable.withString(key)],
    ).getSingleOrNull();
    return row == null ? null : decodeObject(row.read<String>('value'));
  }

  Future<List<Turn>> page(Thread thread, {int? before, int? around}) async {
    final rows = await customSelect(
      r'''SELECT value FROM records WHERE section='turns' AND key GLOB ?
        AND (? IS NULL OR json_extract(value, '$.id') < ?)
        AND (? IS NULL OR json_extract(value, '$.id') <= ?)
        ORDER BY json_extract(value, '$.id') DESC LIMIT 50''',
      variables: [
        Variable.withString('${thread.key}/*'),
        Variable<int>(before),
        Variable<int>(before),
        Variable<int>(around),
        Variable<int>(around),
      ],
    ).get();
    return [
      for (final row in rows.reversed)
        Turn(decodeObject(row.read<String>('value'))),
    ];
  }

  Future<List<Turn>> search(String query) async {
    final rows = await customSelect(
      r'''SELECT value FROM records WHERE section='turns' AND (
        instr(lower(json_extract(value,'$.question')),?1)>0 OR
        instr(lower(json_extract(value,'$.text')),?1)>0 OR
        EXISTS(SELECT 1 FROM json_each(records.value,'$.messages') AS m
               WHERE instr(lower(json_extract(m.value,'$.text')),?1)>0))
        ORDER BY json_extract(value,'$.id') DESC''',
      variables: [Variable.withString(query)],
    ).get();
    return [
      for (final row in rows) Turn(decodeObject(row.read<String>('value'))),
    ];
  }

  Future<void> clear() async {
    await customStatement('DELETE FROM records');
    await customStatement('VACUUM');
    for (final folder in [Directory('${directory.path}/files'), downloads]) {
      if (await folder.exists()) await folder.delete(recursive: true);
    }
  }
}
