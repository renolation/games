import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core_di.dart';
import '../../core/storage/key_value_store.dart';
import '../../core/storage/prefixed_store.dart';
import '../../core/storage/save_document.dart';
import '../../core/utils/uuid.dart';
import 'account_di.dart';
import 'data/account_codecs.dart' as codecs;
import 'domain/entities/character.dart';
import 'domain/entities/device_accounts.dart';
import 'domain/entities/game_server.dart';
import 'domain/entities/save_clash.dart';
import 'domain/services/account_api.dart';
import 'domain/services/save_sync.dart';

class AccountState {
  const AccountState({
    this.device = const DeviceAccounts(),
    this.entries = const [],
    this.chosenId,
    this.playingId,
    this.clash,
    this.isBusy = false,
  });

  final DeviceAccounts device;
  final List<ServerEntry> entries;

  /// Server người chơi vừa chọn, chưa vào.
  final String? chosenId;

  /// Server đang chơi; null khi còn ở màn đăng nhập.
  final String? playingId;
  final SaveClash? clash;

  /// Đang chờ server. Trong lúc này không nhận việc khác.
  final bool isBusy;

  LocalAccount? get account => device.next;

  ServerEntry entryOf(String serverId) => entries.firstWhere(
    (it) => it.server.id == serverId,
    orElse: () => (server: GameServer.first, character: null),
  );

  /// Chơi gần nhất, không có thì server mới nhất đang mở.
  String get suggestedId {
    bool isKnown(String? id) => entries.any((it) => it.server.id == id);
    final last = account?.lastServerId;
    if (last != null && isKnown(last)) return last;
    final owned = entries.where((it) => it.character != null).firstOrNull;
    if (owned != null) return owned.server.id;
    return entries.where((it) => !it.server.isDown).lastOrNull?.server.id ??
        GameServer.first.id;
  }

  GameServer? get playing =>
      playingId == null ? null : entryOf(playingId!).server;

  ServerEntry get target => entryOf(chosenId ?? playingId ?? suggestedId);

  AccountState copyWith({
    DeviceAccounts? device,
    List<ServerEntry>? entries,
    String? Function()? chosenId,
    String? Function()? playingId,
    SaveClash? Function()? clash,
    bool? isBusy,
  }) => AccountState(
    device: device ?? this.device,
    entries: entries ?? this.entries,
    chosenId: chosenId == null ? this.chosenId : chosenId(),
    playingId: playingId == null ? this.playingId : playingId(),
    clash: clash == null ? this.clash : clash(),
    isBusy: isBusy ?? this.isBusy,
  );
}

/// Kết quả của một việc cần server.
enum AccountResult {
  done,

  /// Vào chơi được bản trên máy nhưng chưa nối được server.
  alone,

  /// Đang làm việc khác, không làm gì.
  busy,

  /// Hai bản tiến độ, xem [AccountState.clash].
  clash,
  offline,
  maintenance,
  appTooOld,
}

final accountProvider = NotifierProvider<AccountController, AccountState>(
  AccountController.new,
);

class AccountController extends Notifier<AccountState> {
  static const _deviceKey = 'account.device';
  static const _serversKey = 'account.servers';
  static const _playedKey = 'played.at';
  static const _keptKey = 'kept';

  /// Những gì thuộc về một nhân vật trong [playerStoreProvider], kể cả biên
  /// nhận của cửa hàng giả và ngày sao lưu.
  static const _movedKeys = [
    SaveDocument.mainKey,
    SaveDocument.backupKey,
    'store.fake',
    'backup.day',
  ];

  KeyValueStore get _root => ref.read(keyValueStoreProvider);
  AccountApi get _api => ref.read(accountApiProvider);
  DateTime get _now => ref.read(clockProvider)();

  /// Tài khoản mà phiên đăng nhập đang thuộc về. Không ghi lại, nên mỗi lần mở
  /// app đăng nhập lại một lần. Nhờ nó, đổi tài khoản không bao giờ ghi nhầm
  /// vào tài khoản trước.
  String? _sessionKey;

  @override
  AccountState build() {
    _sessionKey = null;
    final store = ref.watch(keyValueStoreProvider);
    final device = codecs.decodeDevice(store.read(_deviceKey));
    final servers = codecs.decodeServers(store.read(_serversKey));
    return AccountState(
      device: device,
      entries: [
        for (final server in servers.isEmpty ? [GameServer.first] : servers)
          (server: server, character: _localCharacter(device, server.id)),
      ],
    );
  }

  // Danh sách server

