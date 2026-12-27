/// Text shown to the user. The store name is not decided yet, so nothing else
/// may spell it out.
abstract final class AppStrings {
  static const appName = 'Photo Converter';

  // Shared
  static const back = 'Back';
  static const close = 'Close';
  static const stop = 'Stop';
  static const tryAgain = 'Try again';
  static const somethingWrong = 'Something went wrong. Please try again.';

  // First screen
  static const headline = 'Convert a whole batch of photos';
  static const introduction =
      'HEIC, TIFF, WebP, PSD and more. Names and dates stay the same, and '
      'your photos are not uploaded.';
  static const options = 'Options';
  static const choosePhotos = 'Choose photos';
  static const chooseFolder = 'Choose a folder';
  static const chooseFiles = 'Choose files, for example from Downloads';
  static const lastBatch = 'Last batch';
  static const noBatchYet = 'No batches yet';
  static const noBatchYetHint = 'Your latest converted photos show up here.';
  static const emptyFolder = 'No photos this app can read in that folder.';
  static String batchTo(int count, String format) =>
      '${_photos(count)} to $format';
  static const today = 'Today';
  static const yesterday = 'Yesterday';

  // Access
  static const accessTitle = 'Allow access to your photos';
  static const accessReason = 'This is what the access is for:';
  static const accessFind = 'Find photos by format';
  static const accessFindDetail = 'See every HEIC or TIFF on this phone';
  static const accessKeep = 'Keep names, dates and places';
  static const accessKeepDetail = 'Android hides them without access';
  static const accessTrash = 'Move originals to trash if you ask';
  static const accessTrashDetail = 'Your phone confirms every time';
  static const accessPrivacy =
      'Converting happens on this phone. Your photos are not uploaded.';
  static const accessDenied =
      'Access is turned off for this app. You can turn it on in the settings '
      'of your phone, or go on without it.';
  static const continueLabel = 'Continue';
  static const openSettings = 'Open settings';
  static const pickWithoutAccess = 'Pick without access';

  // Picker
  static const selectAll = 'Select all';
  static const clearAll = 'Clear all';
  static const allFormats = 'All';
  static const noDate = 'No date';
  static const limitedAccess = 'You allowed only some photos.';
  static const chooseMore = 'Choose more';
  static const emptyLibrary = 'No photos found on this phone';
  static String emptyFormat(String format) => 'No $format photos here now';
  static const emptyLibraryHint =
      'Photos in other places can be opened from the first screen with '
      '"$chooseFolder".';
  static const libraryFailed = 'Your photos could not be listed.';
  static const chooseSome = 'Choose photos to continue';
  static String continueWith(int count) => 'Continue with ${_photos(count)}';

  // Selected
  static String photoCount(int count) => _photos(count);
  static const add = 'Add';
  static String andMore(int count) => 'and ${number(count)} more';
  static const convertTo = 'Convert to';
  static const moreFormats = 'More formats';
  static String qualityRow(String quality) => '$quality quality';
  static const optionsRow = 'Names, dates and place';
  static const sameNamesAndDates = 'Same names, same dates';
  static const sameNames = 'Same names, dates removed';
  static const sameDates = 'New names, same dates';
  static const newNames = 'New names, dates removed';
  static const noDatesInFormat = 'Same names. This format has no date.';
  static const newNamesNoDates = 'New names. This format has no date.';
  static const hiddenNamesSameDates = 'Names hidden, same dates';
  static const hiddenNamesNoDates = 'Names hidden, dates removed';
  static const hiddenNamesNoDatesInFormat =
      'Names hidden. This format has no date.';
  static const hiddenNames =
      'Android hides the names and places of photos picked this way. To keep '
      'them, go back and allow access, or choose a folder.';
  static const animationNote =
      'Animated photos: only the first picture is converted.';
  static String convert(int count) => 'Convert ${_photos(count)}';

  // Formats
  static const useFormat = 'Use this format';
  static const formatDetails = {
    'jpg': 'Opens almost anywhere',
    'png': 'No quality loss, larger files',
    'webp': 'Small files for websites',
    'heic': 'Small files. Not every phone or computer opens it',
    'tiff': 'For printing and scanning',
    'gif': '256 colours, no date kept',
    'bmp': 'For older Windows apps, no date kept',
    'ico': 'Icons up to 256 pixels, no date kept',
    'tga': 'For games and 3D, no date kept',
  };
  static const formatNotes = {
    'jpg': 'Opens almost anywhere. Files are often larger than HEIC.',
    'png': 'No quality loss. Files are much larger than JPG.',
    'webp': 'Small files for websites. Some older apps cannot open it.',
  };

