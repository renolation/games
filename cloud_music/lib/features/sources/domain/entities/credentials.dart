sealed class Credentials {
  const Credentials();

  /// Không in ra mật khẩu khi lỡ ghi log.
  @override
  String toString() => 'Credentials(hidden)';
}

class PasswordCredentials extends Credentials {
  const PasswordCredentials({required this.userName, required this.password});

  final String userName;
  final String password;
}

class ApiKeyCredentials extends Credentials {
  const ApiKeyCredentials(this.apiKey);

  final String apiKey;
}
