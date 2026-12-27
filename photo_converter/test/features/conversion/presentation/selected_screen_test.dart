import 'package:flutter_test/flutter_test.dart';
import 'package:photo_converter/core/app_strings.dart';
import 'package:photo_converter/features/conversion/domain/entities/conversion_settings.dart';
import 'package:photo_converter/features/conversion/domain/entities/photo_format.dart';
import 'package:photo_converter/features/conversion/presentation/screens/selected_screen.dart';

void main() {
  const settings = ConversionSettings();

  test('does not promise names that Android hides', () {
    String line(ConversionSettings s) => keptLine(s, namesHidden: true);
    expect(line(settings), AppStrings.hiddenNamesSameDates);
    expect(
      line(settings.copyWith(keepDate: false)),
      AppStrings.hiddenNamesNoDates,
    );
    expect(
      line(settings.copyWith(format: PhotoFormat.bmp)),
      AppStrings.hiddenNamesNoDatesInFormat,
    );
    // Names of the app's own are not affected.
    expect(line(settings.copyWith(keepName: false)), AppStrings.sameDates);
  });

  test('promises names and dates when both are known', () {
    expect(
      keptLine(settings, namesHidden: false),
      AppStrings.sameNamesAndDates,
    );
  });
}
