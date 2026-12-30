import 'dart:convert';

import '../../../core/storage/key_value_store.dart';
import '../../../core/utils/json_reader.dart';
import '../domain/services/store_gateway.dart';

/// Cửa hàng giả trong máy: không trừ tiền, không dùng mạng. Biên nhận được giữ
/// ngoài file lưu của game, như một cửa hàng thật, nên tắt app giữa chừng hay
/// chơi lại từ đầu vẫn hỏi lại được.
class FakeStore implements StoreGateway {
  FakeStore(this._store, {required this._isPermanent});

  static const key = 'store.fake';

  final KeyValueStore _store;
  final bool Function(String productId) _isPermanent;

  /// Câu trả lời của lần mua kế tiếp, để thử các trường hợp lỗi. Sau khi dùng
  /// thì trở lại [StoreAnswer.paid].
  StoreAnswer next = StoreAnswer.paid;

  @override
  Future<({StoreAnswer answer, StoreReceipt? receipt})> buy({
    required String purchaseId,
    required String productId,
    required int price,
  }) async {
    final answer = next;
    next = StoreAnswer.paid;
    if (answer == StoreAnswer.cancelled) return (answer: answer, receipt: null);
    final receipt = (
      purchaseId: purchaseId,
      productId: productId,
      token: 'thu-$purchaseId',
    );
    // Ghi trước khi trả lời: mất mạng sau bước này là "đã trừ tiền".
    _write([..._read(), (receipt: receipt, isFinished: false)]);
    return (
      answer: answer,
      receipt: answer == StoreAnswer.paid ? receipt : null,
    );
  }

  @override
  Future<List<StoreReceipt>> unfinished() async => [
    for (final it in _read())
      if (!it.isFinished) it.receipt,
  ];

  @override
  Future<List<StoreReceipt>> owned() async => [
    for (final it in _read())
      if (_isPermanent(it.receipt.productId)) it.receipt,
  ];

  @override
  Future<void> finish(StoreReceipt receipt) async => _write([
    for (final it in _read())
      it.receipt.purchaseId == receipt.purchaseId
          ? (receipt: it.receipt, isFinished: true)
          : it,
  ]);

  void clear() => _store.remove(key);

  List<({StoreReceipt receipt, bool isFinished})> _read() {
    final raw = _store.read(key);
    if (raw is! String) return const [];
    final Object? json;
    try {
      json = jsonDecode(raw);
    } on FormatException {
      return const [];
    }
    if (json is! Map<String, Object?>) return const [];
    return [
      for (final it in json.readList<Map<String, Object?>>('receipts'))
        if ((it.readString('id'), it.readString('product')) case (
          final id?,
          final product?,
        ))
          (
            receipt: (purchaseId: id, productId: product, token: 'thu-$id'),
            isFinished: it.readBool('finished', fallback: false),
          ),
    ];
  }

  void _write(List<({StoreReceipt receipt, bool isFinished})> all) =>
      _store.write(
        key,
        jsonEncode({
          'receipts': [
            for (final it in all)
              {
                'id': it.receipt.purchaseId,
                'product': it.receipt.productId,
                'finished': it.isFinished,
              },
          ],
        }),
      );
}

/// Bản thử: biên nhận nào cũng hợp lệ. Có máy chủ thì thay bằng bản hỏi nó.
class TrustingVerifier implements PurchaseVerifier {
  const TrustingVerifier();

  @override
  Future<bool> isValid(StoreReceipt receipt) async => true;
}
