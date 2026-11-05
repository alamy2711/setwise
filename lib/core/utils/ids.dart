import 'package:uuid/uuid.dart';

const _uuid = Uuid();

/// A new UUIDv7 for user data (D2). Time-ordered, so inserts keep index locality.
String newId() => _uuid.v7();
