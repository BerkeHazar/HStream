import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_tr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('tr'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'HStream'**
  String get appTitle;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @favorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get favorites;

  /// No description provided for @recent.
  ///
  /// In en, this message translates to:
  /// **'Recent'**
  String get recent;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @on.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get on;

  /// No description provided for @off.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get off;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get loading;

  /// No description provided for @more.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get more;

  /// No description provided for @errorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong.'**
  String get errorGeneric;

  /// No description provided for @errorNetwork.
  ///
  /// In en, this message translates to:
  /// **'Could not connect. Check your connection and try again.'**
  String get errorNetwork;

  /// No description provided for @notNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get notNow;

  /// No description provided for @liveBadge.
  ///
  /// In en, this message translates to:
  /// **'LIVE'**
  String get liveBadge;

  /// No description provided for @welcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to HStream'**
  String get welcomeTitle;

  /// No description provided for @welcomeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Let\'s set up your first source'**
  String get welcomeSubtitle;

  /// No description provided for @chooseSourceType.
  ///
  /// In en, this message translates to:
  /// **'Choose connection type'**
  String get chooseSourceType;

  /// No description provided for @sourceXtreamDesc.
  ///
  /// In en, this message translates to:
  /// **'Username + password'**
  String get sourceXtreamDesc;

  /// No description provided for @sourceM3uUrlDesc.
  ///
  /// In en, this message translates to:
  /// **'Add with a link'**
  String get sourceM3uUrlDesc;

  /// No description provided for @sourceM3uFileDesc.
  ///
  /// In en, this message translates to:
  /// **'Playlist file on your device'**
  String get sourceM3uFileDesc;

  /// No description provided for @sourceNameTitle.
  ///
  /// In en, this message translates to:
  /// **'Give your source a name'**
  String get sourceNameTitle;

  /// No description provided for @sourceNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name (e.g. Living Room TV)'**
  String get sourceNameLabel;

  /// No description provided for @sourceNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a name'**
  String get sourceNameRequired;

  /// No description provided for @serverTitle.
  ///
  /// In en, this message translates to:
  /// **'What is your server address?'**
  String get serverTitle;

  /// No description provided for @serverLabel.
  ///
  /// In en, this message translates to:
  /// **'Server address (http://...:port)'**
  String get serverLabel;

  /// No description provided for @serverHint.
  ///
  /// In en, this message translates to:
  /// **'http://server:port'**
  String get serverHint;

  /// No description provided for @serverInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid server address (http:// or https://)'**
  String get serverInvalid;

  /// No description provided for @usernameTitle.
  ///
  /// In en, this message translates to:
  /// **'What is your username?'**
  String get usernameTitle;

  /// No description provided for @usernameLabel.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get usernameLabel;

  /// No description provided for @usernameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your username'**
  String get usernameRequired;

  /// No description provided for @passwordTitle.
  ///
  /// In en, this message translates to:
  /// **'What is your password?'**
  String get passwordTitle;

  /// No description provided for @passwordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get passwordLabel;

  /// No description provided for @passwordRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your password'**
  String get passwordRequired;

  /// No description provided for @m3uLinkTitle.
  ///
  /// In en, this message translates to:
  /// **'What is your M3U link?'**
  String get m3uLinkTitle;

  /// No description provided for @m3uLinkLabel.
  ///
  /// In en, this message translates to:
  /// **'M3U link (http://.../playlist.m3u)'**
  String get m3uLinkLabel;

  /// No description provided for @m3uLinkInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid M3U link (http:// or https://)'**
  String get m3uLinkInvalid;

  /// No description provided for @m3uFileTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose your playlist file'**
  String get m3uFileTitle;

  /// No description provided for @chooseFile.
  ///
  /// In en, this message translates to:
  /// **'Choose file'**
  String get chooseFile;

  /// No description provided for @changeFile.
  ///
  /// In en, this message translates to:
  /// **'Change file'**
  String get changeFile;

  /// No description provided for @fileRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose an M3U file'**
  String get fileRequired;

  /// No description provided for @filePickError.
  ///
  /// In en, this message translates to:
  /// **'The file could not be picked'**
  String get filePickError;

  /// No description provided for @connectingTitle.
  ///
  /// In en, this message translates to:
  /// **'Setting up your source'**
  String get connectingTitle;

  /// No description provided for @syncStageConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting to server…'**
  String get syncStageConnecting;

  /// No description provided for @syncStageFetching.
  ///
  /// In en, this message translates to:
  /// **'Downloading content…'**
  String get syncStageFetching;

  /// No description provided for @syncStageParsing.
  ///
  /// In en, this message translates to:
  /// **'Parsing playlist…'**
  String get syncStageParsing;

  /// No description provided for @syncStageSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving channels and movies…'**
  String get syncStageSaving;

  /// No description provided for @syncStageEpg.
  ///
  /// In en, this message translates to:
  /// **'Updating TV guide…'**
  String get syncStageEpg;

  /// No description provided for @syncStageDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get syncStageDone;

  /// No description provided for @syncFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Could not connect'**
  String get syncFailedTitle;

  /// No description provided for @errorAuth.
  ///
  /// In en, this message translates to:
  /// **'Incorrect username or password.'**
  String get errorAuth;

  /// No description provided for @errorServer.
  ///
  /// In en, this message translates to:
  /// **'Could not reach the server. Check the address.'**
  String get errorServer;

  /// No description provided for @errorParse.
  ///
  /// In en, this message translates to:
  /// **'The server response could not be read.'**
  String get errorParse;

  /// No description provided for @errorEmpty.
  ///
  /// In en, this message translates to:
  /// **'No content was found in this source.'**
  String get errorEmpty;

  /// No description provided for @errorStorage.
  ///
  /// In en, this message translates to:
  /// **'The file could not be read or saved.'**
  String get errorStorage;

  /// No description provided for @syncSummary.
  ///
  /// In en, this message translates to:
  /// **'Added {live} live channels, {movie} movies, {series} series'**
  String syncSummary(int live, int movie, int series);

  /// No description provided for @epgSkippedNote.
  ///
  /// In en, this message translates to:
  /// **'The TV guide could not be loaded; you can refresh it later in Settings.'**
  String get epgSkippedNote;

  /// No description provided for @finish.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get finish;

  /// No description provided for @sourceAddedTitle.
  ///
  /// In en, this message translates to:
  /// **'Source added'**
  String get sourceAddedTitle;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navLive.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get navLive;

  /// No description provided for @navMovies.
  ///
  /// In en, this message translates to:
  /// **'Movies'**
  String get navMovies;

  /// No description provided for @navSeries.
  ///
  /// In en, this message translates to:
  /// **'Series'**
  String get navSeries;

  /// No description provided for @navGuide.
  ///
  /// In en, this message translates to:
  /// **'Guide'**
  String get navGuide;

  /// No description provided for @navSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get navSearch;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @continueWatching.
  ///
  /// In en, this message translates to:
  /// **'Continue watching'**
  String get continueWatching;

  /// No description provided for @recentChannels.
  ///
  /// In en, this message translates to:
  /// **'Recent channels'**
  String get recentChannels;

  /// No description provided for @favoriteChannels.
  ///
  /// In en, this message translates to:
  /// **'Favorite channels'**
  String get favoriteChannels;

  /// No description provided for @quickAccess.
  ///
  /// In en, this message translates to:
  /// **'Quick access'**
  String get quickAccess;

  /// No description provided for @openGuide.
  ///
  /// In en, this message translates to:
  /// **'TV guide'**
  String get openGuide;

  /// No description provided for @openSearch.
  ///
  /// In en, this message translates to:
  /// **'Search all content'**
  String get openSearch;

  /// No description provided for @homeMoviesEmpty.
  ///
  /// In en, this message translates to:
  /// **'Movies will appear here'**
  String get homeMoviesEmpty;

  /// No description provided for @homeSeriesEmpty.
  ///
  /// In en, this message translates to:
  /// **'Series will appear here'**
  String get homeSeriesEmpty;

  /// No description provided for @noSourcesTitle.
  ///
  /// In en, this message translates to:
  /// **'No sources yet'**
  String get noSourcesTitle;

  /// No description provided for @noSourcesMessage.
  ///
  /// In en, this message translates to:
  /// **'Add an M3U playlist or Xtream account to start watching.'**
  String get noSourcesMessage;

  /// No description provided for @addSource.
  ///
  /// In en, this message translates to:
  /// **'Add source'**
  String get addSource;

  /// No description provided for @summaryLive.
  ///
  /// In en, this message translates to:
  /// **'Live channels'**
  String get summaryLive;

  /// No description provided for @summaryMovies.
  ///
  /// In en, this message translates to:
  /// **'Movies'**
  String get summaryMovies;

  /// No description provided for @summarySeries.
  ///
  /// In en, this message translates to:
  /// **'Series'**
  String get summarySeries;

  /// No description provided for @browseAll.
  ///
  /// In en, this message translates to:
  /// **'Browse'**
  String get browseAll;

  /// No description provided for @seeAll.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get seeAll;

  /// No description provided for @getStarted.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get getStarted;

  /// No description provided for @chooseSourceHint.
  ///
  /// In en, this message translates to:
  /// **'How do you want to add your source?'**
  String get chooseSourceHint;

  /// No description provided for @allCategories.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get allCategories;

  /// No description provided for @categoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get categoryTitle;

  /// No description provided for @searchIn.
  ///
  /// In en, this message translates to:
  /// **'Search in {section}'**
  String searchIn(String section);

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Channel, movie or series…'**
  String get searchHint;

  /// No description provided for @searchEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No results'**
  String get searchEmptyTitle;

  /// No description provided for @searchEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Try a different name or spelling.'**
  String get searchEmptyMessage;

  /// No description provided for @searchPromptTitle.
  ///
  /// In en, this message translates to:
  /// **'Search HStream'**
  String get searchPromptTitle;

  /// No description provided for @searchPromptMessage.
  ///
  /// In en, this message translates to:
  /// **'Find live channels, movies, and series by name.'**
  String get searchPromptMessage;

  /// No description provided for @noChannelsTitle.
  ///
  /// In en, this message translates to:
  /// **'No channels'**
  String get noChannelsTitle;

  /// No description provided for @noChannelsMessage.
  ///
  /// In en, this message translates to:
  /// **'This category is empty.'**
  String get noChannelsMessage;

  /// No description provided for @noMoviesTitle.
  ///
  /// In en, this message translates to:
  /// **'No movies'**
  String get noMoviesTitle;

  /// No description provided for @noMoviesMessage.
  ///
  /// In en, this message translates to:
  /// **'No movies found in this view.'**
  String get noMoviesMessage;

  /// No description provided for @noSeriesTitle.
  ///
  /// In en, this message translates to:
  /// **'No series'**
  String get noSeriesTitle;

  /// No description provided for @noSeriesMessage.
  ///
  /// In en, this message translates to:
  /// **'No series found in this view.'**
  String get noSeriesMessage;

  /// No description provided for @noFavoritesTitle.
  ///
  /// In en, this message translates to:
  /// **'No favorites yet'**
  String get noFavoritesTitle;

  /// No description provided for @noFavoritesMessage.
  ///
  /// In en, this message translates to:
  /// **'Tap the heart on a channel, movie, or series to save it here.'**
  String get noFavoritesMessage;

  /// No description provided for @noRecentsTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing watched yet'**
  String get noRecentsTitle;

  /// No description provided for @noRecentsMessage.
  ///
  /// In en, this message translates to:
  /// **'Channels you watch will appear here.'**
  String get noRecentsMessage;

  /// No description provided for @noDescription.
  ///
  /// In en, this message translates to:
  /// **'No description available.'**
  String get noDescription;

  /// No description provided for @now.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get now;

  /// No description provided for @nextProgram.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get nextProgram;

  /// No description provided for @addFavorite.
  ///
  /// In en, this message translates to:
  /// **'Add to favorites'**
  String get addFavorite;

  /// No description provided for @removeFavorite.
  ///
  /// In en, this message translates to:
  /// **'Remove from favorites'**
  String get removeFavorite;

  /// No description provided for @play.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get play;

  /// No description provided for @resume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get resume;

  /// No description provided for @resumeFrom.
  ///
  /// In en, this message translates to:
  /// **'Resume from {time}'**
  String resumeFrom(String time);

  /// No description provided for @episodes.
  ///
  /// In en, this message translates to:
  /// **'Episodes'**
  String get episodes;

  /// No description provided for @season.
  ///
  /// In en, this message translates to:
  /// **'Season {number}'**
  String season(int number);

  /// No description provided for @episode.
  ///
  /// In en, this message translates to:
  /// **'Episode {number}'**
  String episode(int number);

  /// No description provided for @seasonEpisode.
  ///
  /// In en, this message translates to:
  /// **'S{season} E{episode}'**
  String seasonEpisode(int season, int episode);

  /// No description provided for @episodesLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading episodes…'**
  String get episodesLoading;

  /// No description provided for @episodesError.
  ///
  /// In en, this message translates to:
  /// **'Episodes could not be loaded.'**
  String get episodesError;

  /// No description provided for @loadingMore.
  ///
  /// In en, this message translates to:
  /// **'Loading more…'**
  String get loadingMore;

  /// No description provided for @watchProgress.
  ///
  /// In en, this message translates to:
  /// **'{percent}% watched'**
  String watchProgress(int percent);

  /// No description provided for @watched.
  ///
  /// In en, this message translates to:
  /// **'Watched'**
  String get watched;

  /// No description provided for @typeLive.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get typeLive;

  /// No description provided for @typeMovie.
  ///
  /// In en, this message translates to:
  /// **'Movie'**
  String get typeMovie;

  /// No description provided for @typeSeries.
  ///
  /// In en, this message translates to:
  /// **'Series'**
  String get typeSeries;

  /// No description provided for @typeEpisode.
  ///
  /// In en, this message translates to:
  /// **'Episode'**
  String get typeEpisode;

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @filterLive.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get filterLive;

  /// No description provided for @filterMovies.
  ///
  /// In en, this message translates to:
  /// **'Movies'**
  String get filterMovies;

  /// No description provided for @filterSeries.
  ///
  /// In en, this message translates to:
  /// **'Series'**
  String get filterSeries;

  /// No description provided for @guideTitle.
  ///
  /// In en, this message translates to:
  /// **'TV guide'**
  String get guideTitle;

  /// No description provided for @guideEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No guide data'**
  String get guideEmptyTitle;

  /// No description provided for @guideEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Refresh the guide from Settings or add an EPG link to a source.'**
  String get guideEmptyMessage;

  /// No description provided for @guideNoChannels.
  ///
  /// In en, this message translates to:
  /// **'No channels with guide data'**
  String get guideNoChannels;

  /// No description provided for @guideNoChannelsMessage.
  ///
  /// In en, this message translates to:
  /// **'Channels appear here when their EPG ID matches the guide.'**
  String get guideNoChannelsMessage;

  /// No description provided for @refreshGuide.
  ///
  /// In en, this message translates to:
  /// **'Refresh guide'**
  String get refreshGuide;

  /// No description provided for @guideRefreshing.
  ///
  /// In en, this message translates to:
  /// **'Refreshing guide…'**
  String get guideRefreshing;

  /// No description provided for @guideRefreshed.
  ///
  /// In en, this message translates to:
  /// **'Guide updated: {count} programs'**
  String guideRefreshed(int count);

  /// No description provided for @guideRefreshFailed.
  ///
  /// In en, this message translates to:
  /// **'The guide could not be refreshed.'**
  String get guideRefreshFailed;

  /// No description provided for @noEpgSources.
  ///
  /// In en, this message translates to:
  /// **'No source has a guide link. You can add one in source settings.'**
  String get noEpgSources;

  /// No description provided for @programDetails.
  ///
  /// In en, this message translates to:
  /// **'Program details'**
  String get programDetails;

  /// No description provided for @watchChannel.
  ///
  /// In en, this message translates to:
  /// **'Watch channel'**
  String get watchChannel;

  /// No description provided for @noChannelsForGuide.
  ///
  /// In en, this message translates to:
  /// **'Add a live source to see the guide.'**
  String get noChannelsForGuide;

  /// No description provided for @playerLoading.
  ///
  /// In en, this message translates to:
  /// **'Opening stream…'**
  String get playerLoading;

  /// No description provided for @playerBuffering.
  ///
  /// In en, this message translates to:
  /// **'Buffering…'**
  String get playerBuffering;

  /// No description provided for @playerReconnecting.
  ///
  /// In en, this message translates to:
  /// **'Connection lost. Reconnecting ({attempt}/{max})…'**
  String playerReconnecting(int attempt, int max);

  /// No description provided for @playerErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Stream could not be opened'**
  String get playerErrorTitle;

  /// No description provided for @playerErrorMessage.
  ///
  /// In en, this message translates to:
  /// **'The source may be offline or blocked. Try again or pick another channel.'**
  String get playerErrorMessage;

  /// No description provided for @playerRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get playerRetry;

  /// No description provided for @playPause.
  ///
  /// In en, this message translates to:
  /// **'Play or pause'**
  String get playPause;

  /// No description provided for @seekBack.
  ///
  /// In en, this message translates to:
  /// **'Back 10 seconds'**
  String get seekBack;

  /// No description provided for @seekForward.
  ///
  /// In en, this message translates to:
  /// **'Forward 10 seconds'**
  String get seekForward;

  /// No description provided for @prevChannel.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get prevChannel;

  /// No description provided for @nextChannel.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get nextChannel;

  /// No description provided for @audioTrack.
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get audioTrack;

  /// No description provided for @subtitleTrack.
  ///
  /// In en, this message translates to:
  /// **'Subtitles'**
  String get subtitleTrack;

  /// No description provided for @videoSpeed.
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get videoSpeed;

  /// No description provided for @aspectRatio.
  ///
  /// In en, this message translates to:
  /// **'Aspect ratio'**
  String get aspectRatio;

  /// No description provided for @aspectContain.
  ///
  /// In en, this message translates to:
  /// **'Fit screen'**
  String get aspectContain;

  /// No description provided for @aspectCover.
  ///
  /// In en, this message translates to:
  /// **'Fill screen'**
  String get aspectCover;

  /// No description provided for @aspect16x9.
  ///
  /// In en, this message translates to:
  /// **'16:9'**
  String get aspect16x9;

  /// No description provided for @aspect4x3.
  ///
  /// In en, this message translates to:
  /// **'4:3'**
  String get aspect4x3;

  /// No description provided for @subtitlesOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get subtitlesOff;

  /// No description provided for @audioAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get audioAuto;

  /// No description provided for @stats.
  ///
  /// In en, this message translates to:
  /// **'Stream info'**
  String get stats;

  /// No description provided for @statsResolution.
  ///
  /// In en, this message translates to:
  /// **'Resolution'**
  String get statsResolution;

  /// No description provided for @statsVideoCodec.
  ///
  /// In en, this message translates to:
  /// **'Video codec'**
  String get statsVideoCodec;

  /// No description provided for @statsAudioCodec.
  ///
  /// In en, this message translates to:
  /// **'Audio codec'**
  String get statsAudioCodec;

  /// No description provided for @statsBitrate.
  ///
  /// In en, this message translates to:
  /// **'Bitrate'**
  String get statsBitrate;

  /// No description provided for @statsFps.
  ///
  /// In en, this message translates to:
  /// **'Frame rate'**
  String get statsFps;

  /// No description provided for @statsBuffer.
  ///
  /// In en, this message translates to:
  /// **'Buffer'**
  String get statsBuffer;

  /// No description provided for @statsDroppedFrames.
  ///
  /// In en, this message translates to:
  /// **'Dropped frames'**
  String get statsDroppedFrames;

  /// No description provided for @statsDecoder.
  ///
  /// In en, this message translates to:
  /// **'Decoder'**
  String get statsDecoder;

  /// No description provided for @statsHwdec.
  ///
  /// In en, this message translates to:
  /// **'Hardware'**
  String get statsHwdec;

  /// No description provided for @statsSwdec.
  ///
  /// In en, this message translates to:
  /// **'Software'**
  String get statsSwdec;

  /// No description provided for @statsChannel.
  ///
  /// In en, this message translates to:
  /// **'Channel'**
  String get statsChannel;

  /// No description provided for @sleepTimer.
  ///
  /// In en, this message translates to:
  /// **'Sleep timer'**
  String get sleepTimer;

  /// No description provided for @sleepTimerOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get sleepTimerOff;

  /// No description provided for @sleepTimerMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} minutes'**
  String sleepTimerMinutes(int minutes);

  /// No description provided for @sleepTimerSet.
  ///
  /// In en, this message translates to:
  /// **'Sleep timer set for {minutes} min'**
  String sleepTimerSet(int minutes);

  /// No description provided for @sleepTimerEnded.
  ///
  /// In en, this message translates to:
  /// **'Sleep timer ended. Playback paused.'**
  String get sleepTimerEnded;

  /// No description provided for @sleepTimerMinutesLeft.
  ///
  /// In en, this message translates to:
  /// **'Sleep timer: {minutes} min'**
  String sleepTimerMinutesLeft(int minutes);

  /// No description provided for @pip.
  ///
  /// In en, this message translates to:
  /// **'Picture in picture'**
  String get pip;

  /// No description provided for @pipUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Picture-in-picture is not supported on this device.'**
  String get pipUnsupported;

  /// No description provided for @upNext.
  ///
  /// In en, this message translates to:
  /// **'Playing next: {title}'**
  String upNext(String title);

  /// No description provided for @noStreamUrl.
  ///
  /// In en, this message translates to:
  /// **'No stream URL was found for this item.'**
  String get noStreamUrl;

  /// No description provided for @channelNumberShort.
  ///
  /// In en, this message translates to:
  /// **'No. {number}'**
  String channelNumberShort(int number);

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Midnight'**
  String get themeDark;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Daylight'**
  String get themeLight;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get languageSystem;

  /// No description provided for @languageDevice.
  ///
  /// In en, this message translates to:
  /// **'Device language'**
  String get languageDevice;

  /// No description provided for @languageTurkish.
  ///
  /// In en, this message translates to:
  /// **'Türkçe'**
  String get languageTurkish;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @playback.
  ///
  /// In en, this message translates to:
  /// **'Playback'**
  String get playback;

  /// No description provided for @hardwareDecoding.
  ///
  /// In en, this message translates to:
  /// **'Hardware decoding'**
  String get hardwareDecoding;

  /// No description provided for @hardwareDecodingDesc.
  ///
  /// In en, this message translates to:
  /// **'Uses the device decoder when available. Turn off if video is distorted.'**
  String get hardwareDecodingDesc;

  /// No description provided for @hwAuto.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get hwAuto;

  /// No description provided for @hwSoftware.
  ///
  /// In en, this message translates to:
  /// **'Software only'**
  String get hwSoftware;

  /// No description provided for @bufferMode.
  ///
  /// In en, this message translates to:
  /// **'Buffer'**
  String get bufferMode;

  /// No description provided for @bufferLowLatency.
  ///
  /// In en, this message translates to:
  /// **'Low latency'**
  String get bufferLowLatency;

  /// No description provided for @bufferLowLatencyDesc.
  ///
  /// In en, this message translates to:
  /// **'Faster channel changes; needs a stable connection.'**
  String get bufferLowLatencyDesc;

  /// No description provided for @bufferBalanced.
  ///
  /// In en, this message translates to:
  /// **'Balanced'**
  String get bufferBalanced;

  /// No description provided for @bufferBalancedDesc.
  ///
  /// In en, this message translates to:
  /// **'Balanced memory use and smoother playback.'**
  String get bufferBalancedDesc;

  /// No description provided for @autoPlayNext.
  ///
  /// In en, this message translates to:
  /// **'Auto-play next episode'**
  String get autoPlayNext;

  /// No description provided for @autoPlayNextDesc.
  ///
  /// In en, this message translates to:
  /// **'When an episode ends, continue with the next one in the series.'**
  String get autoPlayNextDesc;

  /// No description provided for @defaultSpeed.
  ///
  /// In en, this message translates to:
  /// **'Default speed'**
  String get defaultSpeed;

  /// No description provided for @audioDelay.
  ///
  /// In en, this message translates to:
  /// **'Audio delay'**
  String get audioDelay;

  /// No description provided for @audioDelayDesc.
  ///
  /// In en, this message translates to:
  /// **'Adjust when sound does not match the picture. Positive delays audio, negative advances it.'**
  String get audioDelayDesc;

  /// No description provided for @defaultAspect.
  ///
  /// In en, this message translates to:
  /// **'Default aspect ratio'**
  String get defaultAspect;

  /// No description provided for @profilesSection.
  ///
  /// In en, this message translates to:
  /// **'Profiles'**
  String get profilesSection;

  /// No description provided for @profilesDesc.
  ///
  /// In en, this message translates to:
  /// **'Each profile has its own sources, favorites, history, and parental locks.'**
  String get profilesDesc;

  /// No description provided for @manageProfiles.
  ///
  /// In en, this message translates to:
  /// **'Manage profiles'**
  String get manageProfiles;

  /// No description provided for @sourcesSection.
  ///
  /// In en, this message translates to:
  /// **'Sources'**
  String get sourcesSection;

  /// No description provided for @sourcesDesc.
  ///
  /// In en, this message translates to:
  /// **'M3U playlists and Xtream accounts in this profile.'**
  String get sourcesDesc;

  /// No description provided for @manageSources.
  ///
  /// In en, this message translates to:
  /// **'Manage sources'**
  String get manageSources;

  /// No description provided for @guideSection.
  ///
  /// In en, this message translates to:
  /// **'TV guide'**
  String get guideSection;

  /// No description provided for @guideSectionDesc.
  ///
  /// In en, this message translates to:
  /// **'Refresh program data for your sources.'**
  String get guideSectionDesc;

  /// No description provided for @refreshAllGuides.
  ///
  /// In en, this message translates to:
  /// **'Refresh all guides'**
  String get refreshAllGuides;

  /// No description provided for @parentalSection.
  ///
  /// In en, this message translates to:
  /// **'Parental controls'**
  String get parentalSection;

  /// No description provided for @parentalDesc.
  ///
  /// In en, this message translates to:
  /// **'Hide categories behind a 4-digit PIN.'**
  String get parentalDesc;

  /// No description provided for @manageParental.
  ///
  /// In en, this message translates to:
  /// **'Set up parental controls'**
  String get manageParental;

  /// No description provided for @storageSection.
  ///
  /// In en, this message translates to:
  /// **'Storage'**
  String get storageSection;

  /// No description provided for @clearHistory.
  ///
  /// In en, this message translates to:
  /// **'Clear watch history'**
  String get clearHistory;

  /// No description provided for @clearHistoryDesc.
  ///
  /// In en, this message translates to:
  /// **'Removes continue-watching and recent channels for this profile.'**
  String get clearHistoryDesc;

  /// No description provided for @clearHistoryDone.
  ///
  /// In en, this message translates to:
  /// **'Watch history cleared.'**
  String get clearHistoryDone;

  /// No description provided for @clearHistoryConfirm.
  ///
  /// In en, this message translates to:
  /// **'Clear watch history?'**
  String get clearHistoryConfirm;

  /// No description provided for @clearHistoryConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Progress for movies and episodes in this profile will be lost.'**
  String get clearHistoryConfirmMessage;

  /// No description provided for @aboutSection.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get aboutSection;

  /// No description provided for @versionLabel.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String versionLabel(String version);

  /// No description provided for @checkUpdates.
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get checkUpdates;

  /// No description provided for @updateTitle.
  ///
  /// In en, this message translates to:
  /// **'Software update'**
  String get updateTitle;

  /// No description provided for @updateChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking for updates…'**
  String get updateChecking;

  /// No description provided for @updateUpToDate.
  ///
  /// In en, this message translates to:
  /// **'You\'re using the latest version.'**
  String get updateUpToDate;

  /// No description provided for @updateAvailable.
  ///
  /// In en, this message translates to:
  /// **'Version {version} is available'**
  String updateAvailable(String version);

  /// No description provided for @updateNotes.
  ///
  /// In en, this message translates to:
  /// **'What\'s new'**
  String get updateNotes;

  /// No description provided for @updateDownload.
  ///
  /// In en, this message translates to:
  /// **'Download update'**
  String get updateDownload;

  /// No description provided for @updateDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading… {percent}%'**
  String updateDownloading(int percent);

  /// No description provided for @updateReady.
  ///
  /// In en, this message translates to:
  /// **'Update downloaded. Continue to install.'**
  String get updateReady;

  /// No description provided for @updateInstall.
  ///
  /// In en, this message translates to:
  /// **'Install update'**
  String get updateInstall;

  /// No description provided for @updateInstalling.
  ///
  /// In en, this message translates to:
  /// **'Opening installer…'**
  String get updateInstalling;

  /// No description provided for @updateFailed.
  ///
  /// In en, this message translates to:
  /// **'The update check failed.'**
  String get updateFailed;

  /// No description provided for @updateDownloadFailed.
  ///
  /// In en, this message translates to:
  /// **'The download failed. Try again.'**
  String get updateDownloadFailed;

  /// No description provided for @updateVerifyFailed.
  ///
  /// In en, this message translates to:
  /// **'The downloaded file could not be verified.'**
  String get updateVerifyFailed;

  /// No description provided for @updatePermissionNeeded.
  ///
  /// In en, this message translates to:
  /// **'Allow HStream to install updates, then tap Install again.'**
  String get updatePermissionNeeded;

  /// No description provided for @updateInstallStarted.
  ///
  /// In en, this message translates to:
  /// **'Follow the system prompt to install.'**
  String get updateInstallStarted;

  /// No description provided for @updateNoAsset.
  ///
  /// In en, this message translates to:
  /// **'This release has no APK to install.'**
  String get updateNoAsset;

  /// No description provided for @updateInstallBlocked.
  ///
  /// In en, this message translates to:
  /// **'The installer could not be started.'**
  String get updateInstallBlocked;

  /// No description provided for @updateNetworkError.
  ///
  /// In en, this message translates to:
  /// **'Could not reach the update server.'**
  String get updateNetworkError;

  /// No description provided for @licenses.
  ///
  /// In en, this message translates to:
  /// **'Open-source licenses'**
  String get licenses;

  /// No description provided for @releaseNotesTitle.
  ///
  /// In en, this message translates to:
  /// **'What changed in HStream 2'**
  String get releaseNotesTitle;

  /// No description provided for @releaseNotesBody.
  ///
  /// In en, this message translates to:
  /// **'HStream 2 is a complete rebuild. Old settings and playlists are not carried over; add your sources again and remove the old playlist files from your device.'**
  String get releaseNotesBody;

  /// No description provided for @server.
  ///
  /// In en, this message translates to:
  /// **'Server'**
  String get server;

  /// No description provided for @lastSync.
  ///
  /// In en, this message translates to:
  /// **'Last updated: {when}'**
  String lastSync(String when);

  /// No description provided for @neverSynced.
  ///
  /// In en, this message translates to:
  /// **'Never updated'**
  String get neverSynced;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @refreshSource.
  ///
  /// In en, this message translates to:
  /// **'Refresh content and guide'**
  String get refreshSource;

  /// No description provided for @editSource.
  ///
  /// In en, this message translates to:
  /// **'Edit source'**
  String get editSource;

  /// No description provided for @deleteSource.
  ///
  /// In en, this message translates to:
  /// **'Delete source'**
  String get deleteSource;

  /// No description provided for @deleteSourceConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\"?'**
  String deleteSourceConfirm(String name);

  /// No description provided for @deleteSourceConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Its channels, movies, series, favorites, and history will be removed from this profile.'**
  String get deleteSourceConfirmMessage;

  /// No description provided for @sourceRefreshed.
  ///
  /// In en, this message translates to:
  /// **'{name} updated'**
  String sourceRefreshed(String name);

  /// No description provided for @sourceRefreshFailed.
  ///
  /// In en, this message translates to:
  /// **'{name} could not be updated'**
  String sourceRefreshFailed(String name);

  /// No description provided for @addSourceSource.
  ///
  /// In en, this message translates to:
  /// **'Add source'**
  String get addSourceSource;

  /// No description provided for @epgUrlLabel.
  ///
  /// In en, this message translates to:
  /// **'TV guide link (optional)'**
  String get epgUrlLabel;

  /// No description provided for @epgUrlInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid http(s) link or leave it empty.'**
  String get epgUrlInvalid;

  /// No description provided for @userAgentLabel.
  ///
  /// In en, this message translates to:
  /// **'User-Agent (optional)'**
  String get userAgentLabel;

  /// No description provided for @credentialsNote.
  ///
  /// In en, this message translates to:
  /// **'Credentials are stored only in the device\'s secure storage.'**
  String get credentialsNote;

  /// No description provided for @changeCredentials.
  ///
  /// In en, this message translates to:
  /// **'Change username or password'**
  String get changeCredentials;

  /// No description provided for @credentialsUpdated.
  ///
  /// In en, this message translates to:
  /// **'Sign-in details updated.'**
  String get credentialsUpdated;

  /// No description provided for @kindXtream.
  ///
  /// In en, this message translates to:
  /// **'Xtream Codes'**
  String get kindXtream;

  /// No description provided for @kindM3uUrl.
  ///
  /// In en, this message translates to:
  /// **'M3U Playlist (Link)'**
  String get kindM3uUrl;

  /// No description provided for @kindM3uFile.
  ///
  /// In en, this message translates to:
  /// **'Local M3U File'**
  String get kindM3uFile;

  /// No description provided for @noSourcesMessageShort.
  ///
  /// In en, this message translates to:
  /// **'Add a source to start watching.'**
  String get noSourcesMessageShort;

  /// No description provided for @resyncAll.
  ///
  /// In en, this message translates to:
  /// **'Refresh all sources'**
  String get resyncAll;

  /// No description provided for @resyncAllDone.
  ///
  /// In en, this message translates to:
  /// **'All sources refreshed.'**
  String get resyncAllDone;

  /// No description provided for @syncRunning.
  ///
  /// In en, this message translates to:
  /// **'Refreshing…'**
  String get syncRunning;

  /// No description provided for @profilesTitle.
  ///
  /// In en, this message translates to:
  /// **'Profiles'**
  String get profilesTitle;

  /// No description provided for @addProfile.
  ///
  /// In en, this message translates to:
  /// **'Add profile'**
  String get addProfile;

  /// No description provided for @profileNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Profile name'**
  String get profileNameLabel;

  /// No description provided for @profileNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a profile name.'**
  String get profileNameRequired;

  /// No description provided for @renameProfile.
  ///
  /// In en, this message translates to:
  /// **'Rename profile'**
  String get renameProfile;

  /// No description provided for @deleteProfile.
  ///
  /// In en, this message translates to:
  /// **'Delete profile'**
  String get deleteProfile;

  /// No description provided for @deleteProfileConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\"?'**
  String deleteProfileConfirm(String name);

  /// No description provided for @deleteProfileConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Sources, favorites, history, and parental locks of this profile will be removed.'**
  String get deleteProfileConfirmMessage;

  /// No description provided for @lastProfileHint.
  ///
  /// In en, this message translates to:
  /// **'You can\'t delete the only profile.'**
  String get lastProfileHint;

  /// No description provided for @profileSwitched.
  ///
  /// In en, this message translates to:
  /// **'Switched to {name}'**
  String profileSwitched(String name);

  /// No description provided for @parentalTitle.
  ///
  /// In en, this message translates to:
  /// **'Parental controls'**
  String get parentalTitle;

  /// No description provided for @parentalCreatePin.
  ///
  /// In en, this message translates to:
  /// **'Create a 4-digit PIN'**
  String get parentalCreatePin;

  /// No description provided for @parentalEnterPin.
  ///
  /// In en, this message translates to:
  /// **'Enter your PIN'**
  String get parentalEnterPin;

  /// No description provided for @parentalConfirmPin.
  ///
  /// In en, this message translates to:
  /// **'Repeat the PIN'**
  String get parentalConfirmPin;

  /// No description provided for @parentalPinMismatch.
  ///
  /// In en, this message translates to:
  /// **'PINs don\'t match.'**
  String get parentalPinMismatch;

  /// No description provided for @parentalPinInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter exactly 4 digits.'**
  String get parentalPinInvalid;

  /// No description provided for @parentalPinWrong.
  ///
  /// In en, this message translates to:
  /// **'Incorrect PIN.'**
  String get parentalPinWrong;

  /// No description provided for @parentalPinTooMany.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Wait a moment.'**
  String get parentalPinTooMany;

  /// No description provided for @parentalPinSet.
  ///
  /// In en, this message translates to:
  /// **'PIN saved.'**
  String get parentalPinSet;

  /// No description provided for @parentalPinChanged.
  ///
  /// In en, this message translates to:
  /// **'PIN changed.'**
  String get parentalPinChanged;

  /// No description provided for @parentalPinRemoved.
  ///
  /// In en, this message translates to:
  /// **'PIN removed. Locks are cleared.'**
  String get parentalPinRemoved;

  /// No description provided for @parentalChangePin.
  ///
  /// In en, this message translates to:
  /// **'Change PIN'**
  String get parentalChangePin;

  /// No description provided for @parentalRemovePin.
  ///
  /// In en, this message translates to:
  /// **'Remove PIN'**
  String get parentalRemovePin;

  /// No description provided for @parentalLockCategories.
  ///
  /// In en, this message translates to:
  /// **'Locked categories'**
  String get parentalLockCategories;

  /// No description provided for @parentalLockCategoriesDesc.
  ///
  /// In en, this message translates to:
  /// **'Locked categories and their content are hidden in Live, Movies, Series, and Search.'**
  String get parentalLockCategoriesDesc;

  /// No description provided for @parentalNoCategories.
  ///
  /// In en, this message translates to:
  /// **'No categories to lock yet. Add a source first.'**
  String get parentalNoCategories;

  /// No description provided for @parentalIntro.
  ///
  /// In en, this message translates to:
  /// **'Set a 4-digit PIN, then choose the categories to hide. The PIN is stored as a salted hash on this device.'**
  String get parentalIntro;

  /// No description provided for @parentalUnlockedNote.
  ///
  /// In en, this message translates to:
  /// **'Categories are unlocked for this session.'**
  String get parentalUnlockedNote;

  /// No description provided for @parentalCategoryKindLive.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get parentalCategoryKindLive;

  /// No description provided for @parentalCategoryKindMovies.
  ///
  /// In en, this message translates to:
  /// **'Movies'**
  String get parentalCategoryKindMovies;

  /// No description provided for @parentalCategoryKindSeries.
  ///
  /// In en, this message translates to:
  /// **'Series'**
  String get parentalCategoryKindSeries;

  /// No description provided for @removePinConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove parental PIN?'**
  String get removePinConfirm;

  /// No description provided for @removePinConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'All category locks for this profile will be removed.'**
  String get removePinConfirmMessage;

  /// No description provided for @pinContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get pinContinue;

  /// No description provided for @sleepTimerChip.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String sleepTimerChip(int minutes);

  /// No description provided for @active.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get active;

  /// No description provided for @noEpisodes.
  ///
  /// In en, this message translates to:
  /// **'No episodes found for this series.'**
  String get noEpisodes;

  /// No description provided for @nowPlaying.
  ///
  /// In en, this message translates to:
  /// **'Now on {channel}'**
  String nowPlaying(String channel);

  /// No description provided for @channelsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} channels'**
  String channelsCount(int count);

  /// No description provided for @moviesCount.
  ///
  /// In en, this message translates to:
  /// **'{count} movies'**
  String moviesCount(int count);

  /// No description provided for @seriesCount.
  ///
  /// In en, this message translates to:
  /// **'{count} series'**
  String seriesCount(int count);

  /// No description provided for @backToTop.
  ///
  /// In en, this message translates to:
  /// **'Back to top'**
  String get backToTop;

  /// No description provided for @allFavorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get allFavorites;

  /// No description provided for @unlockCategory.
  ///
  /// In en, this message translates to:
  /// **'Locked category. Enter PIN to view.'**
  String get unlockCategory;

  /// No description provided for @switchProfile.
  ///
  /// In en, this message translates to:
  /// **'Switch profile'**
  String get switchProfile;

  /// No description provided for @releaseNotes.
  ///
  /// In en, this message translates to:
  /// **'Release notes'**
  String get releaseNotes;

  /// No description provided for @updateLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get updateLater;

  /// No description provided for @connect.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get connect;

  /// No description provided for @showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePassword;

  /// No description provided for @syncStageReadingFile.
  ///
  /// In en, this message translates to:
  /// **'Reading file…'**
  String get syncStageReadingFile;

  /// No description provided for @descriptionTitle.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get descriptionTitle;

  /// No description provided for @episodesInSeason.
  ///
  /// In en, this message translates to:
  /// **'Episodes in this season'**
  String get episodesInSeason;

  /// No description provided for @hapticFeedback.
  ///
  /// In en, this message translates to:
  /// **'Haptic feedback'**
  String get hapticFeedback;

  /// No description provided for @hapticFeedbackDesc.
  ///
  /// In en, this message translates to:
  /// **'Vibrates lightly when you tap buttons.'**
  String get hapticFeedbackDesc;

  /// No description provided for @download.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get download;

  /// No description provided for @downloads.
  ///
  /// In en, this message translates to:
  /// **'Downloads'**
  String get downloads;

  /// No description provided for @downloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading… {percent}%'**
  String downloading(int percent);

  /// No description provided for @downloaded.
  ///
  /// In en, this message translates to:
  /// **'Downloaded'**
  String get downloaded;

  /// No description provided for @downloadQueued.
  ///
  /// In en, this message translates to:
  /// **'Queued'**
  String get downloadQueued;

  /// No description provided for @downloadFailed.
  ///
  /// In en, this message translates to:
  /// **'Download failed'**
  String get downloadFailed;

  /// No description provided for @deleteDownload.
  ///
  /// In en, this message translates to:
  /// **'Delete download'**
  String get deleteDownload;

  /// No description provided for @downloadDeleted.
  ///
  /// In en, this message translates to:
  /// **'Download deleted.'**
  String get downloadDeleted;

  /// No description provided for @downloadStarted.
  ///
  /// In en, this message translates to:
  /// **'Download started.'**
  String get downloadStarted;

  /// No description provided for @leftOffAt.
  ///
  /// In en, this message translates to:
  /// **'Left off at {time}'**
  String leftOffAt(String time);

  /// No description provided for @fullscreen.
  ///
  /// In en, this message translates to:
  /// **'Full screen'**
  String get fullscreen;

  /// No description provided for @exitFullscreen.
  ///
  /// In en, this message translates to:
  /// **'Exit full screen'**
  String get exitFullscreen;

  /// No description provided for @lockControls.
  ///
  /// In en, this message translates to:
  /// **'Lock controls'**
  String get lockControls;

  /// No description provided for @unlockControls.
  ///
  /// In en, this message translates to:
  /// **'Unlock controls'**
  String get unlockControls;

  /// No description provided for @themeDarkRed.
  ///
  /// In en, this message translates to:
  /// **'Burgundy'**
  String get themeDarkRed;

  /// No description provided for @themeDarkNavy.
  ///
  /// In en, this message translates to:
  /// **'Ocean'**
  String get themeDarkNavy;

  /// No description provided for @themeDarkEmerald.
  ///
  /// In en, this message translates to:
  /// **'Emerald'**
  String get themeDarkEmerald;

  /// No description provided for @quickAccessDesc.
  ///
  /// In en, this message translates to:
  /// **'Choose the shortcuts shown on the home screen.'**
  String get quickAccessDesc;

  /// No description provided for @activeDownloads.
  ///
  /// In en, this message translates to:
  /// **'Active downloads'**
  String get activeDownloads;

  /// No description provided for @completedDownloads.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get completedDownloads;

  /// No description provided for @downloadEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No downloads yet'**
  String get downloadEmptyTitle;

  /// No description provided for @downloadEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Movies and episodes you download appear here.'**
  String get downloadEmptyMessage;

  /// No description provided for @otherDownloads.
  ///
  /// In en, this message translates to:
  /// **'Other downloads'**
  String get otherDownloads;

  /// No description provided for @removeRecent.
  ///
  /// In en, this message translates to:
  /// **'Remove from list'**
  String get removeRecent;

  /// No description provided for @removeRecentTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove from list?'**
  String get removeRecentTitle;

  /// No description provided for @removeRecentMessage.
  ///
  /// In en, this message translates to:
  /// **'This item will be removed from your watch history.'**
  String get removeRecentMessage;

  /// No description provided for @removedFromRecents.
  ///
  /// In en, this message translates to:
  /// **'Removed from list.'**
  String get removedFromRecents;

  /// No description provided for @qualityLabel.
  ///
  /// In en, this message translates to:
  /// **'Quality'**
  String get qualityLabel;

  /// No description provided for @playerSettings.
  ///
  /// In en, this message translates to:
  /// **'Player settings'**
  String get playerSettings;

  /// No description provided for @nextEpisode.
  ///
  /// In en, this message translates to:
  /// **'Next episode'**
  String get nextEpisode;

  /// No description provided for @previousEpisode.
  ///
  /// In en, this message translates to:
  /// **'Previous episode'**
  String get previousEpisode;

  /// No description provided for @audioAndSubtitles.
  ///
  /// In en, this message translates to:
  /// **'Audio & subtitles'**
  String get audioAndSubtitles;

  /// No description provided for @pause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pause;

  /// No description provided for @downloadInProgress.
  ///
  /// In en, this message translates to:
  /// **'Downloading…'**
  String get downloadInProgress;

  /// No description provided for @themeSystemDesc.
  ///
  /// In en, this message translates to:
  /// **'Follows your device theme.'**
  String get themeSystemDesc;

  /// No description provided for @themeLightDesc.
  ///
  /// In en, this message translates to:
  /// **'Bright, minimal interface.'**
  String get themeLightDesc;

  /// No description provided for @themeDarkDesc.
  ///
  /// In en, this message translates to:
  /// **'Dark neutral surfaces with amber accent.'**
  String get themeDarkDesc;

  /// No description provided for @themeDarkRedDesc.
  ///
  /// In en, this message translates to:
  /// **'Deep red tones.'**
  String get themeDarkRedDesc;

  /// No description provided for @themeDarkNavyDesc.
  ///
  /// In en, this message translates to:
  /// **'Deep navy tones.'**
  String get themeDarkNavyDesc;

  /// No description provided for @themeDarkEmeraldDesc.
  ///
  /// In en, this message translates to:
  /// **'Deep emerald tones.'**
  String get themeDarkEmeraldDesc;

  /// No description provided for @readMore.
  ///
  /// In en, this message translates to:
  /// **'Read more'**
  String get readMore;

  /// No description provided for @showLess.
  ///
  /// In en, this message translates to:
  /// **'Show less'**
  String get showLess;

  /// No description provided for @bufferHighStability.
  ///
  /// In en, this message translates to:
  /// **'Large buffer'**
  String get bufferHighStability;

  /// No description provided for @bufferHighStabilityDesc.
  ///
  /// In en, this message translates to:
  /// **'Reduces stutter on slow or unstable connections; uses more memory.'**
  String get bufferHighStabilityDesc;

  /// No description provided for @activeProfile.
  ///
  /// In en, this message translates to:
  /// **'Active profile'**
  String get activeProfile;

  /// No description provided for @moreOptions.
  ///
  /// In en, this message translates to:
  /// **'Options'**
  String get moreOptions;

  /// No description provided for @bufferSettings.
  ///
  /// In en, this message translates to:
  /// **'Buffer setting'**
  String get bufferSettings;

  /// No description provided for @quickAccessSelected.
  ///
  /// In en, this message translates to:
  /// **'{count} of {total} selected'**
  String quickAccessSelected(int count, int total);

  /// No description provided for @audioAutoDesc.
  ///
  /// In en, this message translates to:
  /// **'App language: {language}'**
  String audioAutoDesc(String language);

  /// No description provided for @playerTracksHint.
  ///
  /// In en, this message translates to:
  /// **'Your choice is remembered for this series.'**
  String get playerTracksHint;

  /// No description provided for @animations.
  ///
  /// In en, this message translates to:
  /// **'Animations'**
  String get animations;

  /// No description provided for @animationsDesc.
  ///
  /// In en, this message translates to:
  /// **'Smooth transitions and motion effects. Turn off for maximum speed.'**
  String get animationsDesc;

  /// No description provided for @gridView.
  ///
  /// In en, this message translates to:
  /// **'Grid view'**
  String get gridView;

  /// No description provided for @listView.
  ///
  /// In en, this message translates to:
  /// **'List view'**
  String get listView;

  /// No description provided for @volume.
  ///
  /// In en, this message translates to:
  /// **'Volume'**
  String get volume;

  /// No description provided for @brightness.
  ///
  /// In en, this message translates to:
  /// **'Brightness'**
  String get brightness;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'tr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'tr':
      return AppLocalizationsTr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
