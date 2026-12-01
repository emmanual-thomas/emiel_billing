import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../db/database_helper.dart';

class BackupRepository {
  BackupRepository(this._dbHelper);

  final DatabaseHelper _dbHelper;

  Future<File> exportBackupToFile() async {
    final json = await _dbHelper.exportBackupJson();
    final dir = await getApplicationDocumentsDirectory();
    final backupsDir = Directory(p.join(dir.path, 'backups'));
    if (!await backupsDir.exists()) {
      await backupsDir.create(recursive: true);
    }
    final timestamp = DateTime.now()
        .toIso8601String()
        .replaceAll(':', '-')
        .split('.')
        .first;
    final file = File(p.join(backupsDir.path, 'emiel_backup_$timestamp.json'));
    await file.writeAsString(json);
    return file;
  }

  Future<void> restoreFromFile(File file) async {
    final content = await file.readAsString();
    await _dbHelper.restoreBackupJson(content);
  }
}