  void choose(String serverId) =>
      state = state.copyWith(chosenId: () => serverId);

  /// Mất mạng thì giữ danh sách cũ.
  Future<void> refresh() => _run(() async {
    final found = state.device.active == null
        ? await _api.servers()
        : await _asUser(_api.servers);
    if (!ref.mounted) return AccountResult.done;
    _root.write(
      _serversKey,
      codecs.encodeServers([for (final it in found) it.server]),
    );
    _setEntries(found);
    return AccountResult.done;
  });

  /// Nhân vật trên máy mới hơn bản server biết, nên được ưu tiên.
  void _setEntries(List<ServerEntry> entries) => state = state.copyWith(
    entries: [
      for (final (:server, :character) in entries)
        (
          server: server,
          character:
              _localCharacter(state.device, server.id) ??
              // Vừa chơi lại từ đầu thì coi như chưa có nhân vật.
              ((character?.isNamed ?? false) ? character : null),
        ),
    ],
  );

  void _refreshLocal() => _setEntries([
    for (final it in state.entries) (server: it.server, character: null),
  ]);

  // Vào chơi

  /// Vào server đang chọn. Lần đầu thì tạo luôn tài khoản ẩn danh. Mất mạng
  /// hoặc bảo trì thì vẫn chơi được nhân vật đã có trên máy.
  Future<AccountResult> play() => _run(() async {
    _ensureAccount();
    final serverId = state.target.server.id;
    final last = state.playingId;
    if (last != null && last != serverId) await _syncBeforeLeaving(last);
    var result = AccountResult.done;
    try {
      await _asUser(() => _api.enter(serverId));
      if (await _sync(serverId) == AccountResult.clash) {
        return AccountResult.clash;
      }
    } on AccountException catch (exception) {
      if (!_canPlayAlone(serverId, exception.error)) rethrow;
      result = AccountResult.alone;
    }
    if (!ref.mounted) return AccountResult.done;
    _notePlayed();
    _open(serverId);
    return result;
  });

  /// Không đồng bộ được thì thôi, lần vào sau sẽ làm tiếp.
  Future<void> _syncBeforeLeaving(String serverId) async {
    _notePlayed();
    try {
      await _asUser(() => _sync(serverId, canPull: false));
    } on AccountException {
      return;
    } finally {
      state = state.copyWith(clash: () => null);
    }
  }

  /// Chưa tải được nhân vật thì không tạo nhân vật trống đè lên. Riêng người
  /// chưa từng nối server thì chắc chắn chưa có gì trên đó.
  bool _canPlayAlone(String serverId, AccountError error) {
    final slot = _slot(state.device.active!, serverId);
    if (slot.read(SaveDocument.mainKey) != null) return true;
    return error == AccountError.offline && state.device.active?.user == null;
  }

  void _ensureAccount() {
    final account =
        state.device.next ??
        LocalAccount(key: newUuid().split('-').first, secret: newUuid());
    var device = state.device.use(account);
    _saveDevice(device);
    if (device.hasAdopted) return;
    // Bản cũ được chép chứ không dời, và chỉ ghi nhớ đã chép sau khi chép: tắt
    // app giữa chừng thì lần sau chép lại từ đầu.
    if (!SaveDocument(_root).isEmpty) {
      final slot = _slot(account, GameServer.first.id);
      for (final key in _movedKeys) {
        if (_root.read(key) case final value?) slot.write(key, value);
      }
      slot.write(_playedKey, _now.millisecondsSinceEpoch);
    }
    device = device.adopted();
    _saveDevice(device);
    _refreshLocal();
  }

  void _open(String serverId) {
    final account = state.device.active!;
    _saveDevice(state.device.use(account.copyWith(lastServerId: serverId)));
    final slot = _slot(account, serverId)
      ..write(_playedKey, _now.millisecondsSinceEpoch);
    final kept = codecs.decodeKept(slot.read(_keptKey));
    if (kept.any((it) => !it.isAlive(_now))) _saveKept(slot, kept);
    ref.read(scopeOpenerProvider)(account.scopeOf(serverId));
    state = state.copyWith(playingId: () => serverId, chosenId: () => null);
  }

  /// Rời nhân vật đang chơi, tiến trình của nó đã nằm trong ngăn riêng.
  void _leave() {
    _notePlayed();
    ref.read(scopeOpenerProvider)(null);
    state = state.copyWith(playingId: () => null, clash: () => null);
    _refreshLocal();
  }

