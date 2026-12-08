// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get authRequiredTitle => 'Sign in to view your garden';

  @override
  String get authLoadingTitle => 'Verifying your identity';

  @override
  String get authRequiredSubtitle => 'Your garden is private';

  @override
  String get authLoadingSubtitle => 'Connecting securely';

  @override
  String get authRequiredExplanation =>
      'Open DamPka from Telegram to verify your identity. Your garden, care history and private photos are available only after sign-in.';

  @override
  String get authLoadingExplanation =>
      'We are checking this Telegram launch and your session. Your private garden stays hidden until verification finishes.';

  @override
  String get openTelegram => 'Open in Telegram';

  @override
  String get browseLibrary => 'Browse Plant Library';

  @override
  String get privacyNote => 'Your garden stays private.';

  @override
  String get authOutsideTitle => 'Please open through Telegram';

  @override
  String get authOutsideSubtitle => 'Open DamPka in Telegram';

  @override
  String get authOutsideExplanation =>
      'Telegram sign-in is unavailable in this window. Reopen the Mini App from @dampka_bot. The public plant library does not require a garden session.';

  @override
  String get authInvalidTitle => 'Unable to verify sign-in';

  @override
  String get authInvalidSubtitle => 'Please reopen the Mini App';

  @override
  String get authInvalidExplanation =>
      'This Telegram launch could not be verified, has expired, or has already been used. Close DamPka and reopen it from the bot for a fresh sign-in.';

  @override
  String get authExpiredTitle => 'Please sign in again';

  @override
  String get authExpiredSubtitle => 'Your session has ended';

  @override
  String get authExpiredExplanation =>
      'Your session expired or was revoked. Private garden information is locked. Reopen DamPka from Telegram to sign in again.';

  @override
  String get authNetworkTitle => 'Unable to connect';

  @override
  String get authNetworkSubtitle => 'Connection interrupted';

  @override
  String get authNetworkExplanation =>
      'We could not confirm sign-in. Check your connection, then reopen DamPka from Telegram. We will not automatically repeat a possibly completed sign-in.';

  @override
  String get authLimitedTitle => 'Please wait a moment';

  @override
  String get authLimitedSubtitle => 'Too many sign-in attempts';

  @override
  String get authLimitedExplanation =>
      'Please wait before trying again, then reopen DamPka from Telegram. No private garden data is available in this state.';

  @override
  String get authServerTitle => 'Please try again later';

  @override
  String get authServerSubtitle => 'Sign-in is temporarily unavailable';

  @override
  String get authServerExplanation =>
      'DamPka could not complete verification. Please try again later by reopening the Mini App. Your private records remain protected.';

  @override
  String get telegramLinkFailed =>
      'Could not open Telegram. Please open @dampka_bot and launch DamPka.';

  @override
  String get accountPrivacyTitle => 'Account and privacy';

  @override
  String get sessionActiveTitle => 'Telegram session active';

  @override
  String get sessionActiveExplanation =>
      'Your identity has been verified for this session. Your garden is private.';

  @override
  String get libraryUnavailableTitle => 'Plant Library unavailable';

  @override
  String get libraryUnavailableStatus => 'Plants are not available right now';

  @override
  String get libraryUnavailableExplanation =>
      'The plant library is currently unavailable. This does not mean the catalogue is empty.';

  @override
  String get back => 'Back';
}
