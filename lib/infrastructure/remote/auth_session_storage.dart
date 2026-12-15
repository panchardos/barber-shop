class StoredAuthSession {
  final String token;
  final DateTime expiresAt;

  const StoredAuthSession({required this.token, required this.expiresAt});
}

abstract class AuthSessionStorage {
  StoredAuthSession? read();

  void write(StoredAuthSession session);

  void clear();
}

class MemoryAuthSessionStorage implements AuthSessionStorage {
  StoredAuthSession? _session;

  @override
  StoredAuthSession? read() => _session;

  @override
  void write(StoredAuthSession session) {
    _session = session;
  }

  @override
  void clear() {
    _session = null;
  }
}
