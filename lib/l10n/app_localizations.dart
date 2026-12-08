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
