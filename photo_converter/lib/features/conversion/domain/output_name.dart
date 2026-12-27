/// Naming rules for converted photos. The original name is kept, only the
/// extension changes, and an existing file is never overwritten.
library;

final _extension = RegExp(r'^(?=.*[A-Za-z])[A-Za-z0-9]{1,5}$');

/// Replaces the extension of [original] with [extension] (without a dot).
///
/// A trailing part that does not look like an extension, such as the `2` in
/// `v1.2`, belongs to the name and is kept.
String outputName(String original, String extension) {
  final name = original.trim();
  final dot = name.lastIndexOf('.');
  final hasExtension = dot > 0 && _extension.hasMatch(name.substring(dot + 1));
  final stem = hasExtension ? name.substring(0, dot) : name;
  return '${stem.isEmpty ? 'photo' : stem}.$extension';
}

/// Returns [name], or `name (1)`, `name (2)` and so on when it is in [taken].
///
/// [taken] must hold keys made by [nameKey], because shared storage on Android
/// treats `A.jpg` and `a.JPG` as the same file.
String uniqueName(String name, Set<String> taken) {
  if (!taken.contains(nameKey(name))) return name;
  final dot = name.lastIndexOf('.');
  final stem = dot > 0 ? name.substring(0, dot) : name;
  final suffix = dot > 0 ? name.substring(dot) : '';
  for (var i = 1; ; i++) {
    final candidate = '$stem ($i)$suffix';
    if (!taken.contains(nameKey(candidate))) return candidate;
  }
}

String nameKey(String name) => name.toLowerCase();
