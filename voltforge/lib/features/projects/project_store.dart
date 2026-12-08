import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../editor/domain/circuit.dart';
import 'circuit_codec.dart';

class SavedProject {
  final String id, name;
  final DateTime updated;
  final Circuit circuit;
  const SavedProject(this.id, this.name, this.updated, this.circuit);
}

class ProjectStore {
  final Directory? directory;
  const ProjectStore({this.directory});
  Future<Directory> _dir() async {
    final d =
        directory ??
        Directory(
          '${(await getApplicationDocumentsDirectory()).path}/voltforge',
        );
    return d.create(recursive: true);
  }

  Future<List<SavedProject>> list() async {
    final d = await _dir(), out = <SavedProject>[];
    await for (final f in d.list()) {
      if (f is! File || !f.path.endsWith('.json')) continue;
      final j = jsonDecode(await f.readAsString()) as Map;
      out.add(
        SavedProject(
          j['id'] as String,
          j['name'] as String,
          DateTime.parse(j['updated'] as String),
          CircuitCodec.decode(jsonEncode(j['circuit'])),
        ),
      );
    }
    out.sort((a, b) => b.updated.compareTo(a.updated));
    return out;
  }

  Future<void> save(String name, Circuit c) async {
    final d = await _dir(), id = const Uuid().v4();
    final payload = jsonEncode({
      'id': id,
      'name': name,
      'updated': DateTime.now().toUtc().toIso8601String(),
      'circuit': jsonDecode(CircuitCodec.encode(c)),
    });
    final temp = File('${d.path}/$id.tmp');
    await temp.writeAsString(payload, flush: true);
    await temp.rename('${d.path}/$id.json');
  }

  Future<void> remove(String id) async {
    if (!RegExp(r'^[a-fA-F0-9-]{36}$').hasMatch(id))
      throw const FormatException('Invalid project ID');
    final d = await _dir();
    await File('${d.path}/$id.json').delete();
  }
}
