import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_km.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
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
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('km'),
  ];

  /// No description provided for @stagingBanner.
  ///
  /// In en, this message translates to:
  /// **'DamPkaStaging · Test environment'**
  String get stagingBanner;

  /// No description provided for @libraryCurrentSelection.
  ///
  /// In en, this message translates to:
  /// **'Current selection'**
  String get libraryCurrentSelection;

  /// No description provided for @libraryTagline.
  ///
  /// In en, this message translates to:
  /// **'Your little green corner'**
  String get libraryTagline;

  /// No description provided for @libraryDiscover.
  ///
  /// In en, this message translates to:
  /// **'Discover plants'**
  String get libraryDiscover;

  /// No description provided for @libraryPreviewIntro.
  ///
  /// In en, this message translates to:
  /// **'Preview catalogue · published plants only in the app.'**
  String get libraryPreviewIntro;

  /// No description provided for @libraryIntro.
  ///
  /// In en, this message translates to:
  /// **'Find a plant that fits your space.'**
  String get libraryIntro;

  /// No description provided for @librarySearchTitle.
  ///
  /// In en, this message translates to:
  /// **'Search plants'**
  String get librarySearchTitle;

  /// No description provided for @librarySearchSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Find plants by name.'**
  String get librarySearchSubtitle;

  /// No description provided for @libraryPlantName.
  ///
  /// In en, this message translates to:
  /// **'Plant name'**
  String get libraryPlantName;

  /// No description provided for @librarySearchHelp.
  ///
  /// In en, this message translates to:
  /// **'Search by common, Khmer or scientific name'**
  String get librarySearchHelp;

  /// No description provided for @librarySearchAction.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get librarySearchAction;

  /// No description provided for @librarySearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search by plant name...'**
  String get librarySearchHint;

  /// No description provided for @librarySearchTooLong.
  ///
  /// In en, this message translates to:
  /// **'Use 100 characters or fewer.'**
  String get librarySearchTooLong;

  /// No description provided for @libraryAllCategories.
  ///
  /// In en, this message translates to:
  /// **'All five plant categories'**
  String get libraryAllCategories;

  /// No description provided for @libraryCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get libraryCategory;

  /// No description provided for @libraryDifficulty.
  ///
  /// In en, this message translates to:
  /// **'Difficulty'**
  String get libraryDifficulty;

  /// No description provided for @libraryAllPlants.
  ///
  /// In en, this message translates to:
  /// **'All plants'**
  String get libraryAllPlants;

  /// No description provided for @libraryAllDifficulties.
  ///
  /// In en, this message translates to:
  /// **'All difficulties'**
  String get libraryAllDifficulties;

  /// No description provided for @libraryCategoryTable.
  ///
  /// In en, this message translates to:
  /// **'Indoor (on table)'**
  String get libraryCategoryTable;

  /// No description provided for @libraryCategoryFloor.
  ///
  /// In en, this message translates to:
  /// **'Indoor (on floor)'**
  String get libraryCategoryFloor;

  /// No description provided for @libraryCategoryEdible.
  ///
  /// In en, this message translates to:
  /// **'Balcony (edible / herb)'**
  String get libraryCategoryEdible;

  /// No description provided for @libraryCategoryFlowers.
  ///
  /// In en, this message translates to:
  /// **'Balcony (flowers/vines)'**
  String get libraryCategoryFlowers;

  /// No description provided for @libraryCategoryOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get libraryCategoryOther;

  /// No description provided for @libraryEasy.
  ///
  /// In en, this message translates to:
  /// **'Easy'**
  String get libraryEasy;

  /// No description provided for @libraryMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get libraryMedium;

  /// No description provided for @libraryHard.
  ///
  /// In en, this message translates to:
  /// **'Hard'**
  String get libraryHard;

  /// No description provided for @libraryFiltersTitle.
  ///
  /// In en, this message translates to:
  /// **'Plant filters'**
  String get libraryFiltersTitle;

  /// No description provided for @libraryApplyFilters.
  ///
  /// In en, this message translates to:
  /// **'Apply filters'**
  String get libraryApplyFilters;

  /// No description provided for @libraryFilterPlants.
  ///
  /// In en, this message translates to:
  /// **'Filter plants'**
  String get libraryFilterPlants;

  /// No description provided for @libraryFilterHelp.
  ///
  /// In en, this message translates to:
  /// **'Choose a category and difficulty, then apply your filters.'**
  String get libraryFilterHelp;

  /// No description provided for @librarySearchResults.
  ///
  /// In en, this message translates to:
  /// **'Search results'**
  String get librarySearchResults;

  /// No description provided for @libraryMatchingPlants.
  ///
  /// In en, this message translates to:
  /// **'Matching plants'**
  String get libraryMatchingPlants;

  /// No description provided for @librarySelectedFilters.
  ///
  /// In en, this message translates to:
  /// **'Selected filters'**
  String get librarySelectedFilters;

  /// No description provided for @libraryPreviewResults.
  ///
  /// In en, this message translates to:
  /// **'Design examples only. Real results use published catalogue data.'**
  String get libraryPreviewResults;

  /// No description provided for @libraryResultsDescription.
  ///
  /// In en, this message translates to:
  /// **'Plants matching your search and filters.'**
  String get libraryResultsDescription;

  /// No description provided for @libraryChangeFilters.
  ///
  /// In en, this message translates to:
  /// **'Change filters'**
  String get libraryChangeFilters;

  /// No description provided for @libraryClearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get libraryClearSearch;

  /// No description provided for @libraryClearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get libraryClearFilters;

  /// No description provided for @libraryBrowsePlants.
  ///
  /// In en, this message translates to:
  /// **'Browse plants'**
  String get libraryBrowsePlants;

  /// No description provided for @libraryDesignPreview.
  ///
  /// In en, this message translates to:
  /// **'DESIGN PREVIEW'**
  String get libraryDesignPreview;

  /// No description provided for @libraryNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No plants found'**
  String get libraryNoMatches;

  /// No description provided for @libraryNoMatchesHelp.
  ///
  /// In en, this message translates to:
  /// **'Try another plant name or adjust your filters to see more plants.'**
  String get libraryNoMatchesHelp;

  /// No description provided for @libraryPhotoUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Photo unavailable'**
  String get libraryPhotoUnavailable;

  /// No description provided for @libraryTab.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get libraryTab;

  /// No description provided for @libraryGardenTab.
  ///
  /// In en, this message translates to:
  /// **'My Garden'**
  String get libraryGardenTab;

  /// No description provided for @libraryRemindersTab.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get libraryRemindersTab;

  /// No description provided for @libraryInfoTab.
  ///
  /// In en, this message translates to:
  /// **'Info'**
  String get libraryInfoTab;

  /// No description provided for @libraryLoadingHeading.
  ///
  /// In en, this message translates to:
  /// **'Loading the Library'**
  String get libraryLoadingHeading;

  /// No description provided for @libraryLoadingTitle.
  ///
  /// In en, this message translates to:
  /// **'Loading plants'**
  String get libraryLoadingTitle;

  /// No description provided for @libraryLoadingExplanation.
  ///
  /// In en, this message translates to:
  /// **'The plant library is loading. Your private garden remains protected.'**
  String get libraryLoadingExplanation;

  /// No description provided for @libraryEmptyHeading.
  ///
  /// In en, this message translates to:
  /// **'Library in preparation'**
  String get libraryEmptyHeading;

  /// No description provided for @libraryEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No published plants yet'**
  String get libraryEmptyTitle;

  /// No description provided for @libraryEmptyExplanation.
  ///
  /// In en, this message translates to:
  /// **'The existing records are preserved. Unpublished plants are not released to the public catalogue.'**
  String get libraryEmptyExplanation;

  /// No description provided for @libraryErrorHeading.
  ///
  /// In en, this message translates to:
  /// **'Unable to load the Library'**
  String get libraryErrorHeading;

  /// No description provided for @libraryErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Plants could not be loaded'**
  String get libraryErrorTitle;

  /// No description provided for @libraryErrorExplanation.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again. This does not mean the library is empty.'**
  String get libraryErrorExplanation;

  /// No description provided for @libraryRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh catalogue'**
  String get libraryRefresh;

  /// No description provided for @libraryRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get libraryRetry;

  /// No description provided for @authRequiredTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to view your garden'**
  String get authRequiredTitle;

  /// No description provided for @authLoadingTitle.
  ///
  /// In en, this message translates to:
  /// **'Verifying your identity'**
  String get authLoadingTitle;

  /// No description provided for @authRequiredSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your garden is private'**
  String get authRequiredSubtitle;

  /// No description provided for @authLoadingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Connecting securely'**
  String get authLoadingSubtitle;

  /// No description provided for @authRequiredExplanation.
  ///
  /// In en, this message translates to:
  /// **'Open DamPka from Telegram to verify your identity. Your garden, care history and private photos are available only after sign-in.'**
  String get authRequiredExplanation;

  /// No description provided for @authLoadingExplanation.
  ///
  /// In en, this message translates to:
  /// **'We are checking this Telegram launch and your session. Your private garden stays hidden until verification finishes.'**
  String get authLoadingExplanation;

  /// No description provided for @openTelegram.
  ///
  /// In en, this message translates to:
  /// **'Open in Telegram'**
  String get openTelegram;

  /// No description provided for @browseLibrary.
  ///
  /// In en, this message translates to:
  /// **'Browse Plant Library'**
  String get browseLibrary;

  /// No description provided for @privacyNote.
  ///
  /// In en, this message translates to:
  /// **'Your garden stays private.'**
  String get privacyNote;

  /// No description provided for @authOutsideTitle.
  ///
  /// In en, this message translates to:
  /// **'Please open through Telegram'**
  String get authOutsideTitle;

  /// No description provided for @authOutsideSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Open DamPka in Telegram'**
  String get authOutsideSubtitle;

  /// No description provided for @authOutsideExplanation.
  ///
  /// In en, this message translates to:
  /// **'Telegram sign-in is unavailable in this window. Reopen the Mini App from @dampka_bot. The public plant library does not require a garden session.'**
  String get authOutsideExplanation;

  /// No description provided for @authInvalidTitle.
  ///
  /// In en, this message translates to:
  /// **'Unable to verify sign-in'**
  String get authInvalidTitle;

  /// No description provided for @authInvalidSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Please reopen the Mini App'**
  String get authInvalidSubtitle;

  /// No description provided for @authInvalidExplanation.
  ///
  /// In en, this message translates to:
  /// **'This Telegram launch could not be verified, has expired, or has already been used. Close DamPka and reopen it from the bot for a fresh sign-in.'**
  String get authInvalidExplanation;

  /// No description provided for @authExpiredTitle.
  ///
  /// In en, this message translates to:
  /// **'Please sign in again'**
  String get authExpiredTitle;

  /// No description provided for @authExpiredSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your session has ended'**
  String get authExpiredSubtitle;

  /// No description provided for @authExpiredExplanation.
  ///
  /// In en, this message translates to:
  /// **'Your session expired or was revoked. Private garden information is locked. Reopen DamPka from Telegram to sign in again.'**
  String get authExpiredExplanation;

  /// No description provided for @authNetworkTitle.
  ///
  /// In en, this message translates to:
  /// **'Unable to connect'**
  String get authNetworkTitle;

  /// No description provided for @authNetworkSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Connection interrupted'**
  String get authNetworkSubtitle;

  /// No description provided for @authNetworkExplanation.
  ///
  /// In en, this message translates to:
  /// **'We could not confirm sign-in. Check your connection, then reopen DamPka from Telegram. We will not automatically repeat a possibly completed sign-in.'**
  String get authNetworkExplanation;

  /// No description provided for @authLimitedTitle.
  ///
  /// In en, this message translates to:
  /// **'Please wait a moment'**
  String get authLimitedTitle;

  /// No description provided for @authLimitedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Too many sign-in attempts'**
  String get authLimitedSubtitle;

  /// No description provided for @authLimitedExplanation.
  ///
  /// In en, this message translates to:
  /// **'Please wait before trying again, then reopen DamPka from Telegram. No private garden data is available in this state.'**
  String get authLimitedExplanation;

  /// No description provided for @authServerTitle.
  ///
  /// In en, this message translates to:
  /// **'Please try again later'**
  String get authServerTitle;

  /// No description provided for @authServerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign-in is temporarily unavailable'**
  String get authServerSubtitle;

  /// No description provided for @authServerExplanation.
  ///
  /// In en, this message translates to:
  /// **'DamPka could not complete verification. Please try again later by reopening the Mini App. Your private records remain protected.'**
  String get authServerExplanation;

  /// No description provided for @authStagingTesterRequired.
  ///
  /// In en, this message translates to:
  /// **'This Telegram account is not on the staging tester list.'**
  String get authStagingTesterRequired;

  /// No description provided for @telegramLinkFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open Telegram. Please open @dampka_bot and launch DamPka.'**
  String get telegramLinkFailed;

  /// No description provided for @accountPrivacyTitle.
  ///
  /// In en, this message translates to:
  /// **'Account and privacy'**
  String get accountPrivacyTitle;

  /// No description provided for @sessionActiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Telegram session active'**
  String get sessionActiveTitle;

  /// No description provided for @sessionActiveExplanation.
  ///
  /// In en, this message translates to:
  /// **'Your identity has been verified for this session. Your garden is private.'**
  String get sessionActiveExplanation;

  /// No description provided for @libraryUnavailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Plant Library unavailable'**
  String get libraryUnavailableTitle;

  /// No description provided for @libraryUnavailableStatus.
  ///
  /// In en, this message translates to:
  /// **'Plants are not available right now'**
  String get libraryUnavailableStatus;

  /// No description provided for @libraryUnavailableExplanation.
  ///
  /// In en, this message translates to:
  /// **'The plant library is currently unavailable. This does not mean the catalogue is empty.'**
  String get libraryUnavailableExplanation;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @signOutAll.
  ///
  /// In en, this message translates to:
  /// **'Sign out everywhere'**
  String get signOutAll;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @confirmSignOut.
  ///
  /// In en, this message translates to:
  /// **'Confirm sign out'**
  String get confirmSignOut;

  /// No description provided for @confirmSignOutAll.
  ///
  /// In en, this message translates to:
  /// **'Confirm sign out everywhere'**
  String get confirmSignOutAll;

  /// No description provided for @logoutConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out of this session?'**
  String get logoutConfirmTitle;

  /// No description provided for @logoutConfirmExplanation.
  ///
  /// In en, this message translates to:
  /// **'Your saved garden remains in the cloud. This device will stop showing private records.'**
  String get logoutConfirmExplanation;

  /// No description provided for @logoutAllConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out everywhere?'**
  String get logoutAllConfirmTitle;

  /// No description provided for @logoutAllConfirmExplanation.
  ///
  /// In en, this message translates to:
  /// **'This revokes all your DamPka sessions. Each device will need a fresh Telegram sign-in. Your cloud garden is preserved.'**
  String get logoutAllConfirmExplanation;

  /// No description provided for @signingOut.
  ///
  /// In en, this message translates to:
  /// **'Signing out'**
  String get signingOut;

  /// No description provided for @signingOutExplanation.
  ///
  /// In en, this message translates to:
  /// **'Private access on this device has been cleared. We are asking the server to revoke the selected sessions.'**
  String get signingOutExplanation;

  /// No description provided for @signedOutTitle.
  ///
  /// In en, this message translates to:
  /// **'You have signed out'**
  String get signedOutTitle;

  /// No description provided for @signedOutExplanation.
  ///
  /// In en, this message translates to:
  /// **'Private garden information is no longer shown. Reopen DamPka from Telegram when you want to sign in again.'**
  String get signedOutExplanation;

  /// No description provided for @logoutLocalTitle.
  ///
  /// In en, this message translates to:
  /// **'Signed out on this device'**
  String get logoutLocalTitle;

  /// No description provided for @logoutUnconfirmedTitle.
  ///
  /// In en, this message translates to:
  /// **'Server sign-out not confirmed'**
  String get logoutUnconfirmedTitle;

  /// No description provided for @logoutUnconfirmedExplanation.
  ///
  /// In en, this message translates to:
  /// **'This device has cleared its session, but the server could not confirm revocation. Other devices may still be signed in. Reconnect and sign in to manage your sessions.'**
  String get logoutUnconfirmedExplanation;

  /// No description provided for @sessionLogoutExplanation.
  ///
  /// In en, this message translates to:
  /// **'Your identity has been verified for this session. Your garden is private. Signing out ends this session; signing out everywhere revokes all your DamPka sessions.'**
  String get sessionLogoutExplanation;

  /// No description provided for @detailsReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Plant information under review'**
  String get detailsReviewTitle;

  /// No description provided for @detailsReviewBody.
  ///
  /// In en, this message translates to:
  /// **'Design preview. Production shows only published plants. Reviewed Khmer content falls back to English when missing.'**
  String get detailsReviewBody;

  /// No description provided for @detailsPhotoMissing.
  ///
  /// In en, this message translates to:
  /// **'Reference photo unavailable\nNo approved photo yet'**
  String get detailsPhotoMissing;

  /// No description provided for @detailsNameFallback.
  ///
  /// In en, this message translates to:
  /// **'Reviewed Khmer name when available · otherwise English source'**
  String get detailsNameFallback;

  /// No description provided for @detailsCatalogue.
  ///
  /// In en, this message translates to:
  /// **'From catalogue'**
  String get detailsCatalogue;

  /// No description provided for @detailsGlance.
  ///
  /// In en, this message translates to:
  /// **'At a glance'**
  String get detailsGlance;

  /// No description provided for @detailsEssentials.
  ///
  /// In en, this message translates to:
  /// **'The essentials for beginners'**
  String get detailsEssentials;

  /// No description provided for @detailsSunlight.
  ///
  /// In en, this message translates to:
  /// **'Sunlight'**
  String get detailsSunlight;

  /// No description provided for @detailsWater.
  ///
  /// In en, this message translates to:
  /// **'Water'**
  String get detailsWater;

  /// No description provided for @detailsDifficulty.
  ///
  /// In en, this message translates to:
  /// **'Difficulty'**
  String get detailsDifficulty;

  /// No description provided for @detailsEdible.
  ///
  /// In en, this message translates to:
  /// **'Edible part'**
  String get detailsEdible;

  /// No description provided for @detailsUnderReview.
  ///
  /// In en, this message translates to:
  /// **'Under review'**
  String get detailsUnderReview;

  /// No description provided for @detailsObserve.
  ///
  /// In en, this message translates to:
  /// **'Observe soil or roots'**
  String get detailsObserve;

  /// No description provided for @detailsPending.
  ///
  /// In en, this message translates to:
  /// **'Pending review'**
  String get detailsPending;

  /// No description provided for @detailsAbout.
  ///
  /// In en, this message translates to:
  /// **'About this plant'**
  String get detailsAbout;

  /// No description provided for @detailsAboutPending.
  ///
  /// In en, this message translates to:
  /// **'A reviewed description is not available yet.'**
  String get detailsAboutPending;

  /// No description provided for @detailsGallery.
  ///
  /// In en, this message translates to:
  /// **'Growth stage gallery'**
  String get detailsGallery;

  /// No description provided for @detailsGalleryHelp.
  ///
  /// In en, this message translates to:
  /// **'Approved reference photos for applicable stages.'**
  String get detailsGalleryHelp;

  /// No description provided for @detailsYoung.
  ///
  /// In en, this message translates to:
  /// **'Young'**
  String get detailsYoung;

  /// No description provided for @detailsGrowing.
  ///
  /// In en, this message translates to:
  /// **'Growing'**
  String get detailsGrowing;

  /// No description provided for @detailsFlower.
  ///
  /// In en, this message translates to:
  /// **'Flower / fruit'**
  String get detailsFlower;

  /// No description provided for @detailsRest.
  ///
  /// In en, this message translates to:
  /// **'Rest'**
  String get detailsRest;

  /// No description provided for @detailsStagePhotoMissing.
  ///
  /// In en, this message translates to:
  /// **'Stage photo not available yet'**
  String get detailsStagePhotoMissing;

  /// No description provided for @detailsGeneralPhotoTitle.
  ///
  /// In en, this message translates to:
  /// **'General plant photo'**
  String get detailsGeneralPhotoTitle;

  /// No description provided for @detailsGeneralPhotoBody.
  ///
  /// In en, this message translates to:
  /// **'This photo shows the plant. A photo for this growth stage is pending.'**
  String get detailsGeneralPhotoBody;

  /// No description provided for @detailsNoReference.
  ///
  /// In en, this message translates to:
  /// **'No approved reference photograph is available yet.'**
  String get detailsNoReference;

  /// No description provided for @detailsReferenceGallery.
  ///
  /// In en, this message translates to:
  /// **'reference gallery'**
  String get detailsReferenceGallery;

  /// No description provided for @detailsGalleryDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'These are example plants, not a time-lapse or an age prediction. Browsing here does not change your saved garden.'**
  String get detailsGalleryDisclaimer;

  /// No description provided for @detailsPhotoCreditsHelp.
  ///
  /// In en, this message translates to:
  /// **'Photographer and licence details appear with each approved photo.'**
  String get detailsPhotoCreditsHelp;

  /// No description provided for @detailsPhotoResized.
  ///
  /// In en, this message translates to:
  /// **'Photo resized for DamPka.'**
  String get detailsPhotoResized;

  /// No description provided for @detailsPhotoSource.
  ///
  /// In en, this message translates to:
  /// **'Original photo'**
  String get detailsPhotoSource;

  /// No description provided for @detailsCare.
  ///
  /// In en, this message translates to:
  /// **'Care guide'**
  String get detailsCare;

  /// No description provided for @detailsCareStartStep.
  ///
  /// In en, this message translates to:
  /// **'Start step'**
  String get detailsCareStartStep;

  /// No description provided for @detailsCareTask.
  ///
  /// In en, this message translates to:
  /// **'Care task'**
  String get detailsCareTask;

  /// No description provided for @detailsCareWarningSign.
  ///
  /// In en, this message translates to:
  /// **'Warning sign'**
  String get detailsCareWarningSign;

  /// No description provided for @detailsCareUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Approved care guidance is unavailable for this plant.'**
  String get detailsCareUnavailable;

  /// No description provided for @detailsGrowthStages.
  ///
  /// In en, this message translates to:
  /// **'Growth stages'**
  String get detailsGrowthStages;

  /// No description provided for @detailsGrowthStagesUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Growth stages are unavailable for this plant.'**
  String get detailsGrowthStagesUnavailable;

  /// No description provided for @detailsCareHelp.
  ///
  /// In en, this message translates to:
  /// **'Reviewed care details when available'**
  String get detailsCareHelp;

  /// No description provided for @detailsLightPending.
  ///
  /// In en, this message translates to:
  /// **'Light guidance is still being reviewed.'**
  String get detailsLightPending;

  /// No description provided for @detailsWatering.
  ///
  /// In en, this message translates to:
  /// **'Watering'**
  String get detailsWatering;

  /// No description provided for @detailsWaterPending.
  ///
  /// In en, this message translates to:
  /// **'Moisture guidance is still being reviewed. A reminder is a prompt to observe, not an instruction to water.'**
  String get detailsWaterPending;

  /// No description provided for @detailsSoil.
  ///
  /// In en, this message translates to:
  /// **'Soil & pot'**
  String get detailsSoil;

  /// No description provided for @detailsSoilPending.
  ///
  /// In en, this message translates to:
  /// **'Soil and container guidance is still being reviewed.'**
  String get detailsSoilPending;

  /// No description provided for @detailsGrowingHarvest.
  ///
  /// In en, this message translates to:
  /// **'Growing and harvesting'**
  String get detailsGrowingHarvest;

  /// No description provided for @detailsApplicable.
  ///
  /// In en, this message translates to:
  /// **'Show only applicable reviewed information'**
  String get detailsApplicable;

  /// No description provided for @detailsGrowingGuidance.
  ///
  /// In en, this message translates to:
  /// **'Growing guidance'**
  String get detailsGrowingGuidance;

  /// No description provided for @detailsGrowingPending.
  ///
  /// In en, this message translates to:
  /// **'Growing guidance is still being reviewed.'**
  String get detailsGrowingPending;

  /// No description provided for @detailsHarvestGuidance.
  ///
  /// In en, this message translates to:
  /// **'Harvest guidance'**
  String get detailsHarvestGuidance;

  /// No description provided for @detailsHarvestPending.
  ///
  /// In en, this message translates to:
  /// **'Harvest guidance is still being reviewed.'**
  String get detailsHarvestPending;

  /// No description provided for @detailsProblems.
  ///
  /// In en, this message translates to:
  /// **'Plant problems'**
  String get detailsProblems;

  /// No description provided for @detailsProblemsPending.
  ///
  /// In en, this message translates to:
  /// **'Plant problem information is still being reviewed.'**
  String get detailsProblemsPending;

  /// No description provided for @detailsCommonProblems.
  ///
  /// In en, this message translates to:
  /// **'Common problems'**
  String get detailsCommonProblems;

  /// No description provided for @detailsSymptoms.
  ///
  /// In en, this message translates to:
  /// **'Recognize symptoms and find a practical next step'**
  String get detailsSymptoms;

  /// No description provided for @detailsGuidanceReview.
  ///
  /// In en, this message translates to:
  /// **'Guidance under review'**
  String get detailsGuidanceReview;

  /// No description provided for @detailsProblemsReview.
  ///
  /// In en, this message translates to:
  /// **'We are still checking plant-problem information and sources for this plant.'**
  String get detailsProblemsReview;

  /// No description provided for @detailsPropagation.
  ///
  /// In en, this message translates to:
  /// **'Propagation guidance'**
  String get detailsPropagation;

  /// No description provided for @detailsPropagationReview.
  ///
  /// In en, this message translates to:
  /// **'Propagation guidance under review'**
  String get detailsPropagationReview;

  /// No description provided for @detailsPropagationPending.
  ///
  /// In en, this message translates to:
  /// **'Reviewed propagation instructions are not available yet.'**
  String get detailsPropagationPending;

  /// No description provided for @detailsSafety.
  ///
  /// In en, this message translates to:
  /// **'Safety & handling'**
  String get detailsSafety;

  /// No description provided for @detailsHumanSafety.
  ///
  /// In en, this message translates to:
  /// **'Human safety information pending review.'**
  String get detailsHumanSafety;

  /// No description provided for @detailsPetSafety.
  ///
  /// In en, this message translates to:
  /// **'Pet safety information pending review. Missing evidence does not mean safe.'**
  String get detailsPetSafety;

  /// No description provided for @detailsSources.
  ///
  /// In en, this message translates to:
  /// **'Sources & credits'**
  String get detailsSources;

  /// No description provided for @detailsSourcesHelp.
  ///
  /// In en, this message translates to:
  /// **'Research and image credits for this plant'**
  String get detailsSourcesHelp;

  /// No description provided for @detailsViewSources.
  ///
  /// In en, this message translates to:
  /// **'View plant sources and photo credits'**
  String get detailsViewSources;

  /// No description provided for @detailsEvidence.
  ///
  /// In en, this message translates to:
  /// **'Plant-specific evidence and scope'**
  String get detailsEvidence;

  /// No description provided for @detailsCreator.
  ///
  /// In en, this message translates to:
  /// **'Photo creator and licence'**
  String get detailsCreator;

  /// No description provided for @detailsApprovedPhotos.
  ///
  /// In en, this message translates to:
  /// **'Only approved reference photos are published'**
  String get detailsApprovedPhotos;

  /// No description provided for @detailsIllustrations.
  ///
  /// In en, this message translates to:
  /// **'No approved photo is available. Existing vectors are design illustrations.'**
  String get detailsIllustrations;

  /// No description provided for @detailsCreditsTitle.
  ///
  /// In en, this message translates to:
  /// **'Sources & photo credits'**
  String get detailsCreditsTitle;

  /// No description provided for @detailsPublicationNote.
  ///
  /// In en, this message translates to:
  /// **'Design preview · catalogue publication and research review are separate approvals.'**
  String get detailsPublicationNote;

  /// No description provided for @detailsAdd.
  ///
  /// In en, this message translates to:
  /// **'Add to My Garden'**
  String get detailsAdd;

  /// No description provided for @detailsAddUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Unavailable in this mock preview. Garden creation and publication checks are not connected.'**
  String get detailsAddUnavailable;

  /// No description provided for @detailsResearchSources.
  ///
  /// In en, this message translates to:
  /// **'Research sources'**
  String get detailsResearchSources;

  /// No description provided for @detailsResearchPending.
  ///
  /// In en, this message translates to:
  /// **'Reviewed research links for this plant will appear here.'**
  String get detailsResearchPending;

  /// No description provided for @detailsNoPhotoTitle.
  ///
  /// In en, this message translates to:
  /// **'No approved reference photo'**
  String get detailsNoPhotoTitle;

  /// No description provided for @detailsCreditsPending.
  ///
  /// In en, this message translates to:
  /// **'No approved reference photo is available yet. Photo creator, licence and source details will be shown with approved photos.'**
  String get detailsCreditsPending;

  /// No description provided for @gardenStageYoung.
  ///
  /// In en, this message translates to:
  /// **'Young / newly planted'**
  String get gardenStageYoung;

  /// No description provided for @gardenStageActive.
  ///
  /// In en, this message translates to:
  /// **'Active growth'**
  String get gardenStageActive;

  /// No description provided for @gardenStageFlower.
  ///
  /// In en, this message translates to:
  /// **'Flowering / fruiting / harvest'**
  String get gardenStageFlower;

  /// No description provided for @gardenStageRest.
  ///
  /// In en, this message translates to:
  /// **'Slow growth / rest'**
  String get gardenStageRest;

  /// No description provided for @gardenClimate.
  ///
  /// In en, this message translates to:
  /// **'Local climate'**
  String get gardenClimate;

  /// No description provided for @gardenPlace.
  ///
  /// In en, this message translates to:
  /// **'Growing place'**
  String get gardenPlace;

  /// No description provided for @gardenPot.
  ///
  /// In en, this message translates to:
  /// **'Pot size'**
  String get gardenPot;

  /// No description provided for @gardenMedium.
  ///
  /// In en, this message translates to:
  /// **'Growing medium'**
  String get gardenMedium;

  /// No description provided for @gardenRain.
  ///
  /// In en, this message translates to:
  /// **'Rain exposure'**
  String get gardenRain;

  /// No description provided for @gardenReminderOff.
  ///
  /// In en, this message translates to:
  /// **'Off · no repeating reminder'**
  String get gardenReminderOff;

  /// No description provided for @gardenDays.
  ///
  /// In en, this message translates to:
  /// **'Days'**
  String get gardenDays;

  /// No description provided for @gardenPersonalChoice.
  ///
  /// In en, this message translates to:
  /// **'personal choice'**
  String get gardenPersonalChoice;

  /// No description provided for @gardenMockNotice.
  ///
  /// In en, this message translates to:
  /// **'MOCK GARDEN · temporary in-memory data only. No real account or cloud save.'**
  String get gardenMockNotice;

  /// No description provided for @gardenPlanHelp.
  ///
  /// In en, this message translates to:
  /// **'Choose a personal care plan for this plant.'**
  String get gardenPlanHelp;

  /// No description provided for @gardenChoosePlan.
  ///
  /// In en, this message translates to:
  /// **'Choose your care plan'**
  String get gardenChoosePlan;

  /// No description provided for @gardenReviewedOnly.
  ///
  /// In en, this message translates to:
  /// **'Only reviewed, active templates can be copied.'**
  String get gardenReviewedOnly;

  /// No description provided for @gardenTemplatePending.
  ///
  /// In en, this message translates to:
  /// **'Care template not ready'**
  String get gardenTemplatePending;

  /// No description provided for @gardenTemplatePendingHelp.
  ///
  /// In en, this message translates to:
  /// **'Care templates are pending review. No inactive or unreviewed tasks are copied.'**
  String get gardenTemplatePendingHelp;

  /// No description provided for @gardenOwnPlan.
  ///
  /// In en, this message translates to:
  /// **'Create My Own Plan'**
  String get gardenOwnPlan;

  /// No description provided for @gardenEmptyPlan.
  ///
  /// In en, this message translates to:
  /// **'Start with an empty plan'**
  String get gardenEmptyPlan;

  /// No description provided for @gardenEmptyPlanHelp.
  ///
  /// In en, this message translates to:
  /// **'Add your own checks, tasks and milestones later. No unreviewed template is activated.'**
  String get gardenEmptyPlanHelp;

  /// No description provided for @gardenNoWaterSchedule.
  ///
  /// In en, this message translates to:
  /// **'No automatic watering schedule.'**
  String get gardenNoWaterSchedule;

  /// No description provided for @gardenNextSetup.
  ///
  /// In en, this message translates to:
  /// **'Next: plant setup and growing conditions.'**
  String get gardenNextSetup;

  /// No description provided for @gardenContinuePlan.
  ///
  /// In en, this message translates to:
  /// **'Continue with My Own Plan'**
  String get gardenContinuePlan;

  /// No description provided for @gardenSetupHelp.
  ///
  /// In en, this message translates to:
  /// **'Save your plant details. You can edit them later.'**
  String get gardenSetupHelp;

  /// No description provided for @gardenStepOne.
  ///
  /// In en, this message translates to:
  /// **'Step 1 of 3 · Tell us about your plant'**
  String get gardenStepOne;

  /// No description provided for @gardenNickname.
  ///
  /// In en, this message translates to:
  /// **'Plant nickname (optional)'**
  String get gardenNickname;

  /// No description provided for @gardenNicknameError.
  ///
  /// In en, this message translates to:
  /// **'Use 100 characters or fewer for this preview.'**
  String get gardenNicknameError;

  /// No description provided for @gardenStartDate.
  ///
  /// In en, this message translates to:
  /// **'Start date'**
  String get gardenStartDate;

  /// No description provided for @gardenStage.
  ///
  /// In en, this message translates to:
  /// **'Growth stage'**
  String get gardenStage;

  /// No description provided for @gardenNoStageAvailable.
  ///
  /// In en, this message translates to:
  /// **'No growth stage is available for this plant. You can continue without one.'**
  String get gardenNoStageAvailable;

  /// No description provided for @gardenStagingPlan.
  ///
  /// In en, this message translates to:
  /// **'Care items to copy'**
  String get gardenStagingPlan;

  /// No description provided for @gardenStagingSavedHelp.
  ///
  /// In en, this message translates to:
  /// **'The plant was saved to your private garden.'**
  String get gardenStagingSavedHelp;

  /// No description provided for @gardenPlaceIndoor.
  ///
  /// In en, this message translates to:
  /// **'Indoor'**
  String get gardenPlaceIndoor;

  /// No description provided for @gardenPlaceBalcony.
  ///
  /// In en, this message translates to:
  /// **'Balcony'**
  String get gardenPlaceBalcony;

  /// No description provided for @gardenPlaceOutdoor.
  ///
  /// In en, this message translates to:
  /// **'Outdoor'**
  String get gardenPlaceOutdoor;

  /// No description provided for @gardenChooseStage.
  ///
  /// In en, this message translates to:
  /// **'Choose the observed stage'**
  String get gardenChooseStage;

  /// No description provided for @gardenStageHelp.
  ///
  /// In en, this message translates to:
  /// **'Only applicable stages are shown. Gallery browsing does not change this choice.'**
  String get gardenStageHelp;

  /// No description provided for @gardenStageGuidance.
  ///
  /// In en, this message translates to:
  /// **'Stage guidance'**
  String get gardenStageGuidance;

  /// No description provided for @gardenBeginnerTip.
  ///
  /// In en, this message translates to:
  /// **'Beginner tip'**
  String get gardenBeginnerTip;

  /// No description provided for @gardenObserveStage.
  ///
  /// In en, this message translates to:
  /// **'Choose the stage that matches what you observe. Some stages do not apply to every plant.'**
  String get gardenObserveStage;

  /// No description provided for @gardenContinueConditions.
  ///
  /// In en, this message translates to:
  /// **'Continue to growing conditions'**
  String get gardenContinueConditions;

  /// No description provided for @gardenConditions.
  ///
  /// In en, this message translates to:
  /// **'Growing conditions'**
  String get gardenConditions;

  /// No description provided for @gardenConditionsHelp.
  ///
  /// In en, this message translates to:
  /// **'Save conditions; choose your own reminder interval.'**
  String get gardenConditionsHelp;

  /// No description provided for @gardenYourConditions.
  ///
  /// In en, this message translates to:
  /// **'Your growing conditions'**
  String get gardenYourConditions;

  /// No description provided for @gardenStepTwo.
  ///
  /// In en, this message translates to:
  /// **'Step 2 of 3 · Choose what matches your plant.'**
  String get gardenStepTwo;

  /// No description provided for @gardenNotSelected.
  ///
  /// In en, this message translates to:
  /// **'Not selected'**
  String get gardenNotSelected;

  /// No description provided for @gardenNotSure.
  ///
  /// In en, this message translates to:
  /// **'Not sure?'**
  String get gardenNotSure;

  /// No description provided for @gardenConditionsTip.
  ///
  /// In en, this message translates to:
  /// **'Describe the closest match, or leave it blank. These settings do not calculate care advice.'**
  String get gardenConditionsTip;

  /// No description provided for @gardenEditConditions.
  ///
  /// In en, this message translates to:
  /// **'Edit growing conditions'**
  String get gardenEditConditions;

  /// No description provided for @gardenSaveConditions.
  ///
  /// In en, this message translates to:
  /// **'Save conditions'**
  String get gardenSaveConditions;

  /// No description provided for @gardenConditionError.
  ///
  /// In en, this message translates to:
  /// **'Use 200 characters or fewer for this preview.'**
  String get gardenConditionError;

  /// No description provided for @gardenIntervalUnchanged.
  ///
  /// In en, this message translates to:
  /// **'Your interval is unchanged'**
  String get gardenIntervalUnchanged;

  /// No description provided for @gardenIntervalUnchangedHelp.
  ///
  /// In en, this message translates to:
  /// **'Changing conditions will not change the reminder interval you chose.'**
  String get gardenIntervalUnchangedHelp;

  /// No description provided for @gardenReviewReminders.
  ///
  /// In en, this message translates to:
  /// **'Review personal reminders'**
  String get gardenReviewReminders;

  /// No description provided for @gardenReminders.
  ///
  /// In en, this message translates to:
  /// **'Personal reminders'**
  String get gardenReminders;

  /// No description provided for @gardenStepThree.
  ///
  /// In en, this message translates to:
  /// **'Step 3 of 3 · Review your personal plan.'**
  String get gardenStepThree;

  /// No description provided for @gardenCheckReminder.
  ///
  /// In en, this message translates to:
  /// **'Your check reminder'**
  String get gardenCheckReminder;

  /// No description provided for @gardenChooseInterval.
  ///
  /// In en, this message translates to:
  /// **'Choose your own interval'**
  String get gardenChooseInterval;

  /// No description provided for @gardenReminderHelp.
  ///
  /// In en, this message translates to:
  /// **'Your conditions are recorded with your plant. Choose an interval that works for you. Check your plant before watering.'**
  String get gardenReminderHelp;

  /// No description provided for @gardenHowCheck.
  ///
  /// In en, this message translates to:
  /// **'How to check'**
  String get gardenHowCheck;

  /// No description provided for @gardenCheckPending.
  ///
  /// In en, this message translates to:
  /// **'Check instructions for this plant are still being reviewed. No watering recommendation is activated.'**
  String get gardenCheckPending;

  /// No description provided for @gardenMakeWork.
  ///
  /// In en, this message translates to:
  /// **'Make this work for you'**
  String get gardenMakeWork;

  /// No description provided for @gardenEditable.
  ///
  /// In en, this message translates to:
  /// **'Your schedule is always editable.'**
  String get gardenEditable;

  /// No description provided for @gardenFrequency.
  ///
  /// In en, this message translates to:
  /// **'Reminder frequency'**
  String get gardenFrequency;

  /// No description provided for @gardenCustomPrompt.
  ///
  /// In en, this message translates to:
  /// **'Or set your own interval'**
  String get gardenCustomPrompt;

  /// No description provided for @gardenCustomInterval.
  ///
  /// In en, this message translates to:
  /// **'Choose a custom interval'**
  String get gardenCustomInterval;

  /// No description provided for @gardenReminderStatus.
  ///
  /// In en, this message translates to:
  /// **'Reminder status'**
  String get gardenReminderStatus;

  /// No description provided for @gardenFertilizerOff.
  ///
  /// In en, this message translates to:
  /// **'Fertilizer reminders stay OFF. No unreviewed fertilizer advice is activated.'**
  String get gardenFertilizerOff;

  /// No description provided for @gardenIntervalTitle.
  ///
  /// In en, this message translates to:
  /// **'Reminder interval'**
  String get gardenIntervalTitle;

  /// No description provided for @gardenSelectedInterval.
  ///
  /// In en, this message translates to:
  /// **'Selected interval'**
  String get gardenSelectedInterval;

  /// No description provided for @gardenPersonalSchedule.
  ///
  /// In en, this message translates to:
  /// **'Your personal schedule'**
  String get gardenPersonalSchedule;

  /// No description provided for @gardenScheduleDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'This schedules a check or task. It is not a verified watering recommendation.'**
  String get gardenScheduleDisclaimer;

  /// No description provided for @gardenCustomDays.
  ///
  /// In en, this message translates to:
  /// **'Custom whole number of days'**
  String get gardenCustomDays;

  /// No description provided for @gardenPositiveDays.
  ///
  /// In en, this message translates to:
  /// **'Choose 1–3,650 days, or leave reminders off.'**
  String get gardenPositiveDays;

  /// No description provided for @gardenIntervalError.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number from 1 to 3,650 days.'**
  String get gardenIntervalError;

  /// No description provided for @gardenUseInterval.
  ///
  /// In en, this message translates to:
  /// **'Use this interval'**
  String get gardenUseInterval;

  /// No description provided for @gardenSavePlant.
  ///
  /// In en, this message translates to:
  /// **'Save plant'**
  String get gardenSavePlant;

  /// No description provided for @gardenSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving'**
  String get gardenSaving;

  /// No description provided for @gardenSavingTitle.
  ///
  /// In en, this message translates to:
  /// **'Saving your change'**
  String get gardenSavingTitle;

  /// No description provided for @gardenSavingHelp.
  ///
  /// In en, this message translates to:
  /// **'Your change is being saved. Please wait for confirmation.'**
  String get gardenSavingHelp;

  /// No description provided for @gardenSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get gardenSaved;

  /// No description provided for @gardenSavedTitle.
  ///
  /// In en, this message translates to:
  /// **'Change saved'**
  String get gardenSavedTitle;

  /// No description provided for @gardenMockSavedHelp.
  ///
  /// In en, this message translates to:
  /// **'Saved to this mock garden only. Nothing was saved to Supabase. Restarting the preview clears it.'**
  String get gardenMockSavedHelp;

  /// No description provided for @gardenSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Unable to save'**
  String get gardenSaveFailed;

  /// No description provided for @gardenFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Change was not confirmed saved'**
  String get gardenFailedTitle;

  /// No description provided for @gardenFailedHelp.
  ///
  /// In en, this message translates to:
  /// **'Keep your input. Retry reconciles the same operation before creating anything, so a lost response does not duplicate the plant.'**
  String get gardenFailedHelp;

  /// No description provided for @gardenReviewChange.
  ///
  /// In en, this message translates to:
  /// **'Review pending change'**
  String get gardenReviewChange;

  /// No description provided for @gardenPendingTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirmation still required'**
  String get gardenPendingTitle;

  /// No description provided for @gardenPendingHelp.
  ///
  /// In en, this message translates to:
  /// **'This is a read-only snapshot. Return and retry the same save to confirm its outcome before editing or submitting another change.'**
  String get gardenPendingHelp;

  /// No description provided for @gardenContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get gardenContinue;

  /// No description provided for @gardenHomeHelp.
  ///
  /// In en, this message translates to:
  /// **'A little home for the plants you grow.'**
  String get gardenHomeHelp;

  /// No description provided for @gardenYourPlants.
  ///
  /// In en, this message translates to:
  /// **'Your plants'**
  String get gardenYourPlants;

  /// No description provided for @gardenNoPlants.
  ///
  /// In en, this message translates to:
  /// **'No plants added yet'**
  String get gardenNoPlants;

  /// No description provided for @gardenStartLibrary.
  ///
  /// In en, this message translates to:
  /// **'Choose a plant from the Library to try this mock flow.'**
  String get gardenStartLibrary;

  /// No description provided for @gardenNoCopiedTasks.
  ///
  /// In en, this message translates to:
  /// **'Empty personal plan · no template tasks copied. Check interval is a personal preference; the task tracker comes later.'**
  String get gardenNoCopiedTasks;

  /// No description provided for @gardenSectionPending.
  ///
  /// In en, this message translates to:
  /// **'This section is not connected in the mock preview.'**
  String get gardenSectionPending;

  /// No description provided for @myGardenJourney.
  ///
  /// In en, this message translates to:
  /// **'Your growing journey starts here.'**
  String get myGardenJourney;

  /// No description provided for @myGardenEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Your garden is empty'**
  String get myGardenEmptyTitle;

  /// No description provided for @myGardenEmptyHelp.
  ///
  /// In en, this message translates to:
  /// **'Explore the Plant Library and add your first plant to start tracking its care and progress.'**
  String get myGardenEmptyHelp;

  /// No description provided for @myGardenMadeForYou.
  ///
  /// In en, this message translates to:
  /// **'Made for your little garden'**
  String get myGardenMadeForYou;

  /// No description provided for @myGardenPlantsAppear.
  ///
  /// In en, this message translates to:
  /// **'Plants you add will appear here.'**
  String get myGardenPlantsAppear;

  /// No description provided for @myGardenPreviewBadge.
  ///
  /// In en, this message translates to:
  /// **'PRIVATE GARDEN · DESIGN PREVIEW'**
  String get myGardenPreviewBadge;

  /// No description provided for @myGardenYourGardenPlants.
  ///
  /// In en, this message translates to:
  /// **'Your garden plants'**
  String get myGardenYourGardenPlants;

  /// No description provided for @myGardenAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get myGardenAdd;

  /// No description provided for @myGardenTodayCare.
  ///
  /// In en, this message translates to:
  /// **'Today\'s care'**
  String get myGardenTodayCare;

  /// No description provided for @myGardenNothingDue.
  ///
  /// In en, this message translates to:
  /// **'No personal tasks need attention today.'**
  String get myGardenNothingDue;

  /// No description provided for @myGardenDueHelp.
  ///
  /// In en, this message translates to:
  /// **'Due tasks from your saved personal plan'**
  String get myGardenDueHelp;

  /// No description provided for @myGardenOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get myGardenOverdue;

  /// No description provided for @myGardenDueToday.
  ///
  /// In en, this message translates to:
  /// **'Due today'**
  String get myGardenDueToday;

  /// No description provided for @myGardenUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get myGardenUpcoming;

  /// No description provided for @myGardenSeeReminders.
  ///
  /// In en, this message translates to:
  /// **'See reminders'**
  String get myGardenSeeReminders;

  /// No description provided for @myGardenCount.
  ///
  /// In en, this message translates to:
  /// **'Plant count'**
  String get myGardenCount;

  /// No description provided for @myGardenNoTask.
  ///
  /// In en, this message translates to:
  /// **'No task scheduled yet'**
  String get myGardenNoTask;

  /// No description provided for @myGardenStopped.
  ///
  /// In en, this message translates to:
  /// **'Stopped'**
  String get myGardenStopped;

  /// No description provided for @myGardenStoppedHelp.
  ///
  /// In en, this message translates to:
  /// **'History is kept; check reminders are stopped.'**
  String get myGardenStoppedHelp;

  /// No description provided for @myGardenNextCheck.
  ///
  /// In en, this message translates to:
  /// **'Next check'**
  String get myGardenNextCheck;

  /// No description provided for @myGardenCheckTask.
  ///
  /// In en, this message translates to:
  /// **'Check soil or roots'**
  String get myGardenCheckTask;

  /// No description provided for @myGardenSetIntervalLater.
  ///
  /// In en, this message translates to:
  /// **'No repeating check reminder. You can set an interval when the care tracker is available.'**
  String get myGardenSetIntervalLater;

  /// No description provided for @myGardenLoadingHeading.
  ///
  /// In en, this message translates to:
  /// **'Loading your garden'**
  String get myGardenLoadingHeading;

  /// No description provided for @myGardenLoadingTitle.
  ///
  /// In en, this message translates to:
  /// **'Loading your garden'**
  String get myGardenLoadingTitle;

  /// No description provided for @myGardenLoadingHelp.
  ///
  /// In en, this message translates to:
  /// **'Loading your saved plants.'**
  String get myGardenLoadingHelp;

  /// No description provided for @myGardenStagingSessionHelp.
  ///
  /// In en, this message translates to:
  /// **'Sign in through Telegram to view your garden.'**
  String get myGardenStagingSessionHelp;

  /// No description provided for @myGardenErrorHeading.
  ///
  /// In en, this message translates to:
  /// **'Unable to load your garden'**
  String get myGardenErrorHeading;

  /// No description provided for @myGardenErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Your garden could not be loaded'**
  String get myGardenErrorTitle;

  /// No description provided for @myGardenErrorHelp.
  ///
  /// In en, this message translates to:
  /// **'We could not fetch your garden. This does not mean your garden is empty. Check your connection and try again. If your session has ended, sign in again.'**
  String get myGardenErrorHelp;

  /// No description provided for @myGardenForbiddenHeading.
  ///
  /// In en, this message translates to:
  /// **'Garden access unavailable'**
  String get myGardenForbiddenHeading;

  /// No description provided for @myGardenForbiddenTitle.
  ///
  /// In en, this message translates to:
  /// **'Unable to access this garden'**
  String get myGardenForbiddenTitle;

  /// No description provided for @myGardenForbiddenHelp.
  ///
  /// In en, this message translates to:
  /// **'This session does not have permission to view this garden. No private entries are shown. Sign in with the correct account before trying again.'**
  String get myGardenForbiddenHelp;

  /// No description provided for @myGardenTrackerPending.
  ///
  /// In en, this message translates to:
  /// **'Care tracker is the next milestone. This preview keeps your selected garden entry; no care action was recorded.'**
  String get myGardenTrackerPending;

  /// No description provided for @myGardenRemindersPending.
  ///
  /// In en, this message translates to:
  /// **'The Reminders screen is not connected yet. My Garden counts come from your saved personal task intervals.'**
  String get myGardenRemindersPending;

  /// No description provided for @myGardenMockSignInHelp.
  ///
  /// In en, this message translates to:
  /// **'Preview only: choose Garden view: saved to simulate a valid mock session. No real Telegram sign-in is performed.'**
  String get myGardenMockSignInHelp;

  /// No description provided for @trackerFullPlan.
  ///
  /// In en, this message translates to:
  /// **'Your full care plan'**
  String get trackerFullPlan;

  /// No description provided for @trackerPlanHelp.
  ///
  /// In en, this message translates to:
  /// **'View every task here. Tap Edit plan to change your personal copy.'**
  String get trackerPlanHelp;

  /// No description provided for @trackerPreview.
  ///
  /// In en, this message translates to:
  /// **'MOCK GARDEN ENTRY'**
  String get trackerPreview;

  /// No description provided for @trackerGettingStarted.
  ///
  /// In en, this message translates to:
  /// **'Getting started'**
  String get trackerGettingStarted;

  /// No description provided for @trackerProgress.
  ///
  /// In en, this message translates to:
  /// **'Checklist progress'**
  String get trackerProgress;

  /// No description provided for @trackerOneTime.
  ///
  /// In en, this message translates to:
  /// **'One-time checklist'**
  String get trackerOneTime;

  /// No description provided for @trackerViewSteps.
  ///
  /// In en, this message translates to:
  /// **'View all steps'**
  String get trackerViewSteps;

  /// No description provided for @trackerCareTasks.
  ///
  /// In en, this message translates to:
  /// **'Care tasks'**
  String get trackerCareTasks;

  /// No description provided for @trackerRecordActualCare.
  ///
  /// In en, this message translates to:
  /// **'Record observations and care when you perform them.'**
  String get trackerRecordActualCare;

  /// No description provided for @trackerEditPlan.
  ///
  /// In en, this message translates to:
  /// **'Edit care plan'**
  String get trackerEditPlan;

  /// No description provided for @trackerPersonalPlan.
  ///
  /// In en, this message translates to:
  /// **'PERSONAL PLAN'**
  String get trackerPersonalPlan;

  /// No description provided for @trackerOnlyThisEntry.
  ///
  /// In en, this message translates to:
  /// **'Changes affect only this garden entry. Back cancels unsaved plan changes.'**
  String get trackerOnlyThisEntry;

  /// No description provided for @trackerSavePlan.
  ///
  /// In en, this message translates to:
  /// **'Save care plan'**
  String get trackerSavePlan;

  /// No description provided for @trackerFertilize.
  ///
  /// In en, this message translates to:
  /// **'Fertilize'**
  String get trackerFertilize;

  /// No description provided for @trackerFertilized.
  ///
  /// In en, this message translates to:
  /// **'Fertilizer applied'**
  String get trackerFertilized;

  /// No description provided for @trackerFertilizerGuide.
  ///
  /// In en, this message translates to:
  /// **'Fertilizer guidance'**
  String get trackerFertilizerGuide;

  /// No description provided for @trackerFertilizerPending.
  ///
  /// In en, this message translates to:
  /// **'Pending review. No verified interval or fertilizer recommendation is activated.'**
  String get trackerFertilizerPending;

  /// No description provided for @trackerFertilizerSafety.
  ///
  /// In en, this message translates to:
  /// **'Follow reviewed guidance and the product label. A personal reminder is not a researched recommendation.'**
  String get trackerFertilizerSafety;

  /// No description provided for @trackerFertilizerReminder.
  ///
  /// In en, this message translates to:
  /// **'Fertilizer reminder'**
  String get trackerFertilizerReminder;

  /// No description provided for @trackerKeepOff.
  ///
  /// In en, this message translates to:
  /// **'Keep reminders off'**
  String get trackerKeepOff;

  /// No description provided for @trackerUsePersonalReminder.
  ///
  /// In en, this message translates to:
  /// **'Save personal reminder choice'**
  String get trackerUsePersonalReminder;

  /// No description provided for @trackerSetInterval.
  ///
  /// In en, this message translates to:
  /// **'Set interval'**
  String get trackerSetInterval;

  /// No description provided for @trackerNotSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get trackerNotSet;

  /// No description provided for @trackerRecordCheck.
  ///
  /// In en, this message translates to:
  /// **'Record check'**
  String get trackerRecordCheck;

  /// No description provided for @trackerLastObservation.
  ///
  /// In en, this message translates to:
  /// **'Last observation'**
  String get trackerLastObservation;

  /// No description provided for @trackerWaterSeparate.
  ///
  /// In en, this message translates to:
  /// **'Watering is a separate record'**
  String get trackerWaterSeparate;

  /// No description provided for @trackerWaterSeparateHelp.
  ///
  /// In en, this message translates to:
  /// **'Observe moisture. Record actual watering separately.'**
  String get trackerWaterSeparateHelp;

  /// No description provided for @trackerRecordCare.
  ///
  /// In en, this message translates to:
  /// **'Record care'**
  String get trackerRecordCare;

  /// No description provided for @trackerRecordWater.
  ///
  /// In en, this message translates to:
  /// **'Record watering'**
  String get trackerRecordWater;

  /// No description provided for @trackerWatered.
  ///
  /// In en, this message translates to:
  /// **'Watered'**
  String get trackerWatered;

  /// No description provided for @trackerObserved.
  ///
  /// In en, this message translates to:
  /// **'Moisture observed'**
  String get trackerObserved;

  /// No description provided for @trackerTaskDone.
  ///
  /// In en, this message translates to:
  /// **'Personal task completed'**
  String get trackerTaskDone;

  /// No description provided for @trackerRecordTask.
  ///
  /// In en, this message translates to:
  /// **'Record task completed'**
  String get trackerRecordTask;

  /// No description provided for @trackerRecordFertilizer.
  ///
  /// In en, this message translates to:
  /// **'Record fertilizer applied'**
  String get trackerRecordFertilizer;

  /// No description provided for @trackerSaveRecord.
  ///
  /// In en, this message translates to:
  /// **'Save record'**
  String get trackerSaveRecord;

  /// No description provided for @trackerConfirmWater.
  ///
  /// In en, this message translates to:
  /// **'Confirm watered'**
  String get trackerConfirmWater;

  /// No description provided for @trackerDidWater.
  ///
  /// In en, this message translates to:
  /// **'Did you actually water?'**
  String get trackerDidWater;

  /// No description provided for @trackerWaterConfirmHelp.
  ///
  /// In en, this message translates to:
  /// **'Only confirm after watering. A due task or dry observation is not a watering record.'**
  String get trackerWaterConfirmHelp;

  /// No description provided for @trackerDidFertilize.
  ///
  /// In en, this message translates to:
  /// **'Did you actually apply fertilizer?'**
  String get trackerDidFertilize;

  /// No description provided for @trackerFertilizerRecordHelp.
  ///
  /// In en, this message translates to:
  /// **'This records an action you performed. It does not enable a schedule or turn pending advice into a recommendation.'**
  String get trackerFertilizerRecordHelp;

  /// No description provided for @trackerDidTask.
  ///
  /// In en, this message translates to:
  /// **'Did you perform this task?'**
  String get trackerDidTask;

  /// No description provided for @trackerTaskRecordHelp.
  ///
  /// In en, this message translates to:
  /// **'Confirm only the selected task. Other tasks remain unchanged.'**
  String get trackerTaskRecordHelp;

  /// No description provided for @trackerDateTime.
  ///
  /// In en, this message translates to:
  /// **'Date and time'**
  String get trackerDateTime;

  /// No description provided for @trackerOptionalNote.
  ///
  /// In en, this message translates to:
  /// **'Optional note'**
  String get trackerOptionalNote;

  /// No description provided for @trackerRecordError.
  ///
  /// In en, this message translates to:
  /// **'Check the input. Text must fit the preview limits; dates must be between the start date and now, and intervals must fit the supported calendar range.'**
  String get trackerRecordError;

  /// No description provided for @trackerReviewObservation.
  ///
  /// In en, this message translates to:
  /// **'Review observation'**
  String get trackerReviewObservation;

  /// No description provided for @trackerWhatObserved.
  ///
  /// In en, this message translates to:
  /// **'What did you observe?'**
  String get trackerWhatObserved;

  /// No description provided for @trackerNotSaved.
  ///
  /// In en, this message translates to:
  /// **'Observation selected · not saved yet'**
  String get trackerNotSaved;

  /// No description provided for @trackerObservationHelp.
  ///
  /// In en, this message translates to:
  /// **'Choose an observation, then save. A check does not record watering or activate advice.'**
  String get trackerObservationHelp;

  /// No description provided for @trackerDry.
  ///
  /// In en, this message translates to:
  /// **'Dry'**
  String get trackerDry;

  /// No description provided for @trackerMoist.
  ///
  /// In en, this message translates to:
  /// **'Moist'**
  String get trackerMoist;

  /// No description provided for @trackerWet.
  ///
  /// In en, this message translates to:
  /// **'Wet'**
  String get trackerWet;

  /// No description provided for @trackerSelectObservation.
  ///
  /// In en, this message translates to:
  /// **'Select an observation first'**
  String get trackerSelectObservation;

  /// No description provided for @trackerSaveObservation.
  ///
  /// In en, this message translates to:
  /// **'Save observation'**
  String get trackerSaveObservation;

  /// No description provided for @trackerNeverByDate.
  ///
  /// In en, this message translates to:
  /// **'Never water by date alone'**
  String get trackerNeverByDate;

  /// No description provided for @trackerCheckSafety.
  ///
  /// In en, this message translates to:
  /// **'A reminder is a prompt to observe soil or roots. Use plant-specific reviewed guidance before deciding to water.'**
  String get trackerCheckSafety;

  /// No description provided for @trackerPersonalNote.
  ///
  /// In en, this message translates to:
  /// **'Personal note'**
  String get trackerPersonalNote;

  /// No description provided for @trackerGardenNote.
  ///
  /// In en, this message translates to:
  /// **'Garden note'**
  String get trackerGardenNote;

  /// No description provided for @trackerSaveNote.
  ///
  /// In en, this message translates to:
  /// **'Save note'**
  String get trackerSaveNote;

  /// No description provided for @trackerNoteLimit.
  ///
  /// In en, this message translates to:
  /// **'Use 4,000 characters or fewer in this preview.'**
  String get trackerNoteLimit;

  /// No description provided for @trackerMyNotes.
  ///
  /// In en, this message translates to:
  /// **'My notes'**
  String get trackerMyNotes;

  /// No description provided for @trackerEditNote.
  ///
  /// In en, this message translates to:
  /// **'Edit note'**
  String get trackerEditNote;

  /// No description provided for @trackerNoNote.
  ///
  /// In en, this message translates to:
  /// **'No personal note yet.'**
  String get trackerNoNote;

  /// No description provided for @trackerChecklistMilestone.
  ///
  /// In en, this message translates to:
  /// **'Checklist and milestones'**
  String get trackerChecklistMilestone;

  /// No description provided for @trackerChecklist.
  ///
  /// In en, this message translates to:
  /// **'Checklist step'**
  String get trackerChecklist;

  /// No description provided for @trackerMilestone.
  ///
  /// In en, this message translates to:
  /// **'Milestone'**
  String get trackerMilestone;

  /// No description provided for @trackerPersonalItem.
  ///
  /// In en, this message translates to:
  /// **'Personal checklist or milestone'**
  String get trackerPersonalItem;

  /// No description provided for @trackerItemHelp.
  ///
  /// In en, this message translates to:
  /// **'Record observations you choose. No automatic growth prediction is made.'**
  String get trackerItemHelp;

  /// No description provided for @trackerItem.
  ///
  /// In en, this message translates to:
  /// **'Item'**
  String get trackerItem;

  /// No description provided for @trackerItemError.
  ///
  /// In en, this message translates to:
  /// **'Enter a personal item using 300 characters or fewer.'**
  String get trackerItemError;

  /// No description provided for @trackerCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get trackerCompleted;

  /// No description provided for @trackerReached.
  ///
  /// In en, this message translates to:
  /// **'Reached'**
  String get trackerReached;

  /// No description provided for @trackerDateObserved.
  ///
  /// In en, this message translates to:
  /// **'Date observed'**
  String get trackerDateObserved;

  /// No description provided for @trackerNotRecorded.
  ///
  /// In en, this message translates to:
  /// **'Not recorded yet'**
  String get trackerNotRecorded;

  /// No description provided for @trackerSaveItem.
  ///
  /// In en, this message translates to:
  /// **'Save item'**
  String get trackerSaveItem;

  /// No description provided for @trackerChecklistHelp.
  ///
  /// In en, this message translates to:
  /// **'Personal checklist · completion from your records'**
  String get trackerChecklistHelp;

  /// No description provided for @trackerNoSteps.
  ///
  /// In en, this message translates to:
  /// **'No personal checklist steps yet.'**
  String get trackerNoSteps;

  /// No description provided for @trackerAddStep.
  ///
  /// In en, this message translates to:
  /// **'Add step'**
  String get trackerAddStep;

  /// No description provided for @trackerEditSteps.
  ///
  /// In en, this message translates to:
  /// **'Edit steps'**
  String get trackerEditSteps;

  /// No description provided for @trackerMilestones.
  ///
  /// In en, this message translates to:
  /// **'Milestones'**
  String get trackerMilestones;

  /// No description provided for @trackerMilestonesHelp.
  ///
  /// In en, this message translates to:
  /// **'Celebrate progress as your plant grows.'**
  String get trackerMilestonesHelp;

  /// No description provided for @trackerNoMilestones.
  ///
  /// In en, this message translates to:
  /// **'No personal milestones yet.'**
  String get trackerNoMilestones;

  /// No description provided for @trackerAddMilestone.
  ///
  /// In en, this message translates to:
  /// **'Add milestone'**
  String get trackerAddMilestone;

  /// No description provided for @trackerTaskName.
  ///
  /// In en, this message translates to:
  /// **'Task name'**
  String get trackerTaskName;

  /// No description provided for @trackerTaskNameError.
  ///
  /// In en, this message translates to:
  /// **'Enter a task name using 100 characters or fewer.'**
  String get trackerTaskNameError;

  /// No description provided for @trackerInstructions.
  ///
  /// In en, this message translates to:
  /// **'Your own instructions (optional)'**
  String get trackerInstructions;

  /// No description provided for @trackerAddTask.
  ///
  /// In en, this message translates to:
  /// **'Add custom task'**
  String get trackerAddTask;

  /// No description provided for @trackerEditTask.
  ///
  /// In en, this message translates to:
  /// **'Edit task'**
  String get trackerEditTask;

  /// No description provided for @trackerSaveTask.
  ///
  /// In en, this message translates to:
  /// **'Save task'**
  String get trackerSaveTask;

  /// No description provided for @trackerNoReminder.
  ///
  /// In en, this message translates to:
  /// **'No reminder'**
  String get trackerNoReminder;

  /// No description provided for @trackerGuideIntervalUnavailable.
  ///
  /// In en, this message translates to:
  /// **'No reviewed guide interval is available'**
  String get trackerGuideIntervalUnavailable;

  /// No description provided for @trackerPersonalIntervalHelp.
  ///
  /// In en, this message translates to:
  /// **'Choose a personal interval or leave reminders off. A reminder does not mean watering is required.'**
  String get trackerPersonalIntervalHelp;

  /// No description provided for @trackerRemoveTask.
  ///
  /// In en, this message translates to:
  /// **'Remove task'**
  String get trackerRemoveTask;

  /// No description provided for @trackerDeleteTask.
  ///
  /// In en, this message translates to:
  /// **'Delete this personal task?'**
  String get trackerDeleteTask;

  /// No description provided for @trackerDeleteTaskHelp.
  ///
  /// In en, this message translates to:
  /// **'Remove only this garden task. Existing care records remain in history without a task link when the plan is saved.'**
  String get trackerDeleteTaskHelp;

  /// No description provided for @trackerRestoreGuide.
  ///
  /// In en, this message translates to:
  /// **'Restore guide'**
  String get trackerRestoreGuide;

  /// No description provided for @trackerRestorePending.
  ///
  /// In en, this message translates to:
  /// **'Starter guide pending review'**
  String get trackerRestorePending;

  /// No description provided for @trackerRestoreHelp.
  ///
  /// In en, this message translates to:
  /// **'A reviewed starter guide is not available yet. Your existing personal tasks will be kept.'**
  String get trackerRestoreHelp;

  /// No description provided for @trackerNoTasks.
  ///
  /// In en, this message translates to:
  /// **'No personal care tasks'**
  String get trackerNoTasks;

  /// No description provided for @trackerEmptyPlanHelp.
  ///
  /// In en, this message translates to:
  /// **'Add only tasks you choose. No unreviewed template is activated.'**
  String get trackerEmptyPlanHelp;

  /// No description provided for @trackerSettings.
  ///
  /// In en, this message translates to:
  /// **'Plant settings'**
  String get trackerSettings;

  /// No description provided for @trackerSaveSettings.
  ///
  /// In en, this message translates to:
  /// **'Save plant settings'**
  String get trackerSaveSettings;

  /// No description provided for @trackerReminderPreferences.
  ///
  /// In en, this message translates to:
  /// **'Reminder preferences'**
  String get trackerReminderPreferences;

  /// No description provided for @trackerNoRecalculate.
  ///
  /// In en, this message translates to:
  /// **'Your chosen intervals stay unchanged when conditions or growth stage change.'**
  String get trackerNoRecalculate;

  /// No description provided for @trackerManage.
  ///
  /// In en, this message translates to:
  /// **'Manage entry'**
  String get trackerManage;

  /// No description provided for @trackerManagePlant.
  ///
  /// In en, this message translates to:
  /// **'Manage plant'**
  String get trackerManagePlant;

  /// No description provided for @trackerStopEntry.
  ///
  /// In en, this message translates to:
  /// **'Stop growing this plant?'**
  String get trackerStopEntry;

  /// No description provided for @trackerConfirmStop.
  ///
  /// In en, this message translates to:
  /// **'Confirm stop'**
  String get trackerConfirmStop;

  /// No description provided for @trackerStopHelp.
  ///
  /// In en, this message translates to:
  /// **'Stop reminders and keep this entry, its personal plan, notes and care history.'**
  String get trackerStopHelp;

  /// No description provided for @trackerDeleteEntry.
  ///
  /// In en, this message translates to:
  /// **'Delete this garden entry?'**
  String get trackerDeleteEntry;

  /// No description provided for @trackerDeleteEntryHelp.
  ///
  /// In en, this message translates to:
  /// **'This removes only this mock entry, its tasks, notes and history. Other garden entries and catalogue plants are preserved.'**
  String get trackerDeleteEntryHelp;

  /// No description provided for @trackerConfirmDelete.
  ///
  /// In en, this message translates to:
  /// **'Confirm delete'**
  String get trackerConfirmDelete;

  /// No description provided for @trackerHistory.
  ///
  /// In en, this message translates to:
  /// **'Care history'**
  String get trackerHistory;

  /// No description provided for @trackerCareLog.
  ///
  /// In en, this message translates to:
  /// **'Care log'**
  String get trackerCareLog;

  /// No description provided for @trackerHistoryHelp.
  ///
  /// In en, this message translates to:
  /// **'Only care you explicitly record appears here. Watering and checks stay separate.'**
  String get trackerHistoryHelp;

  /// No description provided for @trackerNoRecords.
  ///
  /// In en, this message translates to:
  /// **'No care records yet.'**
  String get trackerNoRecords;

  /// No description provided for @trackerAddRecord.
  ///
  /// In en, this message translates to:
  /// **'Add care record'**
  String get trackerAddRecord;

  /// No description provided for @trackerViewAll.
  ///
  /// In en, this message translates to:
  /// **'View all'**
  String get trackerViewAll;

  /// No description provided for @trackerWarnings.
  ///
  /// In en, this message translates to:
  /// **'Warning signs'**
  String get trackerWarnings;

  /// No description provided for @trackerWarningsPending.
  ///
  /// In en, this message translates to:
  /// **'Plant warning information pending review'**
  String get trackerWarningsPending;

  /// No description provided for @trackerNoDiagnosis.
  ///
  /// In en, this message translates to:
  /// **'No diagnosis is inferred from a reminder or photo.'**
  String get trackerNoDiagnosis;

  /// No description provided for @trackerResearchPending.
  ///
  /// In en, this message translates to:
  /// **'Missing research remains pending. Inspect the plant profile for available sources.'**
  String get trackerResearchPending;

  /// No description provided for @trackerProblems.
  ///
  /// In en, this message translates to:
  /// **'See problems and sources'**
  String get trackerProblems;

  /// No description provided for @trackerPlantInfo.
  ///
  /// In en, this message translates to:
  /// **'View plant info'**
  String get trackerPlantInfo;

  /// No description provided for @trackerPhotos.
  ///
  /// In en, this message translates to:
  /// **'Private photos'**
  String get trackerPhotos;

  /// No description provided for @trackerJournalPending.
  ///
  /// In en, this message translates to:
  /// **'The private photo journal is a separate milestone. No photo was uploaded or changed.'**
  String get trackerJournalPending;

  /// No description provided for @trackerLocalOnly.
  ///
  /// In en, this message translates to:
  /// **'Local mock only · no cloud synchronization or real account changes.'**
  String get trackerLocalOnly;

  /// No description provided for @trackerUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Garden entry unavailable'**
  String get trackerUnavailable;

  /// No description provided for @trackerConflict.
  ///
  /// In en, this message translates to:
  /// **'This entry changed'**
  String get trackerConflict;

  /// No description provided for @trackerConflictHelp.
  ///
  /// In en, this message translates to:
  /// **'Review the current entry before saving again. Your draft has not overwritten a newer change.'**
  String get trackerConflictHelp;

  /// No description provided for @trackerNextDue.
  ///
  /// In en, this message translates to:
  /// **'Next due'**
  String get trackerNextDue;

  /// No description provided for @trackerStagingReadOnly.
  ///
  /// In en, this message translates to:
  /// **'Saved care plan · read only'**
  String get trackerStagingReadOnly;

  /// No description provided for @trackerEmptySavedPlan.
  ///
  /// In en, this message translates to:
  /// **'No saved care tasks'**
  String get trackerEmptySavedPlan;

  /// No description provided for @trackerStagingSavedPlan.
  ///
  /// In en, this message translates to:
  /// **'Saved personal care plan'**
  String get trackerStagingSavedPlan;

  /// No description provided for @trackerPrivateEditHelp.
  ///
  /// In en, this message translates to:
  /// **'Edit, add or remove items in this entry’s personal plan. Changes stay unsaved until Save care plan. New tasks have reminders off. Back cancels unsaved changes.'**
  String get trackerPrivateEditHelp;

  /// No description provided for @trackerPrivateTextError.
  ///
  /// In en, this message translates to:
  /// **'Enter text using 2,000 characters or fewer.'**
  String get trackerPrivateTextError;

  /// No description provided for @trackerPrivateSaveUnconfirmed.
  ///
  /// In en, this message translates to:
  /// **'Save not confirmed. Retry sends the same change safely. Reopen the plan to check its saved state.'**
  String get trackerPrivateSaveUnconfirmed;

  /// No description provided for @trackerReloadPlan.
  ///
  /// In en, this message translates to:
  /// **'Reload saved plan'**
  String get trackerReloadPlan;

  /// No description provided for @trackerPrivateRemoveHelp.
  ///
  /// In en, this message translates to:
  /// **'Remove this item from this entry’s plan when you save. Other garden entries and the catalogue stay unchanged.'**
  String get trackerPrivateRemoveHelp;

  /// No description provided for @trackerResumeHelp.
  ///
  /// In en, this message translates to:
  /// **'Resume in-app reminders using your saved personal intervals. Existing notes, tasks and history are kept.'**
  String get trackerResumeHelp;

  /// No description provided for @trackerRecentHistory.
  ///
  /// In en, this message translates to:
  /// **'Latest 5 saved records. Open all history for older records.'**
  String get trackerRecentHistory;

  /// No description provided for @trackerRecordNow.
  ///
  /// In en, this message translates to:
  /// **'This records care at the time you press Save.'**
  String get trackerRecordNow;

  /// No description provided for @trackerIntervalLimit.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number from 1 to 3,650 days, or leave reminders off.'**
  String get trackerIntervalLimit;

  /// No description provided for @trackerResumeEntry.
  ///
  /// In en, this message translates to:
  /// **'Resume growing'**
  String get trackerResumeEntry;

  /// No description provided for @trackerCareRecordType.
  ///
  /// In en, this message translates to:
  /// **'What does this task record?'**
  String get trackerCareRecordType;

  /// No description provided for @trackerRemindersUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Reminders unavailable. Refresh to check saved schedules.'**
  String get trackerRemindersUnavailable;

  /// No description provided for @trackerPersonalReminderLabel.
  ///
  /// In en, this message translates to:
  /// **'Your chosen personal interval'**
  String get trackerPersonalReminderLabel;

  /// No description provided for @trackerRemindersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your plant care, all in one place.'**
  String get trackerRemindersSubtitle;

  /// No description provided for @trackerNoneDue.
  ///
  /// In en, this message translates to:
  /// **'No tasks due now'**
  String get trackerNoneDue;

  /// No description provided for @trackerTasksAttention.
  ///
  /// In en, this message translates to:
  /// **'task(s) need attention'**
  String get trackerTasksAttention;

  /// No description provided for @trackerRemindersHelp.
  ///
  /// In en, this message translates to:
  /// **'Check your care tasks when you open the app.'**
  String get trackerRemindersHelp;

  /// No description provided for @trackerNoOverdue.
  ///
  /// In en, this message translates to:
  /// **'No overdue tasks — nice work!'**
  String get trackerNoOverdue;

  /// No description provided for @trackerNoUpcoming.
  ///
  /// In en, this message translates to:
  /// **'No upcoming tasks with an enabled reminder.'**
  String get trackerNoUpcoming;

  /// No description provided for @trackerRemindersFromPlan.
  ///
  /// In en, this message translates to:
  /// **'Reminders use your care plan'**
  String get trackerRemindersFromPlan;

  /// No description provided for @infoSubtitle.
  ///
  /// In en, this message translates to:
  /// **'A little more about your plant companion.'**
  String get infoSubtitle;

  /// No description provided for @infoLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language preferences'**
  String get infoLanguage;

  /// No description provided for @infoSync.
  ///
  /// In en, this message translates to:
  /// **'Sync status'**
  String get infoSync;

  /// No description provided for @infoAbout.
  ///
  /// In en, this message translates to:
  /// **'Made to help beginners explore and care for plants, with a focus on Cambodia.'**
  String get infoAbout;

  /// No description provided for @infoTabs.
  ///
  /// In en, this message translates to:
  /// **'Plant Library · My Garden · Reminders'**
  String get infoTabs;

  /// No description provided for @infoCommunity.
  ///
  /// In en, this message translates to:
  /// **'App tutorials'**
  String get infoCommunity;

  /// No description provided for @infoTelegram.
  ///
  /// In en, this message translates to:
  /// **'Learn to use DamPka on Telegram'**
  String get infoTelegram;

  /// No description provided for @infoCommunityHelp.
  ///
  /// In en, this message translates to:
  /// **'Find tutorials and instructions for using the app.'**
  String get infoCommunityHelp;

  /// No description provided for @infoCommunityPending.
  ///
  /// In en, this message translates to:
  /// **'Community link pending'**
  String get infoCommunityPending;

  /// No description provided for @infoCredits.
  ///
  /// In en, this message translates to:
  /// **'Sources and photo credits'**
  String get infoCredits;

  /// No description provided for @infoCreditsHelp.
  ///
  /// In en, this message translates to:
  /// **'Open a plant profile in the Library for its available sources and approved photo credits.'**
  String get infoCreditsHelp;

  /// No description provided for @infoDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'Care tips are guidance'**
  String get infoDisclaimer;

  /// No description provided for @infoDisclaimerHelp.
  ///
  /// In en, this message translates to:
  /// **'Conditions vary. Observe your plant—care suggestions are not guarantees.'**
  String get infoDisclaimerHelp;

  /// No description provided for @infoConfirmedCloud.
  ///
  /// In en, this message translates to:
  /// **'Confirmed cloud saves'**
  String get infoConfirmedCloud;

  /// No description provided for @infoCloudHelp.
  ///
  /// In en, this message translates to:
  /// **'Only confirmed cloud changes can be recovered. A failed or unconfirmed save needs checking before you leave the editor.'**
  String get infoCloudHelp;

  /// No description provided for @libraryCached.
  ///
  /// In en, this message translates to:
  /// **'Connection lost. Showing previously loaded Library data. Photos may be unavailable. Reconnect to refresh or save.'**
  String get libraryCached;

  /// No description provided for @infoSyncHelp.
  ///
  /// In en, this message translates to:
  /// **'The server confirms saved changes. Retry unconfirmed changes safely. During a connection loss, this session can show previously loaded Library information. Private features require a connection. There is no background sync.'**
  String get infoSyncHelp;

  /// No description provided for @infoLogoutUnconfirmed.
  ///
  /// In en, this message translates to:
  /// **'Sign-out was not confirmed. Retry, or close the app. Private requests still require a valid session.'**
  String get infoLogoutUnconfirmed;

  /// No description provided for @gardenEntryName.
  ///
  /// In en, this message translates to:
  /// **'Garden entry name (optional)'**
  String get gardenEntryName;

  /// No description provided for @trackerPrivateDeleteHelp.
  ///
  /// In en, this message translates to:
  /// **'Permanently remove only this garden entry, its personal tasks, notes and care history. The catalogue and other entries are kept. Back cancels.'**
  String get trackerPrivateDeleteHelp;

  /// No description provided for @trackerSettingsDateHelp.
  ///
  /// In en, this message translates to:
  /// **'Use YYYY-MM-DD for the start date. It cannot move past a saved care record. Changes to conditions never choose new reminder intervals for you.'**
  String get trackerSettingsDateHelp;

  /// No description provided for @photoSaveUnconfirmed.
  ///
  /// In en, this message translates to:
  /// **'Photo change not confirmed. Retry sends the same request safely. Reopen the journal to check saved photos.'**
  String get photoSaveUnconfirmed;

  /// No description provided for @photoUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Photo unavailable'**
  String get photoUnavailable;

  /// No description provided for @photoPrivateEntry.
  ///
  /// In en, this message translates to:
  /// **'Private · current garden entry'**
  String get photoPrivateEntry;

  /// No description provided for @photoDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete photo?'**
  String get photoDelete;

  /// No description provided for @photoDeleteHelp.
  ///
  /// In en, this message translates to:
  /// **'Remove this photo from your private journal. It becomes inaccessible immediately and the file is queued for cleanup.'**
  String get photoDeleteHelp;

  /// No description provided for @photoNoPhotos.
  ///
  /// In en, this message translates to:
  /// **'No photos yet'**
  String get photoNoPhotos;

  /// No description provided for @photoNoPhotosHelp.
  ///
  /// In en, this message translates to:
  /// **'Add your first photo to follow this plant\'s progress. Your garden photos are private.'**
  String get photoNoPhotosHelp;

  /// No description provided for @photoAdd.
  ///
  /// In en, this message translates to:
  /// **'Add photo'**
  String get photoAdd;

  /// No description provided for @photoOpen.
  ///
  /// In en, this message translates to:
  /// **'Open photo'**
  String get photoOpen;

  /// No description provided for @photoChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose a garden photo'**
  String get photoChoose;

  /// No description provided for @photoPickError.
  ///
  /// In en, this message translates to:
  /// **'The photo could not be opened. Try a smaller JPEG or PNG, or a screenshot.'**
  String get photoPickError;

  /// No description provided for @photoChooseHelp.
  ///
  /// In en, this message translates to:
  /// **'Your device will open its photo picker. Choose a JPEG or PNG up to 5 MB and 16 megapixels. When you return, check the preview and tap Upload photo.'**
  String get photoChooseHelp;

  /// No description provided for @photoInputError.
  ///
  /// In en, this message translates to:
  /// **'Check the image, caption and date. Use a JPEG or PNG within the limits, a caption up to 2,000 characters, and a valid date no later than today.'**
  String get photoInputError;

  /// No description provided for @photoUpload.
  ///
  /// In en, this message translates to:
  /// **'Upload photo'**
  String get photoUpload;

  /// No description provided for @photoUsage.
  ///
  /// In en, this message translates to:
  /// **'This plant: {entry}/10 photos · Account: {total}/50\nStorage: {used} of 25 MiB, including pending uploads'**
  String photoUsage(int entry, int total, String used);

  /// No description provided for @photoUploadPolicy.
  ///
  /// In en, this message translates to:
  /// **'Private journal. Upload only images you have permission to use. Larger images are compressed to about 500 KB or less.'**
  String get photoUploadPolicy;

  /// No description provided for @photoEntryFull.
  ///
  /// In en, this message translates to:
  /// **'This plant has reached 10 photos. Remove a photo from this plant or wait for pending uploads to clear.'**
  String get photoEntryFull;

  /// No description provided for @photoAccountFull.
  ///
  /// In en, this message translates to:
  /// **'Your account has reached 50 photos. Remove a photo or wait for pending uploads to clear.'**
  String get photoAccountFull;

  /// No description provided for @photoStorageFull.
  ///
  /// In en, this message translates to:
  /// **'Not enough space in your 25 MiB allowance. Try a smaller photo or free up space.'**
  String get photoStorageFull;

  /// No description provided for @photoDayLimit.
  ///
  /// In en, this message translates to:
  /// **'You can start 20 uploads in 24 hours. Try again later.'**
  String get photoDayLimit;

  /// No description provided for @photoMinuteLimit.
  ///
  /// In en, this message translates to:
  /// **'You can start 5 uploads per minute. Wait a minute and try again.'**
  String get photoMinuteLimit;

  /// No description provided for @photoCaption.
  ///
  /// In en, this message translates to:
  /// **'Caption (optional)'**
  String get photoCaption;

  /// No description provided for @photoTakenDate.
  ///
  /// In en, this message translates to:
  /// **'Taken date (optional, YYYY-MM-DD)'**
  String get photoTakenDate;

  /// No description provided for @infoOpenTutorials.
  ///
  /// In en, this message translates to:
  /// **'Open app tutorials'**
  String get infoOpenTutorials;

  /// No description provided for @infoTutorialOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open the tutorials. Please try again.'**
  String get infoTutorialOpenFailed;

  /// No description provided for @trackerRecordDateHelp.
  ///
  /// In en, this message translates to:
  /// **'Choose when you performed the care. Dates must be between this entry\'s start date and now.'**
  String get trackerRecordDateHelp;

  /// No description provided for @trackerRecordDate.
  ///
  /// In en, this message translates to:
  /// **'Care date (YYYY-MM-DD)'**
  String get trackerRecordDate;

  /// No description provided for @trackerRecordTime.
  ///
  /// In en, this message translates to:
  /// **'Care time (HH:mm)'**
  String get trackerRecordTime;

  /// No description provided for @previousPage.
  ///
  /// In en, this message translates to:
  /// **'Previous page'**
  String get previousPage;

  /// No description provided for @nextPage.
  ///
  /// In en, this message translates to:
  /// **'Next page'**
  String get nextPage;

  /// No description provided for @detailsPrototypeTitle.
  ///
  /// In en, this message translates to:
  /// **'Reviewed care guidance'**
  String get detailsPrototypeTitle;

  /// No description provided for @detailsPrototypeHelp.
  ///
  /// In en, this message translates to:
  /// **'Review the source limitations below. Reminder dates prompt you to check the plant’s condition. Record watering separately.'**
  String get detailsPrototypeHelp;

  /// No description provided for @detailsLikelyCause.
  ///
  /// In en, this message translates to:
  /// **'Possible cause'**
  String get detailsLikelyCause;

  /// No description provided for @detailsSuggestedAction.
  ///
  /// In en, this message translates to:
  /// **'Suggested action'**
  String get detailsSuggestedAction;

  /// No description provided for @detailsHumanSafetyTitle.
  ///
  /// In en, this message translates to:
  /// **'Human safety'**
  String get detailsHumanSafetyTitle;

  /// No description provided for @detailsPetSafetyTitle.
  ///
  /// In en, this message translates to:
  /// **'Pet safety'**
  String get detailsPetSafetyTitle;

  /// No description provided for @detailsStarterPlan.
  ///
  /// In en, this message translates to:
  /// **'Starter care plan'**
  String get detailsStarterPlan;

  /// No description provided for @detailsReviewedStageHelp.
  ///
  /// In en, this message translates to:
  /// **'Stage guidance is reference information. It does not predict this plant\'s age, progress or health. Your saved stage changes only when you edit it.'**
  String get detailsReviewedStageHelp;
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
      <String>['en', 'km'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'km':
      return AppLocalizationsKm();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