  // Options
  static const photoQuality = 'Photo quality';
  static const qualityNames = {
    'ultra': 'Ultra',
    'high': 'High',
    'medium': 'Medium',
    'small': 'Small',
  };
  static const qualityDetails = {
    'ultra': 'Original size, top quality',
    'high': 'Best for keeping',
    'medium': 'Good for sharing',
    'small': 'Good for forms and email',
  };
  static String qualityUnused(String format) =>
      '$format has no quality setting.';
  static const keepFromOriginal = 'Keep from the original';
  static const fileName = 'File name';
  static String fileNameExample(String extension) =>
      'IMG_2041.HEIC becomes IMG_2041.$extension';
  static const fileNameOff = 'Photos are named Photo 1, Photo 2 and so on';
  static const dateTaken = 'Date taken';
  static const dateTakenDetail = 'Photos stay in order in your gallery';
  static const location = 'Location';
  static const locationDetail = 'Turn off before sharing in public';
  static const saveTo = 'Save to';
  static const tapToChange = 'Tap to change';
  static const useStandardFolder = 'Use Pictures/Converted again';
  static const plansAndAds = 'Plans and ads';
  static const manageSubscription = 'Manage subscription';
  static const manageSubscriptionDetail = 'Opens Google Play';
  static const adPrivacy = 'Ad privacy choices';
  static const licences = 'Open source licences';

  // Converting
  static const converting = 'Converting';
  static String progress(int done, int total) =>
      '${number(done)} of ${number(total)}';
  static String nameTo(String name, String format) => '$name to $format';
  static const canLeave =
      'You can leave the app. Finished photos are already saved.';
  static const keepOpen =
      'Keep the app open. Finished photos are already saved.';
  static const useStop = 'Photos are still being converted. Tap Stop to end.';
  static const stopping = 'Stopping after this photo';
  static const notificationChannel = 'Converting photos';
  static String notificationProgress(int done, int total) =>
      'Converting ${progress(done, total)}';

  // Done
  static String allConverted(int count, String format) => count == 1
      ? '1 photo is now $format'
      : '${number(count)} photos are now $format';
  static String someConverted(int count, int total, String format) =>
      '${number(count)} of ${number(total)} ${count == 1 ? 'is' : 'are'} '
      'now $format';
  static const noneConverted = 'No photos were converted';
  static const namesAndDatesKept = 'Names and dates kept.';
  static const namesKept = 'Names kept.';
  static const datesKept = 'Dates kept.';
  static const originalsUntouched = 'Your originals were not changed.';
  static String someNamesHidden(int count) =>
      'Android hid the ${count == 1 ? 'name' : 'names'} of ${_photos(count)}.';
  static String someDatesLost(int count) =>
      '${_photos(count)} had no date to keep.';
  static String someLocationsLost(int count) =>
      'The location of ${_photos(count)} could not be kept.';
  static String firstPictureOnly(int count) =>
      '${_photos(count)} ${count == 1 ? 'was' : 'were'} animated. Only the '
      'first picture was converted.';
  static const openFolder = 'Open the folder';
  static String openFolderWith(int count) =>
      'Open the folder with ${_photos(count)}';
  static const folderNotOpened =
      'No app on this phone can open the folder. Look in your gallery.';
  static String sizes(String before, String after) =>
      '$before before, $after now';
  static String takesMore(String format, String source) =>
      '$format takes more space than $source';
  static String takesLess(String format, String source) =>
      '$format takes less space than $source';
  static String trashOriginals(int count, String format) =>
      'Move ${number(count)} $format ${count == 1 ? 'original' : 'originals'} '
      'to trash';
  static String trashMixed(int count) =>
      'Move ${number(count)} ${count == 1 ? 'original' : 'originals'} to trash';
  static const trashConfirm = 'Your phone asks you to confirm first';
  static String trashDone(int count) =>
      '${number(count)} ${count == 1 ? 'original' : 'originals'} moved to '
      'trash';
  static String trashDoneDetail(int count) =>
      'You can still get ${count == 1 ? 'it' : 'them'} back from the trash';
  static const trashFailed =
      'The originals could not be moved. They are still in place.';
  static String share(int count, String format) =>
      count == 1 ? 'Share $format photo' : 'Share $format photos';
  static const shareFailed = 'These photos could not be shared.';
  static const convertMore = 'Convert more';

