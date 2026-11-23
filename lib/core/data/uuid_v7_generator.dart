import 'package:uuid/uuid.dart';

import '../domain/id_generator.dart';

final class UuidV7Generator implements IdGenerator {
  const UuidV7Generator();

  @override
  String next() => const Uuid().v7();
}
