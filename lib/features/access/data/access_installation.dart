import 'dart:io';

import 'package:path/path.dart' as p;

import '../../../core/domain/clock.dart';
import '../domain/access_policy.dart';
import 'local_access_service.dart';

/// Open only while holding Mikiosk's existing exclusive process lock. The
/// independent installation marker detects accidental deletion or replacement
/// of the security database, including after a commercial restore/reset.
LocalAccessService openAccessInstallation(Directory root, Clock clock) {
  final marker = File(p.join(root.path, 'access-installation.id'));
  final temporary = File('${marker.path}.tmp');
  final temporaryType = FileSystemEntity.typeSync(
    temporary.path,
    followLinks: false,
  );
  final markerType = FileSystemEntity.typeSync(marker.path, followLinks: false);
  final databaseType = FileSystemEntity.typeSync(
    p.join(root.path, LocalAccessService.fileName),
    followLinks: false,
  );
  if ((markerType != FileSystemEntityType.notFound &&
          markerType != FileSystemEntityType.file) ||
      (databaseType != FileSystemEntityType.notFound &&
          databaseType != FileSystemEntityType.file) ||
      ((markerType == FileSystemEntityType.file ||
              temporaryType != FileSystemEntityType.notFound) &&
          databaseType != FileSystemEntityType.file)) {
    throw const AccessException(AccessIssue.unavailable);
  }
  final service = databaseType == FileSystemEntityType.file
      ? LocalAccessService.open(root, clock)
      : _createInstallationDatabase(root, clock);
  try {
    if (markerType == FileSystemEntityType.file) {
      if (marker.lengthSync() != 36 ||
          marker.readAsStringSync() != service.installationId) {
        throw const AccessException(AccessIssue.unavailable);
      }
    } else {
      // Root is exclusively locked; publish a complete marker atomically.
      final type = temporaryType;
      if (type == FileSystemEntityType.file) {
        if (temporary.lengthSync() != 36 ||
            temporary.readAsStringSync() != service.installationId) {
          throw const AccessException(AccessIssue.unavailable);
        }
      } else if (type == FileSystemEntityType.notFound) {
        temporary.writeAsStringSync(service.installationId, flush: true);
      } else {
        throw const AccessException(AccessIssue.unavailable);
      }
      temporary.renameSync(marker.path);
    }
    return service;
  } catch (_) {
    service.close();
    rethrow;
  }
}

LocalAccessService _createInstallationDatabase(Directory root, Clock clock) {
  final stage = root.createTempSync('.access-init-');
  try {
    final created = LocalAccessService.create(stage, clock);
    created.close();
    File(p.join(stage.path, LocalAccessService.fileName))
        .renameSync(p.join(root.path, LocalAccessService.fileName));
    return LocalAccessService.open(root, clock);
  } finally {
    stage.deleteSync(recursive: true);
  }
}
