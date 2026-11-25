import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/core/domain/app_preferences.dart';
import 'package:mikiosk/features/app_settings/data/file_app_preferences_repository.dart';

void main() {
  late Directory directory;
  late File primary;
  late FileAppPreferencesRepository repository;
  const preferences = AppPreferences(language: AppLanguagePreference.pt);

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('mikiosk-preferences-');
    primary = File('${directory.path}/mikiosk-preferences-v1.json');
    repository = FileAppPreferencesRepository(directory: directory);
  });

  tearDown(() async {
    await directory.delete(recursive: true);
  });

  test(
    'oversized preferences are rejected without discarding the file',
    () async {
      final handle = await primary.open(mode: FileMode.write);
      try {
        await handle.truncate(FileAppPreferencesRepository.maxBytes + 1);
      } finally {
        await handle.close();
      }
      await expectLater(repository.load(), throwsFormatException);
      expect(await primary.exists(), isTrue);
    },
  );

  test('an interrupted replacement recovers a valid missing primary', () async {
    final recovery = File('${primary.path}.recovery');
    await recovery.writeAsString(jsonEncode(preferences.toJson()));
    expect(await repository.load(), preferences);
    expect(await primary.exists(), isTrue);
    expect(await recovery.exists(), isFalse);
  });

  test('a corrupt existing primary is not overwritten automatically', () async {
    final recovery = File('${primary.path}.recovery');
    await recovery.writeAsString(jsonEncode(preferences.toJson()));
    await primary.writeAsString('broken');
    await expectLater(repository.load(), throwsFormatException);
    expect(await primary.readAsString(), 'broken');
    expect(await recovery.exists(), isTrue);
    await repository.save(preferences);
    expect(await repository.load(), preferences);
  });

  test('a normal update preserves a readable committed primary', () async {
    await repository.save(preferences);
    const next = AppPreferences(language: AppLanguagePreference.es);
    await repository.save(next);
    expect(await repository.load(), next);
    expect(await File('${primary.path}.tmp').exists(), isFalse);
    expect(await File('${primary.path}.recovery').exists(), isFalse);
  });
}
