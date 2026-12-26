/// Trỏ tới một ảnh bìa của một nguồn.
class CoverRef {
  const CoverRef(this.accountId, this.coverId);

  final String accountId;
  final String coverId;

  static CoverRef? of(String accountId, String? coverId) =>
      coverId == null || coverId.isEmpty ? null : CoverRef(accountId, coverId);

  @override
  bool operator ==(Object other) =>
      other is CoverRef &&
      other.accountId == accountId &&
      other.coverId == coverId;

  @override
  int get hashCode => Object.hash(accountId, coverId);
}

enum CoverSize {
  thumb(300),
  full(900);

  const CoverSize(this.pixels);

  final int pixels;
}