  void _notePlayed() {
    final (account, serverId) = (state.device.active, state.playingId);
    if (account == null || serverId == null) return;
    _slot(account, serverId).write(_playedKey, _now.millisecondsSinceEpoch);
  }

  // Đồng bộ

  /// Đồng bộ nhân vật đang chơi. [canPull] tắt khi người chơi đang ở giữa việc
  /// khác, để tiến trình không bị thay dưới tay họ.
  Future<AccountResult> sync({bool canPull = true}) => _run(() async {
    final serverId = state.playingId;
    if (serverId == null) return AccountResult.done;
    _notePlayed();
    return _asUser(() => _sync(serverId, canPull: canPull));
  });

  /// Nhân vật đang chơi, đọc từ bản đang mở.
  Character? get playing {
    final (account, serverId) = (state.device.active, state.playingId);
    if (account == null || serverId == null) return null;
    return _characterOf(_saveOf(account, serverId), account, serverId);
  }

  /// Tên của [account] ở server vừa chơi; null khi chưa có nhân vật.
  String? nameOf(LocalAccount account) {
    final serverId = account.lastServerId ?? GameServer.first.id;
    final save = SaveDocument(_slot(account, serverId));
    if (save.isEmpty) return null;
    final name = _characterOf(save, account, serverId).name;
    return name.isEmpty ? null : name;
  }

  /// Lần đồng bộ gần nhất của nhân vật đang chơi.
  SyncMark? get lastSync => state.device.active?.marks[state.playingId];

  Future<AccountResult> _sync(String serverId, {bool canPull = true}) async {
    final remote = await _api.pull(serverId);
    final account = state.device.active!;
    final save = _saveOf(account, serverId);
    final local = _localCharacter(state.device, serverId);
    final payload = save.export();
    final mark = account.marks[serverId];
    final step = decideSync(
      // Bản trên máy mất hoặc hỏng thì coi như máy mới, không đẩy bản trống lên.
      base: save.isEmpty ? 0 : mark?.revision ?? 0,
      remote: remote?.revision ?? 0,
      isChanged: mark?.digest != digestOf(payload),
      hasProgress: local != null,
    );
    switch (step) {
      case SyncStep.none:
        return AccountResult.done;
      case SyncStep.pull:
        if (!canPull) return AccountResult.done;
        _replace(account, serverId, remote!.payload);
        _mark(serverId, remote.revision);
      case SyncStep.push:
        final base = remote?.revision ?? 0;
        final character = _characterOf(save, account, serverId);
        try {
          final revision = await _api.push(
            serverId,
            baseRevision: base,
            payload: payload,
            character: character,
          );
          _mark(serverId, revision, payload: payload);
        } on AccountException catch (exception) {
          if (exception.error != AccountError.saveConflict) rethrow;
          final newer = await _api.pull(serverId);
          if (newer == null) rethrow;
          return _ask(serverId, character, newer);
        }
      case SyncStep.ask:
        return _ask(serverId, _characterOf(save, account, serverId), remote!);
    }
    return AccountResult.done;
  }

  AccountResult _ask(String serverId, Character local, CloudSave remote) {
    state = state.copyWith(
      clash: () => (serverId: serverId, local: local, remote: remote),
    );
    return AccountResult.clash;
  }

  /// Để sau: lần đồng bộ kế sẽ hỏi lại.
  void dismissClash() => state = state.copyWith(clash: () => null);

  /// Bản không được chọn được cất lại trước khi bị thay.
  Future<AccountResult> resolveClash({required bool keepsLocal}) =>
      _run(() async {
        final clash = state.clash;
        if (clash == null) return AccountResult.done;
        final (:serverId, :local, :remote) = clash;
        final account = state.device.active!;
        if (!keepsLocal) {
          final payload = _saveOf(account, serverId).export();
          _checkReadable(remote.payload);
          _keep(account, serverId, payload, local);
          _replace(account, serverId, remote.payload);
          _mark(serverId, remote.revision);
        } else {
          final payload = _saveOf(account, serverId).export();
          try {
            final revision = await _asUser(
              () => _api.push(
                serverId,
                baseRevision: remote.revision,
                payload: payload,
                character: local,
              ),
            );
            _keep(account, serverId, remote.payload, remote.character);
            _mark(serverId, revision, payload: payload);
          } on AccountException catch (exception) {
            if (exception.error != AccountError.saveConflict) rethrow;
            // Bản trên server lại vừa đổi: hỏi lại với bản mới nhất.
            final newer = await _asUser(() => _api.pull(serverId));
            if (newer == null) rethrow;
            return _ask(serverId, local, newer);
          }
        }
        state = state.copyWith(clash: () => null);
        return AccountResult.done;
      });

