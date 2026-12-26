import '../../../../core/constants/app_strings.dart';

/// Tên ca sĩ để hiển thị; server có thể không biết.
String artistLabel(String name) =>
    name.isEmpty ? AppStrings.unknownArtist : name;