  // Failed
  static String couldNotRead(int count) =>
      '${_photos(count)} could not be converted. Nothing was deleted.';
  static String stopped(int count) =>
      'Stopped. ${_photos(count)} ${count == 1 ? 'was' : 'were'} not '
      'started.';
  static String storageFull(int count) =>
      'This phone is out of space. ${_photos(count)} ${count == 1 ? 'is' : 'are'} '
      'left. Free some space, then go on.';
  static String goOnWith(int count) =>
      count == 1 ? 'Convert the last photo' : 'Convert the other $count';
  static const notConverted = 'Not converted';
  static const failureReasons = {
    'damaged': 'The file is damaged',
    'unsupported': 'This phone cannot read this format',
    'tooLarge': 'Too large for this phone',
    'storageFull': 'No space left on this phone',
    'notOnPhone': 'Still in the cloud, not on this phone',
    'noAccess': 'The app may no longer open this file',
    'notSaved': 'The new file could not be saved',
    'unknown': 'This photo could not be converted',
  };

  // Limit
  static String pointsLeft(int points) =>
      points == 1 ? 'You have 1 point' : 'You have ${number(points)} points';
  static String welcomePoints(int points) =>
      'You have ${number(points)} free points';
  static String pointsNeeded(
    int photos,
    int missing, {
    required bool hasSome,
  }) =>
      '1 point converts 1 photo. All ${number(photos)} photos need '
      '${number(missing)} ${hasSome ? 'more ' : ''}'
      '${missing == 1 ? 'point' : 'points'}.';
  static const enoughPoints = 'You have enough points for all photos.';
  static const watchAd = 'Watch one ad';
  static const watchAdReward = 'Get 1 point for 1 photo';
  static const adLoading = 'Getting an ad';
  static const noAd = 'No ad available right now';
  static const adClosedEarly =
      'The ad was closed too early, so there is no point this time.';
  static const goUnlimited = 'Go unlimited';
  static const goUnlimitedDetail = 'No limit, no ads';
  static String goUnlimitedFrom(String price) =>
      'No limit, no ads. From $price';
  static String convertFree(int count) => 'Convert ${_photos(count)} for free';
  static String convertNow(int count) => 'Convert ${_photos(count)} now';

  // Plans
  static const plansIntroduction =
      'Convert any number of photos at once, with no ads.';
  static const planNames = {
    'lifetime': 'Lifetime',
    'yearly': 'Yearly',
    'monthly': 'Monthly',
  };
  static const planLifetimeDetail = 'Pay once, keep it';
  static String planYearlyDetail(String perMonth) => 'About $perMonth a month';
  static const planYearlyDetailShort = 'Pay once a year';
  static const planMonthlyDetail = 'For a one-off job';
  static const _withoutPaying = 'You can keep using the app without paying.';
  static String lifetimeTerms(String price) =>
      'One payment of $price. It does not renew. $_withoutPaying';
  static String yearlyTerms(String price) => _renewal(price, 'year');
  static String monthlyTerms(String price) => _renewal(price, 'month');
  static String _renewal(String price, String period) =>
      '$price every $period. It renews by itself until you cancel in Google '
      'Play, under Payments and subscriptions. After you cancel it works '
      'until the end of the paid $period. $_withoutPaying';
  static String buy(String price) => 'Buy for $price';
  static String subscribeYearly(String price) => 'Subscribe for $price a year';
  static String subscribeMonthly(String price) =>
      'Subscribe for $price a month';
  static const restore = 'Restore purchase';
  static const plansUnavailable =
      'Prices could not be loaded. Check your connection and try again.';
  static const restoreNothing = 'No purchase found for this account.';
  static const restoreFailed = 'Google Play could not be reached.';
  static const purchasePending =
      'Google Play is waiting for your payment. Your plan starts once it is '
      'done.';
  static const purchaseFailed = 'The purchase did not go through.';
  static const planActive = 'Your plan is active';
  static const planActiveDetail = 'No limit, no ads. Thank you.';
  static const lifetimeWithSubscription =
      'If you also have a subscription, cancel it in Google Play so that it '
      'does not renew.';

  static String _photos(int count) =>
      count == 1 ? '1 photo' : '${number(count)} photos';

  /// 1840 as 1,840.
  static String number(int value) =>
      '$value'.replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => ',');
}