  /// Các bản đã cất của nhân vật đang chơi, mới nhất trước.
  List<KeptSave> get kept {
    final (account, serverId) = (state.device.active, state.playingId);
    if (account == null || serverId == null) return const [];
    return [
      for (final it in codecs.decodeKept(
        _slot(account, serverId).read(_keptKey),
      ))
        if (it.isAlive(_now)) it,
    ];
  }

  /// Đổi bản đang chơi lấy một bản đã cất; bản đang chơi được cất thay vào đó.
  AccountResult takeBack(KeptSave wanted) {
    final (account, serverId) = (state.device.active, state.playingId);
    if (account == null || serverId == null || state.isBusy) {
      return AccountResult.busy;
    }
    if (SaveDocument.of(wanted.payload).isEmpty) return AccountResult.appTooOld;
    final slot = _slot(account, serverId);
    final save = _saveOf(account, serverId);
    final payload = save.export();
    final character = _characterOf(save, account, serverId);
    _saveKept(slot, [
      for (final it in codecs.decodeKept(slot.read(_keptKey)))
        if (it.payload != wanted.payload) it,
    ]);
    _keep(account, serverId, payload, character);
    _replace(account, serverId, wanted.payload);
    state = state.copyWith();
    return AccountResult.done;
  }

  void _keep(
    LocalAccount account,
    String serverId,
    String payload,
    Character character,
  ) {
    final slot = _slot(account, serverId);
    _saveKept(slot, [
      KeptSave(payload: payload, character: character, keptAt: _now),
      ...codecs.decodeKept(slot.read(_keptKey)),
    ]);
  }

  void _saveKept(KeyValueStore slot, List<KeptSave> kept) => slot.write(
    _keptKey,
    codecs.encodeKept(
      kept.where((it) => it.isAlive(_now)).take(KeptSave.most).toList(),
    ),
  );

  void _checkReadable(String payload) {
    if (SaveDocument.of(payload).isEmpty) {
      throw const AccountException(AccountError.appTooOld);
    }
  }

  void _replace(LocalAccount account, String serverId, String payload) {
    _checkReadable(payload);
    final open = ref.read(scopeOpenerProvider);
    final isPlaying = state.playingId == serverId;
    // Rời bản cũ trước: lúc rời nó còn ghi giờ online, ghi sau thì đè mất bản
    // mới. Mở lại để mọi màn đọc bản mới.
    if (isPlaying) open(null);
    SaveDocument(_slot(account, serverId))
        .replaceAll(SaveDocument.of(payload).sections);
    if (isPlaying) open(account.scopeOf(serverId));
  }

  void _mark(String serverId, int revision, {String? payload}) {
    final account = state.device.active!;
    final saved = payload ?? _saveOf(account, serverId).export();
    _saveDevice(
      state.device.use(
        account.copyWith(
          marks: {
            ...account.marks,
            serverId: (revision: revision, digest: digestOf(saved), time: _now),
          },
        ),
      ),
    );
  }

  // Rời tài khoản

  /// Bản lưu và chìa khóa vẫn ở trên máy, nên Chơi Ngay vào lại được.
  Future<void> signOut() => _run(() async {
    try {
      if (state.playingId case final serverId?) {
        await _asUser(() => _sync(serverId, canPull: false));
      }
      await _api.signOut();
    } on AccountException {
      // Không có mạng vẫn đăng xuất được; lần vào sau sẽ đồng bộ tiếp.
    }
    if (!ref.mounted) return AccountResult.done;
    _sessionKey = null;
    _leave();
    _saveDevice(state.device.signOut());
    return AccountResult.done;
  });

  /// Xóa ở server trước; không xóa được thì trên máy giữ nguyên.
  Future<AccountResult> deleteAccount() => _run(() async {
    final account = state.device.active;
    if (account == null) return AccountResult.done;
    if (account.user != null) await _asUser(_api.deleteUser);
    if (!ref.mounted) return AccountResult.done;
    _sessionKey = null;
    _leave();
    final servers = {
      GameServer.first.id,
      ...account.marks.keys,
      for (final it in state.entries) it.server.id,
    };
    for (final serverId in servers) {
      final slot = _slot(account, serverId);
      for (final key in [
        ..._movedKeys,
        SaveDocument.unreadableKey,
        _playedKey,
        _keptKey,
      ]) {
        slot.remove(key);
      }
    }
    _saveDevice(state.device.remove(account.key));
    _refreshLocal();
    return AccountResult.done;
  });

