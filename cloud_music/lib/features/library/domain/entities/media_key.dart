/// Khóa của mọi bản ghi trong thư viện. Hai nguồn có thể trùng id, nên id
/// không bao giờ đứng một mình.
class MediaKey {
  const MediaKey(this.accountId, this.id);

  /// Nhạc trong máy dùng một mã cố định, không có dòng nào trong bảng
  /// `accounts`. Mã của server luôn dài hơn nên không trùng được.
  static const localAccountId = 'local';

  final String accountId;
  final String id;

  bool get isLocal => accountId == localAccountId;

  @override
  bool operator ==(Object other) =>
      other is MediaKey && other.accountId == accountId && other.id == id;

  @override
  int get hashCode => Object.hash(accountId, id);

  @override
  String toString() => '$accountId/$id';
}
