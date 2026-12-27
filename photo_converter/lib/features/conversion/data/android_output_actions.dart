import '../../../core/platform/photo_channel.dart';
import '../domain/entities/conversion_settings.dart';
import '../domain/repositories/photo_converter.dart';

class AndroidOutputActions implements OutputActions {
  const AndroidOutputActions(this._channel);

  final PhotoChannel _channel;

  @override
  Future<bool> share(List<String> uris, String mimeType) async =>
      await _channel.call<bool>('share', {
        'uris': uris,
        'mimeType': mimeType,
      }) ??
      false;

  @override
  Future<bool> openFolder(SaveFolder folder, {String? photoUri}) async =>
      await _channel.call<bool>('openFolder', {
        'folder': folder.uri,
        'folderPath': folder.label,
        'photo': photoUri,
      }) ??
      false;

  @override
  Future<SaveFolder?> chooseFolder() async {
    final row = await _channel.map('chooseSaveFolder');
    if (row == null) return null;
    return SaveFolder(
      label: row['label']! as String,
      uri: row['uri']! as String,
    );
  }
}