  // Nhiều người chơi trên một máy, chỉ để thử

  /// Đổi sang một tài khoản khác trên máy; null là tạo người chơi mới.
  void switchTo(LocalAccount? account) {
    if (state.isBusy) return;
    if (state.playingId != null) _leave();
    // Bản lưu cũ chỉ thuộc về tài khoản đầu tiên.
    if (state.device.next == null) return _ensureAccount();
    _saveDevice(
      state.device.use(
        account ??
            LocalAccount(key: newUuid().split('-').first, secret: newUuid()),
      ),
    );
    state = state.copyWith(chosenId: () => null);
    _refreshLocal();
  }

  /// Coi như một máy khác vừa chơi tiếp nhân vật này và đồng bộ lên.
  Future<AccountResult> playElsewhere() => _run(() async {
    final serverId = state.playingId;
    if (serverId == null) return AccountResult.done;
    final account = state.device.active!;
    final remote = await _asUser(() => _api.pull(serverId));
    if (remote == null) return AccountResult.done;
    final other = SaveDocument.of(remote.payload);
    final profile = {...other.section('profile')};
    other.write({
      'profile': {...profile, 'exp': (profile['exp'] as int? ?? 0) + 500},
    });
    await _api.push(
      serverId,
      baseRevision: remote.revision,
      payload: other.export(),
      character: _characterOf(other, account, serverId),
    );
    return AccountResult.done;
  });

  // Dùng chung

  /// Mỗi lúc chỉ một việc, và lỗi của server thành [AccountResult].
  Future<AccountResult> _run(Future<AccountResult> Function() action) async {
    if (state.isBusy) return AccountResult.busy;
    state = state.copyWith(isBusy: true);
    try {
      return await action();
    } on AccountException catch (exception) {
      return switch (exception.error) {
        AccountError.maintenance => AccountResult.maintenance,
        AccountError.appTooOld => AccountResult.appTooOld,
        _ => AccountResult.offline,
      };
    } finally {
      if (ref.mounted) state = state.copyWith(isBusy: false);
    }
  }

  /// Gọi server bằng tài khoản đang dùng, tự đăng nhập khi chưa có phiên hoặc
  /// phiên đã hết.
  Future<T> _asUser<T>(Future<T> Function() call) async {
    final account = state.device.active!;
    if (account.user == null || _sessionKey != account.key) await _signIn();
    try {
      return await call();
    } on AccountException catch (exception) {
      if (exception.error != AccountError.sessionExpired) rethrow;
      await _signIn();
      return call();
    }
  }

  Future<void> _signIn() async {
    final account = state.device.active!;
    final user = await _api.signIn(account.secret);
    _sessionKey = account.key;
    _saveDevice(state.device.use(account.copyWith(user: user)));
  }

  void _saveDevice(DeviceAccounts device) {
    state = state.copyWith(device: device);
    _root.write(_deviceKey, codecs.encodeDevice(device));
  }

  KeyValueStore _slot(LocalAccount account, String serverId) =>
      PrefixedStore(_root, account.scopeOf(serverId));

  /// Đang chơi thì đọc bản đang mở, không thì đọc từ kho.
  SaveDocument _saveOf(LocalAccount account, String serverId) =>
      state.playingId == serverId
      ? ref.read(saveDocumentProvider)
      : SaveDocument(_slot(account, serverId));

  Character _characterOf(
    SaveDocument save,
    LocalAccount account,
    String serverId,
  ) => _read(save, _slot(account, serverId));

  Character _read(SaveDocument save, KeyValueStore slot) =>
      ref.read(characterReaderProvider)(save, switch (slot.read(_playedKey)) {
        final int time => DateTime.fromMillisecondsSinceEpoch(time),
        _ => _now,
      });

  /// Null khi trên máy chưa có gì đáng giữ. Bản lưu cũ chưa chép thì hiện sẵn ở
  /// server đầu tiên, vì đó là nơi nó sẽ tới.
  Character? _localCharacter(DeviceAccounts device, String serverId) {
    final account = device.next;
    if (account == null &&
        (device.hasAdopted || serverId != GameServer.first.id)) {
      return null;
    }
    final slot = account == null ? _root : _slot(account, serverId);
    if (slot.read(SaveDocument.mainKey) == null) return null;
    final save = SaveDocument(slot);
    if (save.isEmpty) return null;
    final character = _read(save, slot);
    return character.isNamed ? character : null;
  }
}
