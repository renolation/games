import 'dart:async';
import 'dart:io';

import 'package:cloud_music/core/database/app_database.dart';
import 'package:cloud_music/core/network/network_monitor.dart';
import 'package:cloud_music/features/downloads/data/file_download_repository.dart';
import 'package:cloud_music/features/downloads/domain/download_item.dart';
import 'package:cloud_music/features/library/data/drift_library_repository.dart';
import 'package:cloud_music/features/library/domain/entities/media_key.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../support/fakes.dart';

void main() {
  late AppDatabase db;
  late Directory directory;
  late FakeNetwork network;
  late FileDownloadRepository downloads;
  late int requests;
  late http.StreamedResponse Function(String id) respond;
  var wifiOnly = true;
  final finished = <MediaKey>[];
  const key = MediaKey('a', '1');

  http.StreamedResponse body(
    int bytes, {
    int? announced,
    String type = 'audio/flac',
  }) => http.StreamedResponse(
    Stream.value(List.filled(bytes, 7)),
    200,
    contentLength: announced,
    headers: {'content-type': type},
  );

  FileDownloadRepository open() => FileDownloadRepository(
    db: db,
    directory: directory,
    http: MockClient.streaming((request, _) async {
      requests++;
      return respond(request.url.pathSegments.last);
    }),
    network: network,
    sourceOf: (_) => FakeServer(),
    isWifiOnly: () => wifiOnly,
    now: () => DateTime(2026),
    onDownloaded: (track) => finished.add(track.key),
  );

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    directory = await Directory.systemTemp.createTemp('downloads');
    network = FakeNetwork();
    wifiOnly = true;
    requests = 0;
    finished.clear();
    respond = (_) => body(100, announced: 100);
    final library = DriftLibraryRepository(db);
    await library.writePage(
      'a',
      1,
      albums: [album('al1')],
      tracks: [
        for (var i = 1; i <= 5; i++)
          track('$i', no: i, size: 100, suffix: 'flac'),
      ],
    );
    downloads = open();
    await downloads.start();
  });
  tearDown(() async {
    await downloads.dispose();
    await db.close();
    await directory.delete(recursive: true);
  });

  Future<List<DownloadItem>> until(
    bool Function(List<DownloadItem> items) test,
  ) =>
      downloads.watchAll().firstWhere(test).timeout(const Duration(seconds: 5));

  bool all(List<DownloadItem> items, DownloadStatus status) =>
      items.isNotEmpty && items.every((i) => i.status == status);

  test('tải đủ, có file, không để lại file tạm', () async {
    await downloads.add([for (var i = 1; i <= 5; i++) track('$i')]);
    final items = await until((i) => all(i, DownloadStatus.done));
    expect(items, hasLength(5));
    expect(items.first.sizeBytes, 100);
    expect(finished, hasLength(5));
    expect(File.fromUri((await downloads.localFile(key))!).lengthSync(), 100);
    expect(
      directory.listSync().where((f) => f.path.endsWith('.part')),
      isEmpty,
    );
  });

  test(
    'thiếu byte: thử lại một lần rồi báo lỗi, bấm thử lại thì được',
    () async {
      respond = (_) => body(60, announced: 100);
      await downloads.add([track('1')]);
      await until((i) => all(i, DownloadStatus.failed));
      expect(requests, 2);
      expect(finished, isEmpty);
      expect(await downloads.localFile(key), isNull);
      respond = (_) => body(100, announced: 100);
      await downloads.retry([key]);
      await until((i) => all(i, DownloadStatus.done));
    },
  );

  test('server báo lỗi bằng JSON thì không lưu thành nhạc', () async {
    respond = (_) => body(100, type: 'application/json');
    await downloads.add([track('1')]);
    await until((i) => all(i, DownloadStatus.failed));
    expect(directory.listSync(), isEmpty);
  });

  test('chỉ Wi-Fi: chờ, rồi tự tải khi có Wi-Fi', () async {
    network.set(NetworkKind.mobile);
    await downloads.add([track('1')]);
    await settle();
    expect(requests, 0);
    expect(downloads.hold, DownloadHold.waitingForWifi);
    network.set(NetworkKind.wifi);
    await until((i) => all(i, DownloadStatus.done));
  });

  test(
    'mất Wi-Fi giữa chừng thì dừng và tải tiếp sau, không tính là lỗi',
    () async {
      final stream = StreamController<List<int>>();
      respond = (_) => http.StreamedResponse(
        stream.stream,
        200,
        contentLength: 100,
        headers: {'content-type': 'audio/flac'},
      );
      await downloads.add([track('1')]);
      stream.add(List.filled(50, 1));
      await until((i) => all(i, DownloadStatus.running));
      network.set(NetworkKind.mobile);
      stream.add(List.filled(10, 1));
      await until((i) => all(i, DownloadStatus.queued));
      respond = (_) => body(100, announced: 100);
      network.set(NetworkKind.wifi);
      await until((i) => all(i, DownloadStatus.done));
    },
  );

  test('xóa khi đang tải thì không để lại gì', () async {
    final stream = StreamController<List<int>>();
    respond = (_) => http.StreamedResponse(
      stream.stream,
      200,
      headers: {'content-type': 'audio/flac'},
    );
    await downloads.add([track('1')]);
    await until((i) => all(i, DownloadStatus.running));
    await downloads.remove([key]);
    stream.add(List.filled(100, 1));
    await stream.close();
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(await downloads.watchAll().first, isEmpty);
    expect(directory.listSync(), isEmpty);
  });

  test(
    'mở app: file mất hoặc bị cắt thì báo lỗi, tải dở thì tải tiếp',
    () async {
      await downloads.add([track('1'), track('2'), track('3')]);
      await until((i) => all(i, DownloadStatus.done));
      File.fromUri((await downloads.localFile(key))!).deleteSync();
      File.fromUri((await downloads.localFile(const MediaKey('a', '2')))!)
          .writeAsBytesSync([1]);
      await downloads.dispose();
      network.set(NetworkKind.none);
      downloads = open();
      await downloads.start();
      final items = await downloads.watchAll().first;
      expect(
        [for (final i in items) i.status],
        [DownloadStatus.failed, DownloadStatus.failed, DownloadStatus.done],
      );
    },
  );

  test('gom theo album, đang tải và lỗi đứng trước', () {
    DownloadItem item(String id, String album, DownloadStatus status) =>
        DownloadItem(
          track: track(id, albumId: album),
          status: status,
          sizeBytes: 0,
        );
    final groups = DownloadGroup.from([
      item('1', 'done', DownloadStatus.done),
      item('2', 'failed', DownloadStatus.failed),
      item('3', 'active', DownloadStatus.done),
      item('4', 'active', DownloadStatus.running),
    ]);
    expect(
      [for (final g in groups) g.first.albumId],
      ['active', 'failed', 'done'],
    );
    expect((groups.first.done, groups.first.total), (1, 2));
  });
}
