import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';

class BackupSnapshot {
  final Directory directory;
  final DateTime createdAt;
  final bool external;

  const BackupSnapshot({
    required this.directory,
    required this.createdAt,
    required this.external,
  });
}

class LocalDataProtection {
  static const int _retainedSnapshots = 50;
  static Future<void> _writeQueue = Future<void>.value();
  static String? lastWarning;

  static Directory get localBackupRoot => Directory(
    '${Directory.current.path}${Platform.pathSeparator}careline_backups',
  );

  static File get _settingsFile => File(
    '${Directory.current.path}${Platform.pathSeparator}careline_backup_config.json',
  );

  static Directory _externalBackupRoot(String path) =>
      Directory('$path${Platform.pathSeparator}careline_backups');

  static Future<String?> externalBackupPath() async {
    try {
      if (!await _settingsFile.exists()) return null;
      final data = jsonDecode(await _settingsFile.readAsString());
      final path = data is Map ? data['externalPath'] : null;
      return path is String && path.trim().isNotEmpty ? path.trim() : null;
    } catch (_) {
      return null;
    }
  }

  static Future<void> setExternalBackupPath(String? path) async {
    final normalized = path?.trim() ?? '';
    if (normalized.isNotEmpty) {
      final folder = Directory(normalized);
      await folder.create(recursive: true);
      final probe = File(
        '${folder.path}${Platform.pathSeparator}.careline_write_check',
      );
      await probe.writeAsString('ok', flush: true);
      await probe.delete();
    }
    await _settingsFile.writeAsString(
      jsonEncode({'externalPath': normalized.isEmpty ? null : normalized}),
      flush: true,
    );
    lastWarning = null;
  }

  static Future<void> writeJson(
    File target,
    String contents, {
    List<File> relatedFiles = const [],
  }) {
    final operation = _writeQueue.then((_) async {
      final files = <File>{...relatedFiles, target}.toList();
      await _writeJsonNow(target, contents, files);
    });
    _writeQueue = operation.catchError((_) {});
    return operation;
  }

  static Future<void> _writeJsonNow(
    File target,
    String contents,
    List<File> filesToSnapshot, {
    bool snapshotAroundWrite = true,
  }) async {
    await target.parent.create(recursive: true);
    if (snapshotAroundWrite && await target.exists()) {
      await createBackupSet(filesToSnapshot);
    }

    final stamp = DateTime.now().microsecondsSinceEpoch;
    final temporary = File('${target.path}.$stamp.tmp');
    final previous = File('${target.path}.previous');
    await temporary.writeAsString(contents, flush: true);

    if (await target.exists()) {
      if (await previous.exists()) await previous.delete();
      await target.rename(previous.path);
    }
    try {
      await temporary.rename(target.path);
      if (await previous.exists()) await previous.delete();
    } catch (_) {
      if (!await target.exists() && await previous.exists()) {
        await previous.rename(target.path);
      }
      rethrow;
    } finally {
      if (await temporary.exists()) await temporary.delete();
    }
    if (snapshotAroundWrite) {
      try {
        await createBackupSet(filesToSnapshot);
      } catch (error) {
        lastWarning =
            'The save completed, but its newest backup failed: $error';
      }
    }
  }

  static Future<Directory?> createBackupSet(
    List<File> sources, {
    bool mirrorExternal = true,
  }) async {
    final existing = <File>[];
    for (final source in sources) {
      if (await source.exists() &&
          !existing.any((x) => x.path == source.path)) {
        existing.add(source);
      }
    }
    if (existing.isEmpty) return null;

    await localBackupRoot.create(recursive: true);
    final now = DateTime.now().toUtc();
    final stamp = now.toIso8601String().replaceAll(RegExp(r'[^0-9TZ]'), '');
    final folderName = 'backup_$stamp';
    final snapshot = Directory(
      '${localBackupRoot.path}${Platform.pathSeparator}$folderName',
    );
    await snapshot.create();
    final names = <String>[];
    final checksums = <String, String>{};
    for (final source in existing) {
      final name = source.uri.pathSegments.last;
      final copied = await source.copy(
        '${snapshot.path}${Platform.pathSeparator}$name',
      );
      names.add(name);
      checksums[name] = await _sha256(await copied.readAsBytes());
    }
    await File('${snapshot.path}${Platform.pathSeparator}manifest.json')
        .writeAsString(
          jsonEncode({
            'createdAt': now.toIso8601String(),
            'files': names,
            'sha256': checksums,
          }),
          flush: true,
        );

    lastWarning = null;
    if (mirrorExternal) {
      final external = await externalBackupPath();
      if (external != null) {
        try {
          final destination = Directory(
            '${_externalBackupRoot(external).path}${Platform.pathSeparator}$folderName',
          );
          await destination.parent.create(recursive: true);
          await _copyDirectory(snapshot, destination);
          await _prune(_externalBackupRoot(external));
        } catch (error) {
          lastWarning =
              'Local backup succeeded, but the external backup could not be written: $error';
        }
      }
    }
    await _prune(localBackupRoot);
    return snapshot;
  }

  static Future<void> createManualBackup(List<File> sources) {
    final operation = _writeQueue.then((_) async {
      final snapshot = await createBackupSet(sources);
      if (snapshot == null) {
        throw const FileSystemException(
          'No saved data files are available to back up.',
        );
      }
    });
    _writeQueue = operation.catchError((_) {});
    return operation;
  }

