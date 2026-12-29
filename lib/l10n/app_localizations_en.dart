// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get stagingBanner => 'DamPkaStaging · Test environment';

  @override
  String get libraryCurrentSelection => 'Current selection';

  @override
  String get libraryTagline => 'Your little green corner';

  @override
  String get libraryDiscover => 'Discover plants';

  @override
  String get libraryPreviewIntro =>
      'Preview catalogue · published plants only in the app.';

  @override
  String get libraryIntro => 'Find a plant that fits your space.';

  @override
  String get librarySearchTitle => 'Search plants';

  @override
  String get librarySearchSubtitle => 'Find plants by name.';

  @override
  String get libraryPlantName => 'Plant name';

  @override
  String get librarySearchHelp => 'Search by common, Khmer or scientific name';

  @override
  String get librarySearchAction => 'Search';

  @override
  String get librarySearchHint => 'Search by plant name...';

  @override
  String get librarySearchTooLong => 'Use 100 characters or fewer.';

  @override
  String get libraryAllCategories => 'All five plant categories';

  @override
  String get libraryCategory => 'Category';

  @override
  String get libraryDifficulty => 'Difficulty';

  @override
  String get libraryAllPlants => 'All plants';

  @override
  String get libraryAllDifficulties => 'All difficulties';

  @override
  String get libraryCategoryTable => 'Indoor (on table)';

  @override
  String get libraryCategoryFloor => 'Indoor (on floor)';

  @override
  String get libraryCategoryEdible => 'Balcony (edible / herb)';

  @override
  String get libraryCategoryFlowers => 'Balcony (flowers/vines)';

  @override
  String get libraryCategoryOther => 'Other';

  @override
  String get libraryEasy => 'Easy';

  @override
  String get libraryMedium => 'Medium';

  @override
  String get libraryHard => 'Hard';

  @override
  String get libraryFiltersTitle => 'Plant filters';

  @override
  String get libraryApplyFilters => 'Apply filters';

  @override
  String get libraryFilterPlants => 'Filter plants';

  @override
  String get libraryFilterHelp =>
      'Choose a category and difficulty, then apply your filters.';

  @override
  String get librarySearchResults => 'Search results';

  @override
  String get libraryMatchingPlants => 'Matching plants';

  @override
  String get librarySelectedFilters => 'Selected filters';

  @override
  String get libraryPreviewResults =>
      'Design examples only. Real results use published catalogue data.';

  @override
  String get libraryResultsDescription =>
      'Plants matching your search and filters.';

  @override
  String get libraryChangeFilters => 'Change filters';

  @override
  String get libraryClearSearch => 'Clear search';

  @override
  String get libraryClearFilters => 'Clear filters';

  @override
  String get libraryBrowsePlants => 'Browse plants';

  @override
  String get libraryDesignPreview => 'DESIGN PREVIEW';

  @override
  String get libraryNoMatches => 'No plants found';

  @override
  String get libraryNoMatchesHelp =>
      'Try another plant name or adjust your filters to see more plants.';

  @override
  String get libraryPhotoUnavailable => 'Photo unavailable';

  @override
  String get libraryTab => 'Library';

  @override
  String get libraryGardenTab => 'My Garden';

  @override
  String get libraryRemindersTab => 'Reminders';

  @override
  String get libraryInfoTab => 'Info';

  @override
  String get libraryLoadingHeading => 'Loading the Library';

  @override
  String get libraryLoadingTitle => 'Loading plants';

  @override
  String get libraryLoadingExplanation =>
      'The plant library is loading. Your private garden remains protected.';

  @override
  String get libraryEmptyHeading => 'Library in preparation';

  @override
  String get libraryEmptyTitle => 'No published plants yet';

  @override
  String get libraryEmptyExplanation =>
      'The existing records are preserved. Unpublished plants are not released to the public catalogue.';

  @override
  String get libraryErrorHeading => 'Unable to load the Library';

  @override
  String get libraryErrorTitle => 'Plants could not be loaded';

  @override
  String get libraryErrorExplanation =>
      'Check your connection and try again. This does not mean the library is empty.';

  @override
  String get libraryRefresh => 'Refresh catalogue';

  @override
  String get libraryRetry => 'Retry';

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
  String get authStagingTesterRequired =>
      'This Telegram account is not on the staging tester list.';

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

  @override
  String get signOut => 'Sign out';

  @override
  String get signOutAll => 'Sign out everywhere';

  @override
  String get cancel => 'Cancel';

  @override
  String get confirmSignOut => 'Confirm sign out';

  @override
  String get confirmSignOutAll => 'Confirm sign out everywhere';

  @override
  String get logoutConfirmTitle => 'Sign out of this session?';

  @override
  String get logoutConfirmExplanation =>
      'Your saved garden remains in the cloud. This device will stop showing private records.';

  @override
  String get logoutAllConfirmTitle => 'Sign out everywhere?';

  @override
  String get logoutAllConfirmExplanation =>
      'This revokes all your DamPka sessions. Each device will need a fresh Telegram sign-in. Your cloud garden is preserved.';

  @override
  String get signingOut => 'Signing out';

  @override
  String get signingOutExplanation =>
      'Private access on this device has been cleared. We are asking the server to revoke the selected sessions.';

  @override
  String get signedOutTitle => 'You have signed out';

  @override
  String get signedOutExplanation =>
      'Private garden information is no longer shown. Reopen DamPka from Telegram when you want to sign in again.';

  @override
  String get logoutLocalTitle => 'Signed out on this device';

  @override
  String get logoutUnconfirmedTitle => 'Server sign-out not confirmed';

  @override
  String get logoutUnconfirmedExplanation =>
      'This device has cleared its session, but the server could not confirm revocation. Other devices may still be signed in. Reconnect and sign in to manage your sessions.';

  @override
  String get sessionLogoutExplanation =>
      'Your identity has been verified for this session. Your garden is private. Signing out ends this session; signing out everywhere revokes all your DamPka sessions.';

  @override
  String get detailsReviewTitle => 'Plant information under review';

  @override
  String get detailsReviewBody =>
      'Design preview. Production shows only published plants. Reviewed Khmer content falls back to English when missing.';

  @override
  String get detailsPhotoMissing =>
      'Reference photo unavailable\nNo approved photo yet';

  @override
  String get detailsNameFallback =>
      'Reviewed Khmer name when available · otherwise English source';

  @override
  String get detailsCatalogue => 'From catalogue';

  @override
  String get detailsGlance => 'At a glance';

  @override
  String get detailsEssentials => 'The essentials for beginners';

  @override
  String get detailsSunlight => 'Sunlight';

  @override
  String get detailsWater => 'Water';

  @override
  String get detailsDifficulty => 'Difficulty';

  @override
  String get detailsEdible => 'Edible part';

  @override
  String get detailsUnderReview => 'Under review';

  @override
  String get detailsObserve => 'Observe soil or roots';

  @override
  String get detailsPending => 'Pending review';

  @override
  String get detailsAbout => 'About this plant';

  @override
  String get detailsAboutPending =>
      'A reviewed description is not available yet.';

  @override
  String get detailsGallery => 'Growth stage gallery';

  @override
  String get detailsGalleryHelp =>
      'Approved reference photos for applicable stages.';

  @override
  String get detailsYoung => 'Young';

  @override
  String get detailsGrowing => 'Growing';

  @override
  String get detailsFlower => 'Flower / fruit';

  @override
  String get detailsRest => 'Rest';

  @override
  String get detailsStagePhotoMissing => 'Stage photo not available yet';

  @override
  String get detailsGeneralPhotoTitle => 'General plant photo';

  @override
  String get detailsGeneralPhotoBody =>
      'This photo shows the plant. A photo for this growth stage is pending.';

  @override
  String get detailsNoReference =>
      'No approved reference photograph is available yet.';

  @override
  String get detailsReferenceGallery => 'reference gallery';

  @override
  String get detailsGalleryDisclaimer =>
      'These are example plants, not a time-lapse or an age prediction. Browsing here does not change your saved garden.';

  @override
  String get detailsPhotoCreditsHelp =>
      'Photographer and licence details appear with each approved photo.';

  @override
  String get detailsPhotoResized => 'Photo resized for DamPka.';

  @override
  String get detailsPhotoSource => 'Original photo';

  @override
  String get detailsCare => 'Care guide';

  @override
  String get detailsCareStartStep => 'Start step';

  @override
  String get detailsCareTask => 'Care task';

  @override
  String get detailsCareWarningSign => 'Warning sign';

  @override
  String get detailsCareUnavailable =>
      'Approved care guidance is unavailable for this plant.';

  @override
  String get detailsGrowthStages => 'Growth stages';

  @override
  String get detailsGrowthStagesUnavailable =>
      'Growth stages are unavailable for this plant.';

  @override
  String get detailsCareHelp => 'Reviewed care details when available';

  @override
  String get detailsLightPending => 'Light guidance is still being reviewed.';

  @override
  String get detailsWatering => 'Watering';

  @override
  String get detailsWaterPending =>
      'Moisture guidance is still being reviewed. A reminder is a prompt to observe, not an instruction to water.';

  @override
  String get detailsSoil => 'Soil & pot';

  @override
  String get detailsSoilPending =>
      'Soil and container guidance is still being reviewed.';

  @override
  String get detailsGrowingHarvest => 'Growing and harvesting';

  @override
  String get detailsApplicable => 'Show only applicable reviewed information';

  @override
  String get detailsGrowingGuidance => 'Growing guidance';

  @override
  String get detailsGrowingPending =>
      'Growing guidance is still being reviewed.';

  @override
  String get detailsHarvestGuidance => 'Harvest guidance';

  @override
  String get detailsHarvestPending =>
      'Harvest guidance is still being reviewed.';

  @override
  String get detailsProblems => 'Plant problems';

  @override
  String get detailsProblemsPending =>
      'Plant problem information is still being reviewed.';

  @override
  String get detailsCommonProblems => 'Common problems';

  @override
  String get detailsSymptoms =>
      'Recognize symptoms and find a practical next step';

  @override
  String get detailsGuidanceReview => 'Guidance under review';

  @override
  String get detailsProblemsReview =>
      'We are still checking plant-problem information and sources for this plant.';

  @override
  String get detailsPropagation => 'Propagation guidance';

  @override
  String get detailsPropagationReview => 'Propagation guidance under review';

  @override
  String get detailsPropagationPending =>
      'Reviewed propagation instructions are not available yet.';

  @override
  String get detailsSafety => 'Safety & handling';

  @override
  String get detailsHumanSafety => 'Human safety information pending review.';

  @override
  String get detailsPetSafety =>
      'Pet safety information pending review. Missing evidence does not mean safe.';

  @override
  String get detailsSources => 'Sources & credits';

  @override
  String get detailsSourcesHelp => 'Research and image credits for this plant';

  @override
  String get detailsViewSources => 'View plant sources and photo credits';

  @override
  String get detailsEvidence => 'Plant-specific evidence and scope';

  @override
  String get detailsCreator => 'Photo creator and licence';

  @override
  String get detailsApprovedPhotos =>
      'Only approved reference photos are published';

  @override
  String get detailsIllustrations =>
      'No approved photo is available. Existing vectors are design illustrations.';

  @override
  String get detailsCreditsTitle => 'Sources & photo credits';

  @override
  String get detailsPublicationNote =>
      'Design preview · catalogue publication and research review are separate approvals.';

  @override
  String get detailsAdd => 'Add to My Garden';

  @override
  String get detailsAddUnavailable =>
      'Unavailable in this mock preview. Garden creation and publication checks are not connected.';

  @override
  String get detailsResearchSources => 'Research sources';

  @override
  String get detailsResearchPending =>
      'Reviewed research links for this plant will appear here.';

  @override
  String get detailsNoPhotoTitle => 'No approved reference photo';

  @override
  String get detailsCreditsPending =>
      'No approved reference photo is available yet. Photo creator, licence and source details will be shown with approved photos.';

  @override
  String get gardenStageYoung => 'Young / newly planted';

  @override
  String get gardenStageActive => 'Active growth';

  @override
  String get gardenStageFlower => 'Flowering / fruiting / harvest';

  @override
  String get gardenStageRest => 'Slow growth / rest';

  @override
  String get gardenClimate => 'Local climate';

  @override
  String get gardenPlace => 'Growing place';

  @override
  String get gardenPot => 'Pot size';

  @override
  String get gardenMedium => 'Growing medium';

  @override
  String get gardenRain => 'Rain exposure';

  @override
  String get gardenReminderOff => 'Off · no repeating reminder';

  @override
  String get gardenDays => 'Days';

  @override
  String get gardenPersonalChoice => 'personal choice';

  @override
  String get gardenMockNotice =>
      'MOCK GARDEN · temporary in-memory data only. No real account or cloud save.';

  @override
  String get gardenPlanHelp => 'Choose a personal care plan for this plant.';

  @override
  String get gardenChoosePlan => 'Choose your care plan';

  @override
  String get gardenReviewedOnly =>
      'Only reviewed, active templates can be copied.';

  @override
  String get gardenTemplatePending => 'Care template not ready';

  @override
  String get gardenTemplatePendingHelp =>
      'Care templates are pending review. No inactive or unreviewed tasks are copied.';

  @override
  String get gardenOwnPlan => 'Create My Own Plan';

  @override
  String get gardenEmptyPlan => 'Start with an empty plan';

  @override
  String get gardenEmptyPlanHelp =>
      'Add your own checks, tasks and milestones later. No unreviewed template is activated.';

  @override
  String get gardenNoWaterSchedule => 'No automatic watering schedule.';

  @override
  String get gardenNextSetup => 'Next: plant setup and growing conditions.';

  @override
  String get gardenContinuePlan => 'Continue with My Own Plan';

  @override
  String get gardenSetupHelp =>
      'Save your plant details. You can edit them later.';

  @override
  String get gardenStepOne => 'Step 1 of 3 · Tell us about your plant';

  @override
  String get gardenNickname => 'Plant nickname (optional)';

  @override
  String get gardenNicknameError =>
      'Use 100 characters or fewer for this preview.';

  @override
  String get gardenStartDate => 'Start date';

  @override
  String get gardenStage => 'Growth stage';

  @override
  String get gardenNoStageAvailable =>
      'No growth stage is available for this plant. You can continue without one.';

  @override
  String get gardenStagingPlan => 'Care items to copy';

  @override
  String get gardenStagingSavedHelp =>
      'The plant was saved to your private garden.';

  @override
  String get gardenPlaceIndoor => 'Indoor';

  @override
  String get gardenPlaceBalcony => 'Balcony';

  @override
  String get gardenPlaceOutdoor => 'Outdoor';

  @override
  String get gardenChooseStage => 'Choose the observed stage';

  @override
  String get gardenStageHelp =>
      'Only applicable stages are shown. Gallery browsing does not change this choice.';

  @override
  String get gardenStageGuidance => 'Stage guidance';

  @override
  String get gardenBeginnerTip => 'Beginner tip';

  @override
  String get gardenObserveStage =>
      'Choose the stage that matches what you observe. Some stages do not apply to every plant.';

  @override
  String get gardenContinueConditions => 'Continue to growing conditions';

  @override
  String get gardenConditions => 'Growing conditions';

  @override
  String get gardenConditionsHelp =>
      'Save conditions; choose your own reminder interval.';

  @override
  String get gardenYourConditions => 'Your growing conditions';

  @override
  String get gardenStepTwo => 'Step 2 of 3 · Choose what matches your plant.';

  @override
  String get gardenNotSelected => 'Not selected';

  @override
  String get gardenNotSure => 'Not sure?';

  @override
  String get gardenConditionsTip =>
      'Describe the closest match, or leave it blank. These settings do not calculate care advice.';

  @override
  String get gardenEditConditions => 'Edit growing conditions';

  @override
  String get gardenSaveConditions => 'Save conditions';

  @override
  String get gardenConditionError =>
      'Use 200 characters or fewer for this preview.';

  @override
  String get gardenIntervalUnchanged => 'Your interval is unchanged';

  @override
  String get gardenIntervalUnchangedHelp =>
      'Changing conditions will not change the reminder interval you chose.';

  @override
  String get gardenReviewReminders => 'Review personal reminders';

  @override
  String get gardenReminders => 'Personal reminders';

  @override
  String get gardenStepThree => 'Step 3 of 3 · Review your personal plan.';

  @override
  String get gardenCheckReminder => 'Your check reminder';

  @override
  String get gardenChooseInterval => 'Choose your own interval';

  @override
  String get gardenReminderHelp =>
      'Your conditions are recorded with your plant. Choose an interval that works for you. Check your plant before watering.';

  @override
  String get gardenHowCheck => 'How to check';

  @override
  String get gardenCheckPending =>
      'Check instructions for this plant are still being reviewed. No watering recommendation is activated.';

  @override
  String get gardenMakeWork => 'Make this work for you';

  @override
  String get gardenEditable => 'Your schedule is always editable.';

  @override
  String get gardenFrequency => 'Reminder frequency';

  @override
  String get gardenCustomPrompt => 'Or set your own interval';

  @override
  String get gardenCustomInterval => 'Choose a custom interval';

  @override
  String get gardenReminderStatus => 'Reminder status';

  @override
  String get gardenFertilizerOff =>
      'Fertilizer reminders stay OFF. No unreviewed fertilizer advice is activated.';

  @override
  String get gardenIntervalTitle => 'Reminder interval';

  @override
  String get gardenSelectedInterval => 'Selected interval';

  @override
  String get gardenPersonalSchedule => 'Your personal schedule';

  @override
  String get gardenScheduleDisclaimer =>
      'This schedules a check or task. It is not a verified watering recommendation.';

  @override
  String get gardenCustomDays => 'Custom whole number of days';

  @override
  String get gardenPositiveDays =>
      'Choose 1–3,650 days, or leave reminders off.';

  @override
  String get gardenIntervalError =>
      'Enter a whole number from 1 to 3,650 days.';

  @override
  String get gardenUseInterval => 'Use this interval';

  @override
  String get gardenSavePlant => 'Save plant';

  @override
  String get gardenSaving => 'Saving';

  @override
  String get gardenSavingTitle => 'Saving your change';

  @override
  String get gardenSavingHelp =>
      'Your change is being saved. Please wait for confirmation.';

  @override
  String get gardenSaved => 'Saved';

  @override
  String get gardenSavedTitle => 'Change saved';

  @override
  String get gardenMockSavedHelp =>
      'Saved to this mock garden only. Nothing was saved to Supabase. Restarting the preview clears it.';

  @override
  String get gardenSaveFailed => 'Unable to save';

  @override
  String get gardenFailedTitle => 'Change was not confirmed saved';

  @override
  String get gardenFailedHelp =>
      'Keep your input. Retry reconciles the same operation before creating anything, so a lost response does not duplicate the plant.';

  @override
  String get gardenReviewChange => 'Review pending change';

  @override
  String get gardenPendingTitle => 'Confirmation still required';

  @override
  String get gardenPendingHelp =>
      'This is a read-only snapshot. Return and retry the same save to confirm its outcome before editing or submitting another change.';

  @override
  String get gardenContinue => 'Continue';

  @override
  String get gardenHomeHelp => 'A little home for the plants you grow.';

  @override
  String get gardenYourPlants => 'Your plants';

  @override
  String get gardenNoPlants => 'No plants added yet';

  @override
  String get gardenStartLibrary =>
      'Choose a plant from the Library to try this mock flow.';

  @override
  String get gardenNoCopiedTasks =>
      'Empty personal plan · no template tasks copied. Check interval is a personal preference; the task tracker comes later.';

  @override
  String get gardenSectionPending =>
      'This section is not connected in the mock preview.';

  @override
  String get myGardenJourney => 'Your growing journey starts here.';

  @override
  String get myGardenEmptyTitle => 'Your garden is empty';

  @override
  String get myGardenEmptyHelp =>
      'Explore the Plant Library and add your first plant to start tracking its care and progress.';

  @override
  String get myGardenMadeForYou => 'Made for your little garden';

  @override
  String get myGardenPlantsAppear => 'Plants you add will appear here.';

  @override
  String get myGardenPreviewBadge => 'PRIVATE GARDEN · DESIGN PREVIEW';

  @override
  String get myGardenYourGardenPlants => 'Your garden plants';

  @override
  String get myGardenAdd => 'Add';

  @override
  String get myGardenTodayCare => 'Today\'s care';

  @override
  String get myGardenNothingDue => 'No personal tasks need attention today.';

  @override
  String get myGardenDueHelp => 'Due tasks from your saved personal plan';

  @override
  String get myGardenOverdue => 'Overdue';

  @override
  String get myGardenDueToday => 'Due today';

  @override
  String get myGardenUpcoming => 'Upcoming';

  @override
  String get myGardenSeeReminders => 'See reminders';

  @override
  String get myGardenCount => 'Plant count';

  @override
  String get myGardenNoTask => 'No task scheduled yet';

  @override
  String get myGardenStopped => 'Stopped';

  @override
  String get myGardenStoppedHelp =>
      'History is kept; check reminders are stopped.';

  @override
  String get myGardenNextCheck => 'Next check';

  @override
  String get myGardenCheckTask => 'Check soil or roots';

  @override
  String get myGardenSetIntervalLater =>
      'No repeating check reminder. You can set an interval when the care tracker is available.';

  @override
  String get myGardenLoadingHeading => 'Loading your garden';

  @override
  String get myGardenLoadingTitle => 'Loading your garden';

  @override
  String get myGardenLoadingHelp => 'Loading your saved plants.';

  @override
  String get myGardenStagingSessionHelp =>
      'Sign in through Telegram to view your garden.';

  @override
  String get myGardenErrorHeading => 'Unable to load your garden';

  @override
  String get myGardenErrorTitle => 'Your garden could not be loaded';

  @override
  String get myGardenErrorHelp =>
      'We could not fetch your garden. This does not mean your garden is empty. Check your connection and try again. If your session has ended, sign in again.';

  @override
  String get myGardenForbiddenHeading => 'Garden access unavailable';

  @override
  String get myGardenForbiddenTitle => 'Unable to access this garden';

  @override
  String get myGardenForbiddenHelp =>
      'This session does not have permission to view this garden. No private entries are shown. Sign in with the correct account before trying again.';

  @override
  String get myGardenTrackerPending =>
      'Care tracker is the next milestone. This preview keeps your selected garden entry; no care action was recorded.';

  @override
  String get myGardenRemindersPending =>
      'The Reminders screen is not connected yet. My Garden counts come from your saved personal task intervals.';

  @override
  String get myGardenMockSignInHelp =>
      'Preview only: choose Garden view: saved to simulate a valid mock session. No real Telegram sign-in is performed.';

  @override
  String get trackerFullPlan => 'Your full care plan';

  @override
  String get trackerPlanHelp =>
      'View every task here. Tap Edit plan to change your personal copy.';

  @override
  String get trackerPreview => 'MOCK GARDEN ENTRY';

  @override
  String get trackerGettingStarted => 'Getting started';

  @override
  String get trackerProgress => 'Checklist progress';

  @override
  String get trackerOneTime => 'One-time checklist';

  @override
  String get trackerViewSteps => 'View all steps';

  @override
  String get trackerCareTasks => 'Care tasks';

  @override
  String get trackerRecordActualCare =>
      'Record observations and care when you perform them.';

  @override
  String get trackerEditPlan => 'Edit care plan';

  @override
  String get trackerPersonalPlan => 'PERSONAL PLAN';

  @override
  String get trackerOnlyThisEntry =>
      'Changes affect only this garden entry. Back cancels unsaved plan changes.';

  @override
  String get trackerSavePlan => 'Save care plan';

  @override
  String get trackerFertilize => 'Fertilize';

  @override
  String get trackerFertilized => 'Fertilizer applied';

  @override
  String get trackerFertilizerGuide => 'Fertilizer guidance';

  @override
  String get trackerFertilizerPending =>
      'Pending review. No verified interval or fertilizer recommendation is activated.';

  @override
  String get trackerFertilizerSafety =>
      'Follow reviewed guidance and the product label. A personal reminder is not a researched recommendation.';

  @override
  String get trackerFertilizerReminder => 'Fertilizer reminder';

  @override
  String get trackerKeepOff => 'Keep reminders off';

  @override
  String get trackerUsePersonalReminder => 'Save personal reminder choice';

  @override
  String get trackerSetInterval => 'Set interval';

  @override
  String get trackerNotSet => 'Not set';

  @override
  String get trackerRecordCheck => 'Record check';

  @override
  String get trackerLastObservation => 'Last observation';

  @override
  String get trackerWaterSeparate => 'Watering is a separate record';

  @override
  String get trackerWaterSeparateHelp =>
      'Observe moisture. Record actual watering separately.';

  @override
  String get trackerRecordCare => 'Record care';

  @override
  String get trackerRecordWater => 'Record watering';

  @override
  String get trackerWatered => 'Watered';

  @override
  String get trackerObserved => 'Moisture observed';

  @override
  String get trackerTaskDone => 'Personal task completed';

  @override
  String get trackerRecordTask => 'Record task completed';

  @override
  String get trackerRecordFertilizer => 'Record fertilizer applied';

  @override
  String get trackerSaveRecord => 'Save record';

  @override
  String get trackerConfirmWater => 'Confirm watered';

  @override
  String get trackerDidWater => 'Did you actually water?';

  @override
  String get trackerWaterConfirmHelp =>
      'Only confirm after watering. A due task or dry observation is not a watering record.';

  @override
  String get trackerDidFertilize => 'Did you actually apply fertilizer?';

  @override
  String get trackerFertilizerRecordHelp =>
      'This records an action you performed. It does not enable a schedule or turn pending advice into a recommendation.';

  @override
  String get trackerDidTask => 'Did you perform this task?';

  @override
  String get trackerTaskRecordHelp =>
      'Confirm only the selected task. Other tasks remain unchanged.';

  @override
  String get trackerDateTime => 'Date and time';

  @override
  String get trackerOptionalNote => 'Optional note';

  @override
  String get trackerRecordError =>
      'Check the input. Text must fit the preview limits; dates must be between the start date and now, and intervals must fit the supported calendar range.';

  @override
  String get trackerReviewObservation => 'Review observation';

  @override
  String get trackerWhatObserved => 'What did you observe?';

  @override
  String get trackerNotSaved => 'Observation selected · not saved yet';

  @override
  String get trackerObservationHelp =>
      'Choose an observation, then save. A check does not record watering or activate advice.';

  @override
  String get trackerDry => 'Dry';

  @override
  String get trackerMoist => 'Moist';

  @override
  String get trackerWet => 'Wet';

  @override
  String get trackerSelectObservation => 'Select an observation first';

  @override
  String get trackerSaveObservation => 'Save observation';

  @override
  String get trackerNeverByDate => 'Never water by date alone';

  @override
  String get trackerCheckSafety =>
      'A reminder is a prompt to observe soil or roots. Use plant-specific reviewed guidance before deciding to water.';

  @override
  String get trackerPersonalNote => 'Personal note';

  @override
  String get trackerGardenNote => 'Garden note';

  @override
  String get trackerSaveNote => 'Save note';

  @override
  String get trackerNoteLimit =>
      'Use 4,000 characters or fewer in this preview.';

  @override
  String get trackerMyNotes => 'My notes';

  @override
  String get trackerEditNote => 'Edit note';

  @override
  String get trackerNoNote => 'No personal note yet.';

  @override
  String get trackerChecklistMilestone => 'Checklist and milestones';

  @override
  String get trackerChecklist => 'Checklist step';

  @override
  String get trackerMilestone => 'Milestone';

  @override
  String get trackerPersonalItem => 'Personal checklist or milestone';

  @override
  String get trackerItemHelp =>
      'Record observations you choose. No automatic growth prediction is made.';

  @override
  String get trackerItem => 'Item';

  @override
  String get trackerItemError =>
      'Enter a personal item using 300 characters or fewer.';

  @override
  String get trackerCompleted => 'Completed';

  @override
  String get trackerReached => 'Reached';

  @override
  String get trackerDateObserved => 'Date observed';

  @override
  String get trackerNotRecorded => 'Not recorded yet';

  @override
  String get trackerSaveItem => 'Save item';

  @override
  String get trackerChecklistHelp =>
      'Personal checklist · completion from your records';

  @override
  String get trackerNoSteps => 'No personal checklist steps yet.';

  @override
  String get trackerAddStep => 'Add step';

  @override
  String get trackerEditSteps => 'Edit steps';

  @override
  String get trackerMilestones => 'Milestones';

  @override
  String get trackerMilestonesHelp => 'Celebrate progress as your plant grows.';

  @override
  String get trackerNoMilestones => 'No personal milestones yet.';

  @override
  String get trackerAddMilestone => 'Add milestone';

  @override
  String get trackerTaskName => 'Task name';

  @override
  String get trackerTaskNameError =>
      'Enter a task name using 100 characters or fewer.';

  @override
  String get trackerInstructions => 'Your own instructions (optional)';

  @override
  String get trackerAddTask => 'Add custom task';

  @override
  String get trackerEditTask => 'Edit task';

  @override
  String get trackerSaveTask => 'Save task';

  @override
  String get trackerNoReminder => 'No reminder';

  @override
  String get trackerGuideIntervalUnavailable =>
      'No reviewed guide interval is available';

  @override
  String get trackerPersonalIntervalHelp =>
      'Choose a personal interval or leave reminders off. A reminder does not mean watering is required.';

  @override
  String get trackerRemoveTask => 'Remove task';

  @override
  String get trackerDeleteTask => 'Delete this personal task?';

  @override
  String get trackerDeleteTaskHelp =>
      'Remove only this garden task. Existing care records remain in history without a task link when the plan is saved.';

  @override
  String get trackerRestoreGuide => 'Restore guide';

  @override
  String get trackerRestorePending => 'Starter guide pending review';

  @override
  String get trackerRestoreHelp =>
      'A reviewed starter guide is not available yet. Your existing personal tasks will be kept.';

  @override
  String get trackerNoTasks => 'No personal care tasks';

  @override
  String get trackerEmptyPlanHelp =>
      'Add only tasks you choose. No unreviewed template is activated.';

  @override
  String get trackerSettings => 'Plant settings';

  @override
  String get trackerSaveSettings => 'Save plant settings';

  @override
  String get trackerReminderPreferences => 'Reminder preferences';

  @override
  String get trackerNoRecalculate =>
      'Your chosen intervals stay unchanged when conditions or growth stage change.';

  @override
  String get trackerManage => 'Manage entry';

  @override
  String get trackerManagePlant => 'Manage plant';

  @override
  String get trackerStopEntry => 'Stop growing this plant?';

  @override
  String get trackerConfirmStop => 'Confirm stop';

  @override
  String get trackerStopHelp =>
      'Stop reminders and keep this entry, its personal plan, notes and care history.';

  @override
  String get trackerDeleteEntry => 'Delete this garden entry?';

  @override
  String get trackerDeleteEntryHelp =>
      'This removes only this mock entry, its tasks, notes and history. Other garden entries and catalogue plants are preserved.';

  @override
  String get trackerConfirmDelete => 'Confirm delete';

  @override
  String get trackerHistory => 'Care history';

  @override
  String get trackerCareLog => 'Care log';

  @override
  String get trackerHistoryHelp =>
      'Only care you explicitly record appears here. Watering and checks stay separate.';

  @override
  String get trackerNoRecords => 'No care records yet.';

  @override
  String get trackerAddRecord => 'Add care record';

  @override
  String get trackerViewAll => 'View all';

  @override
  String get trackerWarnings => 'Warning signs';

  @override
  String get trackerWarningsPending =>
      'Plant warning information pending review';

  @override
  String get trackerNoDiagnosis =>
      'No diagnosis is inferred from a reminder or photo.';

  @override
  String get trackerResearchPending =>
      'Missing research remains pending. Inspect the plant profile for available sources.';

  @override
  String get trackerProblems => 'See problems and sources';

  @override
  String get trackerPlantInfo => 'View plant info';

  @override
  String get trackerPhotos => 'Private photos';

  @override
  String get trackerJournalPending =>
      'The private photo journal is a separate milestone. No photo was uploaded or changed.';

  @override
  String get trackerLocalOnly =>
      'Local mock only · no cloud synchronization or real account changes.';

  @override
  String get trackerUnavailable => 'Garden entry unavailable';

  @override
  String get trackerConflict => 'This entry changed';

  @override
  String get trackerConflictHelp =>
      'Review the current entry before saving again. Your draft has not overwritten a newer change.';

  @override
  String get trackerNextDue => 'Next due';

  @override
  String get trackerStagingReadOnly => 'Saved care plan · read only';

  @override
  String get trackerEmptySavedPlan => 'No saved care tasks';

  @override
  String get trackerStagingSavedPlan => 'Saved personal care plan';

  @override
  String get trackerPrivateEditHelp =>
      'Edit, add or remove items in this entry’s personal plan. Changes stay unsaved until Save care plan. New tasks have reminders off. Back cancels unsaved changes.';

  @override
  String get trackerPrivateTextError =>
      'Enter text using 2,000 characters or fewer.';

  @override
  String get trackerPrivateSaveUnconfirmed =>
      'Save not confirmed. Retry sends the same change safely. Reopen the plan to check its saved state.';

  @override
  String get trackerReloadPlan => 'Reload saved plan';

  @override
  String get trackerPrivateRemoveHelp =>
      'Remove this item from this entry’s plan when you save. Other garden entries and the catalogue stay unchanged.';

  @override
  String get trackerResumeHelp =>
      'Resume in-app reminders using your saved personal intervals. Existing notes, tasks and history are kept.';

  @override
  String get trackerRecentHistory =>
      'Latest 5 saved records. Open all history for older records.';

  @override
  String get trackerRecordNow =>
      'This records care at the time you press Save.';

  @override
  String get trackerIntervalLimit =>
      'Enter a whole number from 1 to 3,650 days, or leave reminders off.';

  @override
  String get trackerResumeEntry => 'Resume growing';

  @override
  String get trackerCareRecordType => 'What does this task record?';

  @override
  String get trackerRemindersUnavailable =>
      'Reminders unavailable. Refresh to check saved schedules.';

  @override
  String get trackerPersonalReminderLabel => 'Your chosen personal interval';

  @override
  String get trackerRemindersSubtitle => 'Your plant care, all in one place.';

  @override
  String get trackerNoneDue => 'No tasks due now';

  @override
  String get trackerTasksAttention => 'task(s) need attention';

  @override
  String get trackerRemindersHelp =>
      'Check your care tasks when you open the app.';

  @override
  String get trackerNoOverdue => 'No overdue tasks — nice work!';

  @override
  String get trackerNoUpcoming => 'No upcoming tasks with an enabled reminder.';

  @override
  String get trackerRemindersFromPlan => 'Reminders use your care plan';

  @override
  String get infoSubtitle => 'A little more about your plant companion.';

  @override
  String get infoLanguage => 'Language preferences';

  @override
  String get infoSync => 'Sync status';

  @override
  String get infoAbout =>
      'Made to help beginners explore and care for plants, with a focus on Cambodia.';

  @override
  String get infoTabs => 'Plant Library · My Garden · Reminders';

  @override
  String get infoCommunity => 'App tutorials';

  @override
  String get infoTelegram => 'Learn to use DamPka on Telegram';

  @override
  String get infoCommunityHelp =>
      'Find tutorials and instructions for using the app.';

  @override
  String get infoCommunityPending => 'Community link pending';

  @override
  String get infoCredits => 'Sources and photo credits';

  @override
  String get infoCreditsHelp =>
      'Open a plant profile in the Library for its available sources and approved photo credits.';

  @override
  String get infoDisclaimer => 'Care tips are guidance';

  @override
  String get infoDisclaimerHelp =>
      'Conditions vary. Observe your plant—care suggestions are not guarantees.';

  @override
  String get infoConfirmedCloud => 'Confirmed cloud saves';

  @override
  String get infoCloudHelp =>
      'Only confirmed cloud changes can be recovered. A failed or unconfirmed save needs checking before you leave the editor.';

  @override
  String get libraryCached =>
      'Connection lost. Showing previously loaded Library data. Photos may be unavailable. Reconnect to refresh or save.';

  @override
  String get infoSyncHelp =>
      'The server confirms saved changes. Retry unconfirmed changes safely. During a connection loss, this session can show previously loaded Library information. Private features require a connection. There is no background sync.';

  @override
  String get infoLogoutUnconfirmed =>
      'Sign-out was not confirmed. Retry, or close the app. Private requests still require a valid session.';

  @override
  String get gardenEntryName => 'Garden entry name (optional)';

  @override
  String get trackerPrivateDeleteHelp =>
      'Permanently remove only this garden entry, its personal tasks, notes and care history. The catalogue and other entries are kept. Back cancels.';

  @override
  String get trackerSettingsDateHelp =>
      'Use YYYY-MM-DD for the start date. It cannot move past a saved care record. Changes to conditions never choose new reminder intervals for you.';

  @override
  String get photoSaveUnconfirmed =>
      'Photo change not confirmed. Retry sends the same request safely. Reopen the journal to check saved photos.';

  @override
  String get photoUnavailable => 'Photo unavailable';

  @override
  String get photoPrivateEntry => 'Private · current garden entry';

  @override
  String get photoDelete => 'Delete photo?';

  @override
  String get photoDeleteHelp =>
      'Remove this photo from your private journal. It becomes inaccessible immediately and the file is queued for cleanup.';

  @override
  String get photoNoPhotos => 'No photos yet';

  @override
  String get photoNoPhotosHelp =>
      'Add your first photo to follow this plant\'s progress. Your garden photos are private.';

  @override
  String get photoAdd => 'Add photo';

  @override
  String get photoOpen => 'Open photo';

  @override
  String get photoChoose => 'Choose a garden photo';

  @override
  String get photoPickError =>
      'The photo could not be opened. Try a smaller JPEG or PNG, or a screenshot.';

  @override
  String get photoChooseHelp =>
      'Your device will open its photo picker. Choose a JPEG or PNG up to 5 MB and 16 megapixels. When you return, check the preview and tap Upload photo.';

  @override
  String get photoInputError =>
      'Check the image, caption and date. Use a JPEG or PNG within the limits, a caption up to 2,000 characters, and a valid date no later than today.';

  @override
  String get photoUpload => 'Upload photo';

  @override
  String photoUsage(int entry, int total, String used) {
    return 'This plant: $entry/10 photos · Account: $total/50\nStorage: $used of 25 MiB, including pending uploads';
  }

  @override
  String get photoUploadPolicy =>
      'Private journal. Upload only images you have permission to use. Larger images are compressed to about 500 KB or less.';

  @override
  String get photoEntryFull =>
      'This plant has reached 10 photos. Remove a photo from this plant or wait for pending uploads to clear.';

  @override
  String get photoAccountFull =>
      'Your account has reached 50 photos. Remove a photo or wait for pending uploads to clear.';

  @override
  String get photoStorageFull =>
      'Not enough space in your 25 MiB allowance. Try a smaller photo or free up space.';

  @override
  String get photoDayLimit =>
      'You can start 20 uploads in 24 hours. Try again later.';

  @override
  String get photoMinuteLimit =>
      'You can start 5 uploads per minute. Wait a minute and try again.';

  @override
  String get photoCaption => 'Caption (optional)';

  @override
  String get photoTakenDate => 'Taken date (optional, YYYY-MM-DD)';

  @override
  String get infoOpenTutorials => 'Open app tutorials';

  @override
  String get infoTutorialOpenFailed =>
      'Could not open the tutorials. Please try again.';

  @override
  String get trackerRecordDateHelp =>
      'Choose when you performed the care. Dates must be between this entry\'s start date and now.';

  @override
  String get trackerRecordDate => 'Care date (YYYY-MM-DD)';

  @override
  String get trackerRecordTime => 'Care time (HH:mm)';

  @override
  String get previousPage => 'Previous page';

  @override
  String get nextPage => 'Next page';

  @override
  String get detailsPrototypeTitle => 'Reviewed care guidance';

  @override
  String get detailsPrototypeHelp =>
      'Review the source limitations below. Reminder dates prompt you to check the plant’s condition. Record watering separately.';

  @override
  String get detailsLikelyCause => 'Possible cause';

  @override
  String get detailsSuggestedAction => 'Suggested action';

  @override
  String get detailsHumanSafetyTitle => 'Human safety';

  @override
  String get detailsPetSafetyTitle => 'Pet safety';

  @override
  String get detailsStarterPlan => 'Starter care plan';

  @override
  String get detailsReviewedStageHelp =>
      'Stage guidance is reference information. It does not predict this plant\'s age, progress or health. Your saved stage changes only when you edit it.';
}
