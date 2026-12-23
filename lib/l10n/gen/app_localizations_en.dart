// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'HStream';

  @override
  String get retry => 'Try again';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get delete => 'Delete';

  @override
  String get close => 'Close';

  @override
  String get back => 'Back';

  @override
  String get next => 'Next';

  @override
  String get done => 'Done';

  @override
  String get ok => 'OK';

  @override
  String get add => 'Add';

  @override
  String get edit => 'Edit';

  @override
  String get remove => 'Remove';

  @override
  String get search => 'Search';

  @override
  String get all => 'All';

  @override
  String get favorites => 'Favorites';

  @override
  String get recent => 'Recent';

  @override
  String get settings => 'Settings';

  @override
  String get on => 'On';

  @override
  String get off => 'Off';

  @override
  String get loading => 'Loading…';

  @override
  String get more => 'More';

  @override
  String get errorGeneric => 'Something went wrong.';

  @override
  String get errorNetwork =>
      'Could not connect. Check your connection and try again.';

  @override
  String get notNow => 'Not now';

  @override
  String get liveBadge => 'LIVE';

  @override
  String get welcomeTitle => 'Welcome to HStream';

  @override
  String get welcomeSubtitle => 'Let\'s set up your first source';

  @override
  String get chooseSourceType => 'Choose connection type';

  @override
  String get sourceXtreamDesc => 'Username + password';

  @override
  String get sourceM3uUrlDesc => 'Add with a link';

  @override
  String get sourceM3uFileDesc => 'Playlist file on your device';

  @override
  String get sourceNameTitle => 'Give your source a name';

  @override
  String get sourceNameLabel => 'Name (e.g. Living Room TV)';

  @override
  String get sourceNameRequired => 'Enter a name';

  @override
  String get serverTitle => 'What is your server address?';

  @override
  String get serverLabel => 'Server address (http://...:port)';

  @override
  String get serverHint => 'http://server:port';

  @override
  String get serverInvalid =>
      'Enter a valid server address (http:// or https://)';

  @override
  String get usernameTitle => 'What is your username?';

  @override
  String get usernameLabel => 'Username';

  @override
  String get usernameRequired => 'Enter your username';

  @override
  String get passwordTitle => 'What is your password?';

  @override
  String get passwordLabel => 'Password';

  @override
  String get passwordRequired => 'Enter your password';

  @override
  String get m3uLinkTitle => 'What is your M3U link?';

  @override
  String get m3uLinkLabel => 'M3U link (http://.../playlist.m3u)';

  @override
  String get m3uLinkInvalid => 'Enter a valid M3U link (http:// or https://)';

  @override
  String get m3uFileTitle => 'Choose your playlist file';

  @override
  String get chooseFile => 'Choose file';

  @override
  String get changeFile => 'Change file';

  @override
  String get fileRequired => 'Choose an M3U file';

  @override
  String get filePickError => 'The file could not be picked';

  @override
  String get connectingTitle => 'Setting up your source';

  @override
  String get syncStageConnecting => 'Connecting to server…';

  @override
  String get syncStageFetching => 'Downloading content…';

  @override
  String get syncStageParsing => 'Parsing playlist…';

  @override
  String get syncStageSaving => 'Saving channels and movies…';

  @override
  String get syncStageEpg => 'Updating TV guide…';

  @override
  String get syncStageDone => 'Done';

  @override
  String get syncFailedTitle => 'Could not connect';

  @override
  String get errorAuth => 'Incorrect username or password.';

  @override
  String get errorServer => 'Could not reach the server. Check the address.';

  @override
  String get errorParse => 'The server response could not be read.';

  @override
  String get errorEmpty => 'No content was found in this source.';

  @override
  String get errorStorage => 'The file could not be read or saved.';

  @override
  String syncSummary(int live, int movie, int series) {
    return 'Added $live live channels, $movie movies, $series series';
  }

  @override
  String get epgSkippedNote =>
      'The TV guide could not be loaded; you can refresh it later in Settings.';

  @override
  String get finish => 'Finish';

  @override
  String get sourceAddedTitle => 'Source added';

  @override
  String get navHome => 'Home';

  @override
  String get navLive => 'Live';

  @override
  String get navMovies => 'Movies';

  @override
  String get navSeries => 'Series';

  @override
  String get navGuide => 'Guide';

  @override
  String get navSearch => 'Search';

  @override
  String get navSettings => 'Settings';

  @override
  String get continueWatching => 'Continue watching';

  @override
  String get recentChannels => 'Recent channels';

  @override
  String get favoriteChannels => 'Favorite channels';

  @override
  String get quickAccess => 'Quick access';

  @override
  String get openGuide => 'TV guide';

  @override
  String get openSearch => 'Search all content';

  @override
  String get homeMoviesEmpty => 'Movies will appear here';

  @override
  String get homeSeriesEmpty => 'Series will appear here';

  @override
  String get noSourcesTitle => 'No sources yet';

  @override
  String get noSourcesMessage =>
      'Add an M3U playlist or Xtream account to start watching.';

  @override
  String get addSource => 'Add source';

  @override
  String get summaryLive => 'Live channels';

  @override
  String get summaryMovies => 'Movies';

  @override
  String get summarySeries => 'Series';

  @override
  String get browseAll => 'Browse';

  @override
  String get seeAll => 'See all';

  @override
  String get getStarted => 'Get started';

  @override
  String get chooseSourceHint => 'How do you want to add your source?';

  @override
  String get allCategories => 'All';

  @override
  String get categoryTitle => 'Category';

  @override
  String searchIn(String section) {
    return 'Search in $section';
  }

  @override
  String get searchHint => 'Channel, movie or series…';

  @override
  String get searchEmptyTitle => 'No results';

  @override
  String get searchEmptyMessage => 'Try a different name or spelling.';

  @override
  String get searchPromptTitle => 'Search HStream';

  @override
  String get searchPromptMessage =>
      'Find live channels, movies, and series by name.';

  @override
  String get noChannelsTitle => 'No channels';

  @override
  String get noChannelsMessage => 'This category is empty.';

  @override
  String get noMoviesTitle => 'No movies';

  @override
  String get noMoviesMessage => 'No movies found in this view.';

  @override
  String get noSeriesTitle => 'No series';

  @override
  String get noSeriesMessage => 'No series found in this view.';

  @override
  String get noFavoritesTitle => 'No favorites yet';

  @override
  String get noFavoritesMessage =>
      'Tap the heart on a channel, movie, or series to save it here.';

  @override
  String get noRecentsTitle => 'Nothing watched yet';

  @override
  String get noRecentsMessage => 'Channels you watch will appear here.';

  @override
  String get noDescription => 'No description available.';

  @override
  String get now => 'Now';

  @override
  String get nextProgram => 'Next';

  @override
  String get addFavorite => 'Add to favorites';

  @override
  String get removeFavorite => 'Remove from favorites';

  @override
  String get play => 'Play';

  @override
  String get resume => 'Resume';

  @override
  String resumeFrom(String time) {
    return 'Resume from $time';
  }

  @override
  String get episodes => 'Episodes';

  @override
  String season(int number) {
    return 'Season $number';
  }

  @override
  String episode(int number) {
    return 'Episode $number';
  }

  @override
  String seasonEpisode(int season, int episode) {
    return 'S$season E$episode';
  }

  @override
  String get episodesLoading => 'Loading episodes…';

  @override
  String get episodesError => 'Episodes could not be loaded.';

  @override
  String get loadingMore => 'Loading more…';

  @override
  String watchProgress(int percent) {
    return '$percent% watched';
  }

  @override
  String get watched => 'Watched';

  @override
  String get typeLive => 'Live';

  @override
  String get typeMovie => 'Movie';

  @override
  String get typeSeries => 'Series';

  @override
  String get typeEpisode => 'Episode';

  @override
  String get filterAll => 'All';

  @override
  String get filterLive => 'Live';

  @override
  String get filterMovies => 'Movies';

  @override
  String get filterSeries => 'Series';

  @override
  String get guideTitle => 'TV guide';

  @override
  String get guideEmptyTitle => 'No guide data';

  @override
  String get guideEmptyMessage =>
      'Refresh the guide from Settings or add an EPG link to a source.';

  @override
  String get guideNoChannels => 'No channels with guide data';

  @override
  String get guideNoChannelsMessage =>
      'Channels appear here when their EPG ID matches the guide.';

  @override
  String get refreshGuide => 'Refresh guide';

  @override
  String get guideRefreshing => 'Refreshing guide…';

  @override
  String guideRefreshed(int count) {
    return 'Guide updated: $count programs';
  }

  @override
  String get guideRefreshFailed => 'The guide could not be refreshed.';

  @override
  String get noEpgSources =>
      'No source has a guide link. You can add one in source settings.';

  @override
  String get programDetails => 'Program details';

  @override
  String get watchChannel => 'Watch channel';

  @override
  String get noChannelsForGuide => 'Add a live source to see the guide.';

  @override
  String get playerLoading => 'Opening stream…';

  @override
  String get playerBuffering => 'Buffering…';

  @override
  String playerReconnecting(int attempt, int max) {
    return 'Connection lost. Reconnecting ($attempt/$max)…';
  }

  @override
  String get playerErrorTitle => 'Stream could not be opened';

  @override
  String get playerErrorMessage =>
      'The source may be offline or blocked. Try again or pick another channel.';

  @override
  String get playerRetry => 'Try again';

  @override
  String get playPause => 'Play or pause';

  @override
  String get seekBack => 'Back 10 seconds';

  @override
  String get seekForward => 'Forward 10 seconds';

  @override
  String get prevChannel => 'Previous';

  @override
  String get nextChannel => 'Next';

  @override
  String get audioTrack => 'Audio';

  @override
  String get subtitleTrack => 'Subtitles';

  @override
  String get videoSpeed => 'Speed';

  @override
  String get aspectRatio => 'Aspect ratio';

  @override
  String get aspectContain => 'Fit screen';

  @override
  String get aspectCover => 'Fill screen';

  @override
  String get aspect16x9 => '16:9';

  @override
  String get aspect4x3 => '4:3';

  @override
  String get subtitlesOff => 'Off';

  @override
  String get audioAuto => 'Auto';

  @override
  String get stats => 'Stream info';

  @override
  String get statsResolution => 'Resolution';

  @override
  String get statsVideoCodec => 'Video codec';

  @override
  String get statsAudioCodec => 'Audio codec';

  @override
  String get statsBitrate => 'Bitrate';

  @override
  String get statsFps => 'Frame rate';

  @override
  String get statsBuffer => 'Buffer';

  @override
  String get statsDroppedFrames => 'Dropped frames';

  @override
  String get statsDecoder => 'Decoder';

  @override
  String get statsHwdec => 'Hardware';

  @override
  String get statsSwdec => 'Software';

  @override
  String get statsChannel => 'Channel';

  @override
  String get sleepTimer => 'Sleep timer';

  @override
  String get sleepTimerOff => 'Off';

  @override
  String sleepTimerMinutes(int minutes) {
    return '$minutes minutes';
  }

  @override
  String sleepTimerSet(int minutes) {
    return 'Sleep timer set for $minutes min';
  }

  @override
  String get sleepTimerEnded => 'Sleep timer ended. Playback paused.';

  @override
  String sleepTimerMinutesLeft(int minutes) {
    return 'Sleep timer: $minutes min';
  }

  @override
  String get pip => 'Picture in picture';

  @override
  String get pipUnsupported =>
      'Picture-in-picture is not supported on this device.';

  @override
  String upNext(String title) {
    return 'Playing next: $title';
  }

  @override
  String get noStreamUrl => 'No stream URL was found for this item.';

  @override
  String channelNumberShort(int number) {
    return 'No. $number';
  }

  @override
  String get settingsTitle => 'Settings';

  @override
  String get appearance => 'Appearance';

  @override
  String get theme => 'Theme';

  @override
  String get themeSystem => 'System';

  @override
  String get themeDark => 'Midnight';

  @override
  String get themeLight => 'Daylight';

  @override
  String get language => 'Language';

  @override
  String get languageSystem => 'System';

  @override
  String get languageDevice => 'Device language';

  @override
  String get languageTurkish => 'Türkçe';

  @override
  String get languageEnglish => 'English';

  @override
  String get playback => 'Playback';

  @override
  String get hardwareDecoding => 'Hardware decoding';

  @override
  String get hardwareDecodingDesc =>
      'Uses the device decoder when available. Turn off if video is distorted.';

  @override
  String get hwAuto => 'Automatic';

  @override
  String get hwSoftware => 'Software only';

  @override
  String get bufferMode => 'Buffer';

  @override
  String get bufferLowLatency => 'Low latency';

  @override
  String get bufferLowLatencyDesc =>
      'Faster channel changes; needs a stable connection.';

  @override
  String get bufferBalanced => 'Balanced';

  @override
  String get bufferBalancedDesc => 'Balanced memory use and smoother playback.';

  @override
  String get autoPlayNext => 'Auto-play next episode';

  @override
  String get autoPlayNextDesc =>
      'When an episode ends, continue with the next one in the series.';

  @override
  String get defaultSpeed => 'Default speed';

  @override
  String get audioDelay => 'Audio delay';

  @override
  String get audioDelayDesc =>
      'Adjust when sound does not match the picture. Positive delays audio, negative advances it.';

  @override
  String get defaultAspect => 'Default aspect ratio';

  @override
  String get profilesSection => 'Profiles';

  @override
  String get profilesDesc =>
      'Each profile has its own sources, favorites, history, and parental locks.';

  @override
  String get manageProfiles => 'Manage profiles';

  @override
  String get sourcesSection => 'Sources';

  @override
  String get sourcesDesc =>
      'M3U playlists and Xtream accounts in this profile.';

  @override
  String get manageSources => 'Manage sources';

  @override
  String get guideSection => 'TV guide';

  @override
  String get guideSectionDesc => 'Refresh program data for your sources.';

  @override
  String get refreshAllGuides => 'Refresh all guides';

  @override
  String get parentalSection => 'Parental controls';

  @override
  String get parentalDesc => 'Hide categories behind a 4-digit PIN.';

  @override
  String get manageParental => 'Set up parental controls';

  @override
  String get storageSection => 'Storage';

  @override
  String get clearHistory => 'Clear watch history';

  @override
  String get clearHistoryDesc =>
      'Removes continue-watching and recent channels for this profile.';

  @override
  String get clearHistoryDone => 'Watch history cleared.';

  @override
  String get clearHistoryConfirm => 'Clear watch history?';

  @override
  String get clearHistoryConfirmMessage =>
      'Progress for movies and episodes in this profile will be lost.';

  @override
  String get aboutSection => 'About';

  @override
  String versionLabel(String version) {
    return 'Version $version';
  }

  @override
  String get checkUpdates => 'Check for updates';

  @override
  String get updateTitle => 'Software update';

  @override
  String get updateChecking => 'Checking for updates…';

  @override
  String get updateUpToDate => 'You\'re using the latest version.';

  @override
  String updateAvailable(String version) {
    return 'Version $version is available';
  }

  @override
  String get updateNotes => 'What\'s new';

  @override
  String get updateDownload => 'Download update';

  @override
  String updateDownloading(int percent) {
    return 'Downloading… $percent%';
  }

  @override
  String get updateReady => 'Update downloaded. Continue to install.';

  @override
  String get updateInstall => 'Install update';

  @override
  String get updateInstalling => 'Opening installer…';

  @override
  String get updateFailed => 'The update check failed.';

  @override
  String get updateDownloadFailed => 'The download failed. Try again.';

  @override
  String get updateVerifyFailed => 'The downloaded file could not be verified.';

  @override
  String get updatePermissionNeeded =>
      'Allow HStream to install updates, then tap Install again.';

  @override
  String get updateInstallStarted => 'Follow the system prompt to install.';

  @override
  String get updateNoAsset => 'This release has no APK to install.';

  @override
  String get updateInstallBlocked => 'The installer could not be started.';

  @override
  String get updateNetworkError => 'Could not reach the update server.';

  @override
  String get licenses => 'Open-source licenses';

  @override
  String get releaseNotesTitle => 'What changed in HStream 2';

  @override
  String get releaseNotesBody =>
      'HStream 2 is a complete rebuild. Old settings and playlists are not carried over; add your sources again and remove the old playlist files from your device.';

  @override
  String get server => 'Server';

  @override
  String lastSync(String when) {
    return 'Last updated: $when';
  }

  @override
  String get neverSynced => 'Never updated';

  @override
  String get refresh => 'Refresh';

  @override
  String get refreshSource => 'Refresh content and guide';

  @override
  String get editSource => 'Edit source';

  @override
  String get deleteSource => 'Delete source';

  @override
  String deleteSourceConfirm(String name) {
    return 'Delete \"$name\"?';
  }

  @override
  String get deleteSourceConfirmMessage =>
      'Its channels, movies, series, favorites, and history will be removed from this profile.';

  @override
  String sourceRefreshed(String name) {
    return '$name updated';
  }

  @override
  String sourceRefreshFailed(String name) {
    return '$name could not be updated';
  }

  @override
  String get addSourceSource => 'Add source';

  @override
  String get epgUrlLabel => 'TV guide link (optional)';

  @override
  String get epgUrlInvalid => 'Enter a valid http(s) link or leave it empty.';

  @override
  String get userAgentLabel => 'User-Agent (optional)';

  @override
  String get credentialsNote =>
      'Credentials are stored only in the device\'s secure storage.';

  @override
  String get changeCredentials => 'Change username or password';

  @override
  String get credentialsUpdated => 'Sign-in details updated.';

  @override
  String get kindXtream => 'Xtream Codes';

  @override
  String get kindM3uUrl => 'M3U Playlist (Link)';

  @override
  String get kindM3uFile => 'Local M3U File';

  @override
  String get noSourcesMessageShort => 'Add a source to start watching.';

  @override
  String get resyncAll => 'Refresh all sources';

  @override
  String get resyncAllDone => 'All sources refreshed.';

  @override
  String get syncRunning => 'Refreshing…';

  @override
  String get profilesTitle => 'Profiles';

  @override
  String get addProfile => 'Add profile';

  @override
  String get profileNameLabel => 'Profile name';

  @override
  String get profileNameRequired => 'Enter a profile name.';

  @override
  String get renameProfile => 'Rename profile';

  @override
  String get deleteProfile => 'Delete profile';

  @override
  String deleteProfileConfirm(String name) {
    return 'Delete \"$name\"?';
  }

  @override
  String get deleteProfileConfirmMessage =>
      'Sources, favorites, history, and parental locks of this profile will be removed.';

  @override
  String get lastProfileHint => 'You can\'t delete the only profile.';

  @override
  String profileSwitched(String name) {
    return 'Switched to $name';
  }

  @override
  String get parentalTitle => 'Parental controls';

  @override
  String get parentalCreatePin => 'Create a 4-digit PIN';

  @override
  String get parentalEnterPin => 'Enter your PIN';

  @override
  String get parentalConfirmPin => 'Repeat the PIN';

  @override
  String get parentalPinMismatch => 'PINs don\'t match.';

  @override
  String get parentalPinInvalid => 'Enter exactly 4 digits.';

  @override
  String get parentalPinWrong => 'Incorrect PIN.';

  @override
  String get parentalPinTooMany => 'Too many attempts. Wait a moment.';

  @override
  String get parentalPinSet => 'PIN saved.';

  @override
  String get parentalPinChanged => 'PIN changed.';

  @override
  String get parentalPinRemoved => 'PIN removed. Locks are cleared.';

  @override
  String get parentalChangePin => 'Change PIN';

  @override
  String get parentalRemovePin => 'Remove PIN';

  @override
  String get parentalLockCategories => 'Locked categories';

  @override
  String get parentalLockCategoriesDesc =>
      'Locked categories and their content are hidden in Live, Movies, Series, and Search.';

  @override
  String get parentalNoCategories =>
      'No categories to lock yet. Add a source first.';

  @override
  String get parentalIntro =>
      'Set a 4-digit PIN, then choose the categories to hide. The PIN is stored as a salted hash on this device.';

  @override
  String get parentalUnlockedNote =>
      'Categories are unlocked for this session.';

  @override
  String get parentalCategoryKindLive => 'Live';

  @override
  String get parentalCategoryKindMovies => 'Movies';

  @override
  String get parentalCategoryKindSeries => 'Series';

  @override
  String get removePinConfirm => 'Remove parental PIN?';

  @override
  String get removePinConfirmMessage =>
      'All category locks for this profile will be removed.';

  @override
  String get pinContinue => 'Continue';

  @override
  String sleepTimerChip(int minutes) {
    return '$minutes min';
  }

  @override
  String get active => 'Active';

  @override
  String get noEpisodes => 'No episodes found for this series.';

  @override
  String nowPlaying(String channel) {
    return 'Now on $channel';
  }

  @override
  String channelsCount(int count) {
    return '$count channels';
  }

  @override
  String moviesCount(int count) {
    return '$count movies';
  }

  @override
  String seriesCount(int count) {
    return '$count series';
  }

  @override
  String get backToTop => 'Back to top';

  @override
  String get allFavorites => 'Favorites';

  @override
  String get unlockCategory => 'Locked category. Enter PIN to view.';

  @override
  String get switchProfile => 'Switch profile';

  @override
  String get releaseNotes => 'Release notes';

  @override
  String get updateLater => 'Later';

  @override
  String get connect => 'Connect';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get syncStageReadingFile => 'Reading file…';

  @override
  String get descriptionTitle => 'Description';

  @override
  String get episodesInSeason => 'Episodes in this season';

  @override
  String get hapticFeedback => 'Haptic feedback';

  @override
  String get hapticFeedbackDesc => 'Vibrates lightly when you tap buttons.';

  @override
  String get download => 'Download';

  @override
  String get downloads => 'Downloads';

  @override
  String downloading(int percent) {
    return 'Downloading… $percent%';
  }

  @override
  String get downloaded => 'Downloaded';

  @override
  String get downloadQueued => 'Queued';

  @override
  String get downloadFailed => 'Download failed';

  @override
  String get deleteDownload => 'Delete download';

  @override
  String get downloadDeleted => 'Download deleted.';

  @override
  String get downloadStarted => 'Download started.';

  @override
  String leftOffAt(String time) {
    return 'Left off at $time';
  }

  @override
  String get fullscreen => 'Full screen';

  @override
  String get exitFullscreen => 'Exit full screen';

  @override
  String get lockControls => 'Lock controls';

  @override
  String get unlockControls => 'Unlock controls';

  @override
  String get themeDarkRed => 'Burgundy';

  @override
  String get themeDarkNavy => 'Ocean';

  @override
  String get themeDarkEmerald => 'Emerald';

  @override
  String get quickAccessDesc =>
      'Choose the shortcuts shown on the home screen.';

  @override
  String get activeDownloads => 'Active downloads';

  @override
  String get completedDownloads => 'Completed';

  @override
  String get downloadEmptyTitle => 'No downloads yet';

  @override
  String get downloadEmptyMessage =>
      'Movies and episodes you download appear here.';

  @override
  String get otherDownloads => 'Other downloads';

  @override
  String get removeRecent => 'Remove from list';

  @override
  String get removeRecentTitle => 'Remove from list?';

  @override
  String get removeRecentMessage =>
      'This item will be removed from your watch history.';

  @override
  String get removedFromRecents => 'Removed from list.';

  @override
  String get qualityLabel => 'Quality';

  @override
  String get playerSettings => 'Player settings';

  @override
  String get nextEpisode => 'Next episode';

  @override
  String get previousEpisode => 'Previous episode';

  @override
  String get audioAndSubtitles => 'Audio & subtitles';

  @override
  String get pause => 'Pause';

  @override
  String get downloadInProgress => 'Downloading…';

  @override
  String get themeSystemDesc => 'Follows your device theme.';

  @override
  String get themeLightDesc => 'Bright, minimal interface.';

  @override
  String get themeDarkDesc => 'Dark neutral surfaces with amber accent.';

  @override
  String get themeDarkRedDesc => 'Deep red tones.';

  @override
  String get themeDarkNavyDesc => 'Deep navy tones.';

  @override
  String get themeDarkEmeraldDesc => 'Deep emerald tones.';

  @override
  String get readMore => 'Read more';

  @override
  String get showLess => 'Show less';

  @override
  String get bufferHighStability => 'Large buffer';

  @override
  String get bufferHighStabilityDesc =>
      'Reduces stutter on slow or unstable connections; uses more memory.';

  @override
  String get activeProfile => 'Active profile';

  @override
  String get moreOptions => 'Options';

  @override
  String get bufferSettings => 'Buffer setting';

  @override
  String quickAccessSelected(int count, int total) {
    return '$count of $total selected';
  }

  @override
  String audioAutoDesc(String language) {
    return 'App language: $language';
  }

  @override
  String get playerTracksHint => 'Your choice is remembered for this series.';

  @override
  String get animations => 'Animations';

  @override
  String get animationsDesc =>
      'Smooth transitions and motion effects. Turn off for maximum speed.';

  @override
  String get gridView => 'Grid view';

  @override
  String get listView => 'List view';

  @override
  String get volume => 'Volume';

  @override
  String get brightness => 'Brightness';
}