  static Future<List<BackupSnapshot>> listBackupSets({
    bool includePartial = false,
  }) async {
    final roots = <(Directory, bool)>[(localBackupRoot, false)];
    final external = await externalBackupPath();
    if (external != null) {
      roots.add((_externalBackupRoot(external), true));
    }
    final snapshots = <BackupSnapshot>[];
    for (final (root, isExternal) in roots) {
      if (!await root.exists()) continue;
      await for (final entity in root.list(followLinks: false)) {
        if (entity is! Directory || !entity.path.contains('backup_')) continue;
        var created = entity.statSync().modified;
        try {
          final manifest = File(
            '${entity.path}${Platform.pathSeparator}manifest.json',
          );
          if (!await manifest.exists()) continue;
          final data = jsonDecode(await manifest.readAsString());
          if (data is! Map || data['createdAt'] is! String) continue;
          final files = Set<String>.from(data['files'] ?? []);
          if (!includePartial &&
              (!files.contains('hospital_data.json') ||
                  !files.contains('security_lab_demo.json'))) {
            continue;
          }
          created = DateTime.parse(data['createdAt']);
        } catch (_) {
          continue;
        }
        snapshots.add(
          BackupSnapshot(
            directory: entity,
            createdAt: created,
            external: isExternal,
          ),
        );
      }
    }
    snapshots.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return snapshots;
  }

  static Future<void> restoreBackupSet(Directory snapshot, List<File> targets) {
    final operation = _writeQueue.then((_) async {
      final restored = <(File, String)>[];
      final manifest = File(
        '${snapshot.path}${Platform.pathSeparator}manifest.json',
      );
      if (!await manifest.exists()) {
        throw const FileSystemException('The backup manifest is missing.');
      }
      final manifestData = jsonDecode(await manifest.readAsString());
      final names = manifestData is Map
          ? Set<String>.from(manifestData['files'] ?? [])
          : <String>{};
      for (final target in targets) {
        final name = target.uri.pathSegments.last;
        if (!names.contains(name)) {
          throw FileSystemException('The backup is missing $name.');
        }
        final source = File('${snapshot.path}${Platform.pathSeparator}$name');
        if (!await source.exists()) continue;
        final contents = await source.readAsString();
        jsonDecode(contents); // Validate before replacing any live file.
        if (!await _matchesChecksum(source, manifestData, name)) {
          throw FileSystemException('Backup integrity check failed for $name.');
        }
        restored.add((target, contents));
      }
      if (restored.isEmpty) {
        throw const FileSystemException(
          'The selected backup has no usable data files.',
        );
      }

      await createBackupSet(targets);
      for (final (target, contents) in restored) {
        await _writeJsonNow(
          target,
          contents,
          targets,
          snapshotAroundWrite: false,
        );
      }
      await createBackupSet(targets);
    });
    _writeQueue = operation.catchError((_) {});
    return operation;
  }

  static Future<bool> restoreNewestValid(File target) async {
    final previous = File('${target.path}.previous');
    if (await _isValidJson(previous)) {
      await _writeJsonNow(target, await previous.readAsString(), [target]);
      return true;
    }
    final snapshots = await listBackupSets(includePartial: true);
    for (final snapshot in snapshots) {
      final candidate = File(
        '${snapshot.directory.path}${Platform.pathSeparator}${target.uri.pathSegments.last}',
      );
      final manifest = File(
        '${snapshot.directory.path}${Platform.pathSeparator}manifest.json',
      );
      if (await _isValidJson(candidate) &&
          await _matchesChecksum(
            candidate,
            jsonDecode(await manifest.readAsString()),
            target.uri.pathSegments.last,
          )) {
        await _writeJsonNow(target, await candidate.readAsString(), [target]);
        return true;
      }
    }
    return false;
  }

  static Future<bool> _isValidJson(File file) async {
    try {
      if (!await file.exists()) return false;
      jsonDecode(await file.readAsString());
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> _matchesChecksum(
    File file,
    dynamic manifest,
    String name,
  ) async {
    if (manifest is! Map || manifest['sha256'] is! Map) return true;
    final expected = (manifest['sha256'] as Map)[name];
    if (expected is! String) return false;
    return await _sha256(await file.readAsBytes()) == expected;
  }

  static Future<String> _sha256(List<int> bytes) async {
    final digest = await Sha256().hash(bytes);
    return digest.bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  static Future<void> _copyDirectory(
    Directory source,
    Directory destination,
  ) async {
    await destination.create(recursive: true);
    await for (final entity in source.list(followLinks: false)) {
      final name = entity.uri.pathSegments.last;
      final path = '${destination.path}${Platform.pathSeparator}$name';
      if (entity is File) {
        await entity.copy(path);
      } else if (entity is Directory) {
        await _copyDirectory(entity, Directory(path));
      }
    }
  }

  static Future<void> _prune(Directory root) async {
    if (!await root.exists()) return;
    final folders = <Directory>[];
    await for (final entity in root.list(followLinks: false)) {
      if (entity is Directory && entity.path.contains('backup_')) {
        folders.add(entity);
      }
    }
    folders.sort(
      (a, b) => b.statSync().modified.compareTo(a.statSync().modified),
    );
    for (final old in folders.skip(_retainedSnapshots)) {
      await old.delete(recursive: true);
    }
  }
}
