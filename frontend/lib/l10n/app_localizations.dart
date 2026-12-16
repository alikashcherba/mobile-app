import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_bn.dart';
import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_hi.dart';
import 'app_localizations_it.dart';
import 'app_localizations_ja.dart';
import 'app_localizations_ka.dart';
import 'app_localizations_ko.dart';
import 'app_localizations_nl.dart';
import 'app_localizations_pl.dart';
import 'app_localizations_pt.dart';
import 'app_localizations_ru.dart';
import 'app_localizations_th.dart';
import 'app_localizations_tr.dart';
import 'app_localizations_vi.dart';
import 'app_localizations_zh.dart';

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
    Locale('ar'),
    Locale('bn'),
    Locale('de'),
    Locale('en'),
    Locale('es'),
    Locale('fr'),
    Locale('hi'),
    Locale('it'),
    Locale('ja'),
    Locale('ka'),
    Locale('ko'),
    Locale('nl'),
    Locale('pl'),
    Locale('pt'),
    Locale('ru'),
    Locale('th'),
    Locale('tr'),
    Locale('vi'),
    Locale('zh')
  ];

  /// No description provided for @profileStatRating.
  ///
  /// In en, this message translates to:
  /// **'Rating'**
  String get profileStatRating;

  /// No description provided for @profileStatChallenges.
  ///
  /// In en, this message translates to:
  /// **'Challenges'**
  String get profileStatChallenges;

  /// No description provided for @profileStatSuccessRate.
  ///
  /// In en, this message translates to:
  /// **'Success rate'**
  String get profileStatSuccessRate;

  /// No description provided for @profileStatSouls.
  ///
  /// In en, this message translates to:
  /// **'aura'**
  String get profileStatSouls;

  /// No description provided for @vibrationOn.
  ///
  /// In en, this message translates to:
  /// **'Vibration on'**
  String get vibrationOn;

  /// No description provided for @vibrationOff.
  ///
  /// In en, this message translates to:
  /// **'Vibration off'**
  String get vibrationOff;

  /// No description provided for @menuHelpSupport.
  ///
  /// In en, this message translates to:
  /// **'Help & Support'**
  String get menuHelpSupport;

  /// No description provided for @menuPrivacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get menuPrivacyPolicy;

  /// No description provided for @menuLogout.
  ///
  /// In en, this message translates to:
  /// **'Logout'**
  String get menuLogout;

  /// No description provided for @snackLogoutError.
  ///
  /// In en, this message translates to:
  /// **'Could not log out. Try again.'**
  String get snackLogoutError;

  /// No description provided for @editProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get editProfile;

  /// No description provided for @primaryColor.
  ///
  /// In en, this message translates to:
  /// **'Primary color'**
  String get primaryColor;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @languageTitle.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageTitle;

  /// No description provided for @languageSubtitleSystem.
  ///
  /// In en, this message translates to:
  /// **'Phone default'**
  String get languageSubtitleSystem;

  /// No description provided for @languageSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose language'**
  String get languageSheetTitle;

  /// No description provided for @languageOptionSystem.
  ///
  /// In en, this message translates to:
  /// **'Use phone language'**
  String get languageOptionSystem;

  /// No description provided for @navCreateChallenge.
  ///
  /// In en, this message translates to:
  /// **'Create Challenge'**
  String get navCreateChallenge;

  /// No description provided for @chatAttachGhostLabel.
  ///
  /// In en, this message translates to:
  /// **'can i get a peek?'**
  String get chatAttachGhostLabel;

  /// No description provided for @chatAttachTakePhoto.
  ///
  /// In en, this message translates to:
  /// **'take a photo'**
  String get chatAttachTakePhoto;

  /// No description provided for @chatAttachAddFiles.
  ///
  /// In en, this message translates to:
  /// **'add photos & files'**
  String get chatAttachAddFiles;

  /// No description provided for @chatAttachShareLocation.
  ///
  /// In en, this message translates to:
  /// **'share location'**
  String get chatAttachShareLocation;

  /// No description provided for @chatAttachWhatCanIDo.
  ///
  /// In en, this message translates to:
  /// **'what can i do?'**
  String get chatAttachWhatCanIDo;

  /// No description provided for @chatHintTypeMessage.
  ///
  /// In en, this message translates to:
  /// **'Type your message...'**
  String get chatHintTypeMessage;

  /// No description provided for @botChatQuickCreateChallenge.
  ///
  /// In en, this message translates to:
  /// **'Create challenge'**
  String get botChatQuickCreateChallenge;

  /// No description provided for @botChatQuickHowItWorks.
  ///
  /// In en, this message translates to:
  /// **'How it works'**
  String get botChatQuickHowItWorks;

  /// No description provided for @botChatQuickChallengeFriend.
  ///
  /// In en, this message translates to:
  /// **'Challenge a friend'**
  String get botChatQuickChallengeFriend;

  /// No description provided for @botChatQuickWallet.
  ///
  /// In en, this message translates to:
  /// **'Aura vault'**
  String get botChatQuickWallet;

  /// No description provided for @botChatQuickAskAnything.
  ///
  /// In en, this message translates to:
  /// **'Ask anything'**
  String get botChatQuickAskAnything;

  /// No description provided for @botChatQuickJustChat.
  ///
  /// In en, this message translates to:
  /// **'Just chat'**
  String get botChatQuickJustChat;

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileTitle;

  /// No description provided for @walletTitle.
  ///
  /// In en, this message translates to:
  /// **'Aura vault'**
  String get walletTitle;

  /// No description provided for @notificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notificationsTitle;

  /// No description provided for @friendsTitle.
  ///
  /// In en, this message translates to:
  /// **'Your friends'**
  String get friendsTitle;

  /// No description provided for @noFriends.
  ///
  /// In en, this message translates to:
  /// **'No friends'**
  String get noFriends;

  /// No description provided for @addSome.
  ///
  /// In en, this message translates to:
  /// **'add some!'**
  String get addSome;

  /// No description provided for @noResults.
  ///
  /// In en, this message translates to:
  /// **'No results'**
  String get noResults;

  /// No description provided for @friendFallback.
  ///
  /// In en, this message translates to:
  /// **'Friend'**
  String get friendFallback;

  /// No description provided for @friendFallbackLower.
  ///
  /// In en, this message translates to:
  /// **'friend'**
  String get friendFallbackLower;

  /// No description provided for @noMatches.
  ///
  /// In en, this message translates to:
  /// **'No matches'**
  String get noMatches;

  /// No description provided for @sortByMessages.
  ///
  /// In en, this message translates to:
  /// **'By messages'**
  String get sortByMessages;

  /// No description provided for @sortByRating.
  ///
  /// In en, this message translates to:
  /// **'By rating'**
  String get sortByRating;

  /// No description provided for @sortByAlphabet.
  ///
  /// In en, this message translates to:
  /// **'By alphabet'**
  String get sortByAlphabet;

  /// No description provided for @createIChallenge.
  ///
  /// In en, this message translates to:
  /// **'I challenge'**
  String get createIChallenge;

  /// No description provided for @createChallengeTitle.
  ///
  /// In en, this message translates to:
  /// **'Create challenge'**
  String get createChallengeTitle;

  /// No description provided for @createChooseFriendsApprove.
  ///
  /// In en, this message translates to:
  /// **'Choose friends to approve your proof'**
  String get createChooseFriendsApprove;

  /// No description provided for @createVerdictDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'After a verdict is delivered, it cannot be contested. Choose friends you trust, and choose them wisely.'**
  String get createVerdictDisclaimer;

  /// No description provided for @createMyself.
  ///
  /// In en, this message translates to:
  /// **'myself'**
  String get createMyself;

  /// No description provided for @ratingTitle.
  ///
  /// In en, this message translates to:
  /// **'Rating'**
  String get ratingTitle;

  /// No description provided for @noRatingData.
  ///
  /// In en, this message translates to:
  /// **'No rating data'**
  String get noRatingData;

  /// No description provided for @challengesCompletedSuffix.
  ///
  /// In en, this message translates to:
  /// **'challenges completed'**
  String get challengesCompletedSuffix;

  /// No description provided for @sortByScore.
  ///
  /// In en, this message translates to:
  /// **'By score'**
  String get sortByScore;

  /// No description provided for @sortMyPlace.
  ///
  /// In en, this message translates to:
  /// **'My place'**
  String get sortMyPlace;

  /// No description provided for @deadlinesCalendarTitle.
  ///
  /// In en, this message translates to:
  /// **'Deadlines Calendar'**
  String get deadlinesCalendarTitle;

  /// No description provided for @noDeadlines.
  ///
  /// In en, this message translates to:
  /// **'No Challenges'**
  String get noDeadlines;

  /// No description provided for @createOne.
  ///
  /// In en, this message translates to:
  /// **'create one!'**
  String get createOne;

  /// No description provided for @archiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get archiveTitle;

  /// No description provided for @noArchivedChallenges.
  ///
  /// In en, this message translates to:
  /// **'No archived challenges'**
  String get noArchivedChallenges;

  /// No description provided for @nothingInThisCategory.
  ///
  /// In en, this message translates to:
  /// **'Nothing in this category'**
  String get nothingInThisCategory;

  /// No description provided for @archiveSucceeded.
  ///
  /// In en, this message translates to:
  /// **'Succeeded'**
  String get archiveSucceeded;

  /// No description provided for @archiveFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get archiveFailed;

  /// No description provided for @recurringLabel.
  ///
  /// In en, this message translates to:
  /// **'Recurring'**
  String get recurringLabel;

  /// No description provided for @oneTimeLabel.
  ///
  /// In en, this message translates to:
  /// **'One time'**
  String get oneTimeLabel;

  /// No description provided for @chatBrianAutoReply.
  ///
  /// In en, this message translates to:
  /// **'I\'m {ghostName}. What do you need?'**
  String chatBrianAutoReply(Object ghostName);

  /// No description provided for @chatGreetingTitle.
  ///
  /// In en, this message translates to:
  /// **'Hi, I am {ghostName}!'**
  String chatGreetingTitle(Object ghostName);

  /// No description provided for @chatGreetingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'How can I help you, {nickname}?'**
  String chatGreetingSubtitle(Object nickname);

  /// No description provided for @chatBulletCreateChallenge.
  ///
  /// In en, this message translates to:
  /// **'create a specific challenge'**
  String get chatBulletCreateChallenge;

  /// No description provided for @chatBulletChallengeFriend.
  ///
  /// In en, this message translates to:
  /// **'challenge a friend'**
  String get chatBulletChallengeFriend;

  /// No description provided for @chatBulletAskAnything.
  ///
  /// In en, this message translates to:
  /// **'anything about me or this app'**
  String get chatBulletAskAnything;

  /// No description provided for @chatBulletJustChat.
  ///
  /// In en, this message translates to:
  /// **'just chat with me'**
  String get chatBulletJustChat;

  /// No description provided for @chatFaqTitle.
  ///
  /// In en, this message translates to:
  /// **'Frequently asked questions:'**
  String get chatFaqTitle;

  /// No description provided for @chatFaqWithdrawQuestion.
  ///
  /// In en, this message translates to:
  /// **'Is it possible to withdraw money\\n from the app?'**
  String get chatFaqWithdrawQuestion;

  /// No description provided for @chatFaqNoAnswer.
  ///
  /// In en, this message translates to:
  /// **'• NO'**
  String get chatFaqNoAnswer;

  /// No description provided for @chatFaqRealDeadQuestion.
  ///
  /// In en, this message translates to:
  /// **'Is this a real dead person?'**
  String get chatFaqRealDeadQuestion;

  /// No description provided for @chatHowToUseTitle.
  ///
  /// In en, this message translates to:
  /// **'How to use this chat:'**
  String get chatHowToUseTitle;

  /// No description provided for @chatHowToUseAction.
  ///
  /// In en, this message translates to:
  /// **'attach or type then send!'**
  String get chatHowToUseAction;

  /// No description provided for @createTo.
  ///
  /// In en, this message translates to:
  /// **'to'**
  String get createTo;

  /// No description provided for @createHintAction.
  ///
  /// In en, this message translates to:
  /// **'action'**
  String get createHintAction;

  /// No description provided for @createIconLabel.
  ///
  /// In en, this message translates to:
  /// **'icon'**
  String get createIconLabel;

  /// No description provided for @createOneTimeShort.
  ///
  /// In en, this message translates to:
  /// **'one time'**
  String get createOneTimeShort;

  /// No description provided for @createAllDayShort.
  ///
  /// In en, this message translates to:
  /// **'all day'**
  String get createAllDayShort;

  /// No description provided for @createEveryLabel.
  ///
  /// In en, this message translates to:
  /// **'every'**
  String get createEveryLabel;

  /// No description provided for @createAtLabel.
  ///
  /// In en, this message translates to:
  /// **'at'**
  String get createAtLabel;

  /// No description provided for @createTillLabel.
  ///
  /// In en, this message translates to:
  /// **'till'**
  String get createTillLabel;

  /// No description provided for @createHintTime.
  ///
  /// In en, this message translates to:
  /// **'time'**
  String get createHintTime;

  /// No description provided for @createHintEndDate.
  ///
  /// In en, this message translates to:
  /// **'end date'**
  String get createHintEndDate;

  /// No description provided for @createStakeIfFail.
  ///
  /// In en, this message translates to:
  /// **'If I fail, I will lose'**
  String get createStakeIfFail;

  /// No description provided for @createHintStakeAmount.
  ///
  /// In en, this message translates to:
  /// **'aura'**
  String get createHintStakeAmount;

  /// No description provided for @createProofIntro.
  ///
  /// In en, this message translates to:
  /// **'to prove it I will'**
  String get createProofIntro;

  /// No description provided for @createVerificationBy.
  ///
  /// In en, this message translates to:
  /// **'verification is handled by'**
  String get createVerificationBy;

  /// No description provided for @createApproverFriends.
  ///
  /// In en, this message translates to:
  /// **'friends'**
  String get createApproverFriends;

  /// No description provided for @createBrainApproverTypewriter.
  ///
  /// In en, this message translates to:
  /// **'I\'ll check that you met the challenge terms. If I\'m wrong, you can always dispute my decision.'**
  String get createBrainApproverTypewriter;

  /// No description provided for @createEveryOptionDay.
  ///
  /// In en, this message translates to:
  /// **'day'**
  String get createEveryOptionDay;

  /// No description provided for @createEveryOptionMonday.
  ///
  /// In en, this message translates to:
  /// **'monday'**
  String get createEveryOptionMonday;

  /// No description provided for @createEveryOptionTuesday.
  ///
  /// In en, this message translates to:
  /// **'tuesday'**
  String get createEveryOptionTuesday;

  /// No description provided for @createEveryOptionWednesday.
  ///
  /// In en, this message translates to:
  /// **'wednesday'**
  String get createEveryOptionWednesday;

  /// No description provided for @createEveryOptionThursday.
  ///
  /// In en, this message translates to:
  /// **'thursday'**
  String get createEveryOptionThursday;

  /// No description provided for @createEveryOptionFriday.
  ///
  /// In en, this message translates to:
  /// **'friday'**
  String get createEveryOptionFriday;

  /// No description provided for @createEveryOptionSaturday.
  ///
  /// In en, this message translates to:
  /// **'saturday'**
  String get createEveryOptionSaturday;

  /// No description provided for @createEveryOptionSunday.
  ///
  /// In en, this message translates to:
  /// **'sunday'**
  String get createEveryOptionSunday;

  /// No description provided for @createEveryOptionWeek.
  ///
  /// In en, this message translates to:
  /// **'week'**
  String get createEveryOptionWeek;

  /// No description provided for @createEveryOptionMonth.
  ///
  /// In en, this message translates to:
  /// **'month'**
  String get createEveryOptionMonth;

  /// No description provided for @createEveryOptionYear.
  ///
  /// In en, this message translates to:
  /// **'year'**
  String get createEveryOptionYear;

  /// No description provided for @proofOptionTakePhoto.
  ///
  /// In en, this message translates to:
  /// **'take a photo'**
  String get proofOptionTakePhoto;

  /// No description provided for @proofOptionTakeScreenshot.
  ///
  /// In en, this message translates to:
  /// **'take a screenshot'**
  String get proofOptionTakeScreenshot;

  /// No description provided for @proofOptionRecordVideo.
  ///
  /// In en, this message translates to:
  /// **'record a video'**
  String get proofOptionRecordVideo;

  /// No description provided for @proofOptionCheckInLocation.
  ///
  /// In en, this message translates to:
  /// **'check in at location'**
  String get proofOptionCheckInLocation;

  /// No description provided for @proofOptionShareScreenTime.
  ///
  /// In en, this message translates to:
  /// **'share screen time'**
  String get proofOptionShareScreenTime;

  /// No description provided for @proofOptionStepCount.
  ///
  /// In en, this message translates to:
  /// **'step count'**
  String get proofOptionStepCount;

  /// No description provided for @proofOptionTapToConfirm.
  ///
  /// In en, this message translates to:
  /// **'tap to confirm'**
  String get proofOptionTapToConfirm;

  /// No description provided for @proofOptionVoiceNote.
  ///
  /// In en, this message translates to:
  /// **'voice note'**
  String get proofOptionVoiceNote;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search...'**
  String get searchHint;

  /// No description provided for @searchChallenges.
  ///
  /// In en, this message translates to:
  /// **'Search challenges...'**
  String get searchChallenges;

  /// No description provided for @searchFriends.
  ///
  /// In en, this message translates to:
  /// **'Search friends...'**
  String get searchFriends;

  /// No description provided for @searchRating.
  ///
  /// In en, this message translates to:
  /// **'Search rating...'**
  String get searchRating;

  /// No description provided for @challengeDetailCancelTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel challenge?'**
  String get challengeDetailCancelTitle;

  /// No description provided for @challengeDetailCancelBody.
  ///
  /// In en, this message translates to:
  /// **'You won\'t get this aura back.'**
  String get challengeDetailCancelBody;

  /// No description provided for @challengeDetailKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep'**
  String get challengeDetailKeep;

  /// No description provided for @challengeDetailCancelAction.
  ///
  /// In en, this message translates to:
  /// **'Cancel challenge'**
  String get challengeDetailCancelAction;

  /// No description provided for @challengeFallbackTitle.
  ///
  /// In en, this message translates to:
  /// **'Challenge'**
  String get challengeFallbackTitle;

  /// No description provided for @onboardingDontWasteYourTimeUse.
  ///
  /// In en, this message translates to:
  /// **'Don\'t waste your life, use'**
  String get onboardingDontWasteYourTimeUse;

  /// No description provided for @onboardingGetStarted.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get onboardingGetStarted;

  /// No description provided for @onboardingAlreadyHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'I already have an account'**
  String get onboardingAlreadyHaveAccount;

  /// No description provided for @onboardingGoalOutcomeWasteLess.
  ///
  /// In en, this message translates to:
  /// **'waste less time'**
  String get onboardingGoalOutcomeWasteLess;

  /// No description provided for @onboardingGoalOutcomeProductive.
  ///
  /// In en, this message translates to:
  /// **'be more productive'**
  String get onboardingGoalOutcomeProductive;

  /// No description provided for @onboardingGoalOutcomeScreenTime.
  ///
  /// In en, this message translates to:
  /// **'decrease my screen time'**
  String get onboardingGoalOutcomeScreenTime;

  /// No description provided for @onboardingGoalChoiceWasteLess.
  ///
  /// In en, this message translates to:
  /// **'Waste less time'**
  String get onboardingGoalChoiceWasteLess;

  /// No description provided for @onboardingGoalChoiceProductive.
  ///
  /// In en, this message translates to:
  /// **'Be more productive'**
  String get onboardingGoalChoiceProductive;

  /// No description provided for @onboardingGoalChoiceScreenTime.
  ///
  /// In en, this message translates to:
  /// **'Decrease my screen time'**
  String get onboardingGoalChoiceScreenTime;

  /// No description provided for @onboardingHowCanICallYou.
  ///
  /// In en, this message translates to:
  /// **'How can I call you?'**
  String get onboardingHowCanICallYou;

  /// No description provided for @onboardingNicknameHint.
  ///
  /// In en, this message translates to:
  /// **'Nickname'**
  String get onboardingNicknameHint;

  /// No description provided for @onboardingTagHint.
  ///
  /// In en, this message translates to:
  /// **'tag'**
  String get onboardingTagHint;

  /// No description provided for @onboardingCallMeEllipsis.
  ///
  /// In en, this message translates to:
  /// **'You can call me …'**
  String get onboardingCallMeEllipsis;

  /// No description provided for @onboardingCallMeWithName.
  ///
  /// In en, this message translates to:
  /// **'You can call me {name}'**
  String onboardingCallMeWithName(Object name);

  /// No description provided for @onboardingGhostAssistantIntro.
  ///
  /// In en, this message translates to:
  /// **'Meet your personal ghost assistant. Name it!'**
  String get onboardingGhostAssistantIntro;

  /// No description provided for @onboardingGhostNameHint.
  ///
  /// In en, this message translates to:
  /// **'Ghost'**
  String get onboardingGhostNameHint;

  /// No description provided for @onboardingGhostNameContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get onboardingGhostNameContinue;

  /// No description provided for @onboardingSetGoalTitle.
  ///
  /// In en, this message translates to:
  /// **'Set your goal!'**
  String get onboardingSetGoalTitle;

  /// No description provided for @onboardingGoalContinuePlaceholder.
  ///
  /// In en, this message translates to:
  /// **'I want to …'**
  String get onboardingGoalContinuePlaceholder;

  /// No description provided for @onboardingGoalContinueWithPhrase.
  ///
  /// In en, this message translates to:
  /// **'I want to {phrase}'**
  String onboardingGoalContinueWithPhrase(Object phrase);

  /// No description provided for @onboardingPaywallHeadlineWithGoal.
  ///
  /// In en, this message translates to:
  /// **'You will {goalPhrase} with GhostPro'**
  String onboardingPaywallHeadlineWithGoal(Object goalPhrase);

  /// No description provided for @onboardingPaywallFeatureInfinityChallenges.
  ///
  /// In en, this message translates to:
  /// **'∞ Challenges'**
  String get onboardingPaywallFeatureInfinityChallenges;

  /// No description provided for @onboardingPaywallFeatureFreeRevivals.
  ///
  /// In en, this message translates to:
  /// **'Free revivals'**
  String get onboardingPaywallFeatureFreeRevivals;

  /// No description provided for @onboardingPaywallFeatureAiApproval.
  ///
  /// In en, this message translates to:
  /// **'AI approval'**
  String get onboardingPaywallFeatureAiApproval;

  /// No description provided for @onboardingPaywallFeatureAiChatbot.
  ///
  /// In en, this message translates to:
  /// **'AI chat-bot'**
  String get onboardingPaywallFeatureAiChatbot;

  /// No description provided for @onboardingPaywallFeatureAppIcon.
  ///
  /// In en, this message translates to:
  /// **'App icon'**
  String get onboardingPaywallFeatureAppIcon;

  /// No description provided for @onboardingPlanFree.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get onboardingPlanFree;

  /// No description provided for @onboardingPlanPro.
  ///
  /// In en, this message translates to:
  /// **'Pro'**
  String get onboardingPlanPro;

  /// No description provided for @onboardingReachGoals.
  ///
  /// In en, this message translates to:
  /// **'I want to reach my goals'**
  String get onboardingReachGoals;

  /// No description provided for @onboardingMaybeLater.
  ///
  /// In en, this message translates to:
  /// **'Maybe later'**
  String get onboardingMaybeLater;

  /// No description provided for @onboardingYourNameHere.
  ///
  /// In en, this message translates to:
  /// **'Your name here'**
  String get onboardingYourNameHere;

  /// No description provided for @onboardingBrandGhosttime.
  ///
  /// In en, this message translates to:
  /// **'Ghosttime'**
  String get onboardingBrandGhosttime;

  /// No description provided for @authNeedAtSymbol.
  ///
  /// In en, this message translates to:
  /// **'Need @.'**
  String get authNeedAtSymbol;

  /// No description provided for @authAlreadyRegistered.
  ///
  /// In en, this message translates to:
  /// **'Already registered.'**
  String get authAlreadyRegistered;

  /// No description provided for @authPasswordRuleMinLength.
  ///
  /// In en, this message translates to:
  /// **'6+ characters'**
  String get authPasswordRuleMinLength;

  /// No description provided for @authPasswordRuleUppercase.
  ///
  /// In en, this message translates to:
  /// **'uppercase'**
  String get authPasswordRuleUppercase;

  /// No description provided for @authPasswordRuleLowercase.
  ///
  /// In en, this message translates to:
  /// **'lowercase'**
  String get authPasswordRuleLowercase;

  /// No description provided for @authPasswordRuleSpecial.
  ///
  /// In en, this message translates to:
  /// **'special char'**
  String get authPasswordRuleSpecial;

  /// No description provided for @authConfirmMustMatch.
  ///
  /// In en, this message translates to:
  /// **'Must match.'**
  String get authConfirmMustMatch;

  /// No description provided for @authErrorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Authentication failed. Please try again.'**
  String get authErrorGeneric;

  /// No description provided for @authErrorFillEmailPassword.
  ///
  /// In en, this message translates to:
  /// **'Fill in email and password.'**
  String get authErrorFillEmailPassword;

  /// No description provided for @authErrorEmailMustContainAt.
  ///
  /// In en, this message translates to:
  /// **'Email must contain @.'**
  String get authErrorEmailMustContainAt;

  /// No description provided for @authErrorInvalidPassword.
  ///
  /// In en, this message translates to:
  /// **'Invalid password.'**
  String get authErrorInvalidPassword;

  /// No description provided for @authErrorPasswordMismatch.
  ///
  /// In en, this message translates to:
  /// **'Password and confirm password do not match.'**
  String get authErrorPasswordMismatch;

  /// No description provided for @authErrorEmailTaken.
  ///
  /// In en, this message translates to:
  /// **'This email is already registered.'**
  String get authErrorEmailTaken;

  /// No description provided for @authTitleLoginOrSignUp.
  ///
  /// In en, this message translates to:
  /// **'Login or sign up to\nstart for free!'**
  String get authTitleLoginOrSignUp;

  /// No description provided for @authFieldEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get authFieldEmail;

  /// No description provided for @authFieldPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get authFieldPassword;

  /// No description provided for @authFieldConfirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm Password'**
  String get authFieldConfirmPassword;

  /// No description provided for @authOrDivider.
  ///
  /// In en, this message translates to:
  /// **'or'**
  String get authOrDivider;

  /// No description provided for @authLogInWithApple.
  ///
  /// In en, this message translates to:
  /// **'Log in with Apple'**
  String get authLogInWithApple;

  /// No description provided for @authPleaseWait.
  ///
  /// In en, this message translates to:
  /// **'Please wait...'**
  String get authPleaseWait;

  /// No description provided for @authCreateAccount.
  ///
  /// In en, this message translates to:
  /// **'Create an Account'**
  String get authCreateAccount;

  /// No description provided for @authTooltipShowPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get authTooltipShowPassword;

  /// No description provided for @authTooltipHidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get authTooltipHidePassword;

  /// No description provided for @authLogInWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Log in with Google'**
  String get authLogInWithGoogle;

  /// No description provided for @walletTopUp.
  ///
  /// In en, this message translates to:
  /// **'Buy aura'**
  String get walletTopUp;

  /// No description provided for @walletNoTransactionsYet.
  ///
  /// In en, this message translates to:
  /// **'Purchases and rewards will appear here.'**
  String get walletNoTransactionsYet;

  /// No description provided for @timeBankHeroHoursLabel.
  ///
  /// In en, this message translates to:
  /// **'AURA'**
  String get timeBankHeroHoursLabel;

  /// No description provided for @timeBankHeroMinutesLabel.
  ///
  /// In en, this message translates to:
  /// **''**
  String get timeBankHeroMinutesLabel;

  /// No description provided for @timeBankSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Complete challenges to earn aura. Spend it on challenge actions and cosmetic upgrades.'**
  String get timeBankSubtitle;

  /// No description provided for @timeBuyRealMoneySection.
  ///
  /// In en, this message translates to:
  /// **'Buy aura with money'**
  String get timeBuyRealMoneySection;

  /// No description provided for @timePackSmallTitle.
  ///
  /// In en, this message translates to:
  /// **'100 aura'**
  String get timePackSmallTitle;

  /// No description provided for @timePackSmallPrice.
  ///
  /// In en, this message translates to:
  /// **'\$0.99'**
  String get timePackSmallPrice;

  /// No description provided for @timePackMediumTitle.
  ///
  /// In en, this message translates to:
  /// **'500 aura'**
  String get timePackMediumTitle;

  /// No description provided for @timePackMediumPrice.
  ///
  /// In en, this message translates to:
  /// **'\$4.99'**
  String get timePackMediumPrice;

  /// No description provided for @timePackLargeTitle.
  ///
  /// In en, this message translates to:
  /// **'1000 aura'**
  String get timePackLargeTitle;

  /// No description provided for @timePackLargePrice.
  ///
  /// In en, this message translates to:
  /// **'\$19.99'**
  String get timePackLargePrice;

  /// No description provided for @timePackGrantMinutes.
  ///
  /// In en, this message translates to:
  /// **'+{minutes} aura'**
  String timePackGrantMinutes(int minutes);

  /// No description provided for @cosmeticShopTitle.
  ///
  /// In en, this message translates to:
  /// **'Looks shop'**
  String get cosmeticShopTitle;

  /// No description provided for @cosmeticItemFrameGoldTitle.
  ///
  /// In en, this message translates to:
  /// **'Gold frame'**
  String get cosmeticItemFrameGoldTitle;

  /// No description provided for @cosmeticItemFrameGoldSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Premium ring around your avatar.'**
  String get cosmeticItemFrameGoldSubtitle;

  /// No description provided for @cosmeticItemFrameNeonTitle.
  ///
  /// In en, this message translates to:
  /// **'Neon ring'**
  String get cosmeticItemFrameNeonTitle;

  /// No description provided for @cosmeticItemFrameNeonSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Pulse glow on your profile photo.'**
  String get cosmeticItemFrameNeonSubtitle;

  /// No description provided for @cosmeticItemGifAvatarTitle.
  ///
  /// In en, this message translates to:
  /// **'GIF avatar pack'**
  String get cosmeticItemGifAvatarTitle;

  /// No description provided for @cosmeticItemGifAvatarSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Animated loops for your profile.'**
  String get cosmeticItemGifAvatarSubtitle;

  /// No description provided for @cosmeticItemAuraTitle.
  ///
  /// In en, this message translates to:
  /// **'Aura glow'**
  String get cosmeticItemAuraTitle;

  /// No description provided for @cosmeticItemAuraSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Soft halo behind your avatar.'**
  String get cosmeticItemAuraSubtitle;

  /// No description provided for @cosmeticPriceMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} aura'**
  String cosmeticPriceMinutes(int minutes);

  /// No description provided for @cosmeticOwned.
  ///
  /// In en, this message translates to:
  /// **'Owned'**
  String get cosmeticOwned;

  /// No description provided for @cosmeticEquip.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get cosmeticEquip;

  /// No description provided for @challengeDetailStakeLabel.
  ///
  /// In en, this message translates to:
  /// **'Aura stake'**
  String get challengeDetailStakeLabel;

  /// No description provided for @challengeStakeMinutesWord.
  ///
  /// In en, this message translates to:
  /// **'aura'**
  String get challengeStakeMinutesWord;

  /// No description provided for @notificationsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No notifications'**
  String get notificationsEmpty;

  /// No description provided for @calendarLegendLess.
  ///
  /// In en, this message translates to:
  /// **'Less'**
  String get calendarLegendLess;

  /// No description provided for @calendarLegendMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get calendarLegendMore;

  /// No description provided for @calendarNoActiveDeadlinesOnDate.
  ///
  /// In en, this message translates to:
  /// **'No active deadlines on this date'**
  String get calendarNoActiveDeadlinesOnDate;

  /// No description provided for @calendarActiveOnDate.
  ///
  /// In en, this message translates to:
  /// **'Active on {date}'**
  String calendarActiveOnDate(Object date);

  /// No description provided for @calendarStartLabel.
  ///
  /// In en, this message translates to:
  /// **'Start:'**
  String get calendarStartLabel;

  /// No description provided for @calendarEndLabel.
  ///
  /// In en, this message translates to:
  /// **'End:'**
  String get calendarEndLabel;

  /// No description provided for @homeNavCategories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get homeNavCategories;

  /// No description provided for @homeNavAllChallenges.
  ///
  /// In en, this message translates to:
  /// **'All Challenges'**
  String get homeNavAllChallenges;

  /// No description provided for @categoryTitleFitness.
  ///
  /// In en, this message translates to:
  /// **'Sport & body'**
  String get categoryTitleFitness;

  /// No description provided for @categoryTitleStudy.
  ///
  /// In en, this message translates to:
  /// **'Study & mind'**
  String get categoryTitleStudy;

  /// No description provided for @categoryTitleHabits.
  ///
  /// In en, this message translates to:
  /// **'Habits & routine'**
  String get categoryTitleHabits;

  /// No description provided for @categoryTitleFood.
  ///
  /// In en, this message translates to:
  /// **'Food & wellness'**
  String get categoryTitleFood;

  /// No description provided for @categoryTitleSocial.
  ///
  /// In en, this message translates to:
  /// **'Social & money'**
  String get categoryTitleSocial;

  /// No description provided for @categoryTitleCreative.
  ///
  /// In en, this message translates to:
  /// **'Creative & fun'**
  String get categoryTitleCreative;

  /// No description provided for @categoryShortFitness.
  ///
  /// In en, this message translates to:
  /// **'Sport'**
  String get categoryShortFitness;

  /// No description provided for @categoryShortStudy.
  ///
  /// In en, this message translates to:
  /// **'Study'**
  String get categoryShortStudy;

  /// No description provided for @categoryShortHabits.
  ///
  /// In en, this message translates to:
  /// **'Habits'**
  String get categoryShortHabits;

  /// No description provided for @categoryShortFood.
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get categoryShortFood;

  /// No description provided for @categoryShortSocial.
  ///
  /// In en, this message translates to:
  /// **'Social'**
  String get categoryShortSocial;

  /// No description provided for @categoryShortCreative.
  ///
  /// In en, this message translates to:
  /// **'Creative'**
  String get categoryShortCreative;

  /// No description provided for @categoryChallengeCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 challenge} other{{count} challenges}}'**
  String categoryChallengeCount(num count);

  /// No description provided for @notifTitleCompleted.
  ///
  /// In en, this message translates to:
  /// **'Challenge completed'**
  String get notifTitleCompleted;

  /// No description provided for @notifTitleFriendRequest.
  ///
  /// In en, this message translates to:
  /// **'New friend request'**
  String get notifTitleFriendRequest;

  /// No description provided for @notifTitleReminder.
  ///
  /// In en, this message translates to:
  /// **'Challenge reminder'**
  String get notifTitleReminder;

  /// No description provided for @notifTitleWon.
  ///
  /// In en, this message translates to:
  /// **'Challenge won'**
  String get notifTitleWon;

  /// No description provided for @notifTitleAccepted.
  ///
  /// In en, this message translates to:
  /// **'Challenge accepted'**
  String get notifTitleAccepted;

  /// No description provided for @notifTitleChallengedBy.
  ///
  /// In en, this message translates to:
  /// **'{nick} challenged you'**
  String notifTitleChallengedBy(Object nick);

  /// No description provided for @notifTitleFailed.
  ///
  /// In en, this message translates to:
  /// **'Challenge failed!'**
  String get notifTitleFailed;

  /// No description provided for @notifTitleGeneric.
  ///
  /// In en, this message translates to:
  /// **'Notification'**
  String get notifTitleGeneric;

  /// No description provided for @notifDescWon.
  ///
  /// In en, this message translates to:
  /// **'{nick} failed «{challenge}»'**
  String notifDescWon(Object nick, Object challenge);

  /// No description provided for @notifDescAccepted.
  ///
  /// In en, this message translates to:
  /// **'{nick} accepted challenge «{challenge}»'**
  String notifDescAccepted(Object nick, Object challenge);

  /// No description provided for @demoNotifCompleted.
  ///
  /// In en, this message translates to:
  /// **'You successfully completed \"Get 5.5 GPA\"'**
  String get demoNotifCompleted;

  /// No description provided for @demoNotifFriendRequest.
  ///
  /// In en, this message translates to:
  /// **'DarkNinja wants to be your friend'**
  String get demoNotifFriendRequest;

  /// No description provided for @demoNotifReminder.
  ///
  /// In en, this message translates to:
  /// **'Your challenge \"Study 10 hours\" ends in 2 days'**
  String get demoNotifReminder;

  /// No description provided for @demoNotifWonNick.
  ///
  /// In en, this message translates to:
  /// **'StudyPro'**
  String get demoNotifWonNick;

  /// No description provided for @demoNotifWonChallenge.
  ///
  /// In en, this message translates to:
  /// **'Read 3 books this month'**
  String get demoNotifWonChallenge;

  /// No description provided for @demoNotifAcceptedNick.
  ///
  /// In en, this message translates to:
  /// **'StudyPro'**
  String get demoNotifAcceptedNick;

  /// No description provided for @demoNotifAcceptedChallenge.
  ///
  /// In en, this message translates to:
  /// **'No junk food for a week'**
  String get demoNotifAcceptedChallenge;

  /// No description provided for @demoNotifChallengedNick.
  ///
  /// In en, this message translates to:
  /// **'ChampX'**
  String get demoNotifChallengedNick;

  /// No description provided for @demoNotifChallengedMsg.
  ///
  /// In en, this message translates to:
  /// **'\"Who sleeps less before exams\" — 30 aura at stake'**
  String get demoNotifChallengedMsg;

  /// No description provided for @demoNotifFailed.
  ///
  /// In en, this message translates to:
  /// **'You lost \"Wake up at 6am\" — 15 aura deducted'**
  String get demoNotifFailed;

  /// No description provided for @demoNotifMessageNick.
  ///
  /// In en, this message translates to:
  /// **'GhostHunter'**
  String get demoNotifMessageNick;

  /// No description provided for @demoNotifMessageMsg.
  ///
  /// In en, this message translates to:
  /// **'Hey, ready for the next challenge?'**
  String get demoNotifMessageMsg;

  /// No description provided for @usageLimitChatExceeded.
  ///
  /// In en, this message translates to:
  /// **'Daily AI chat limit reached ({used}/{limit}). Get GhostPro for unlimited messages.'**
  String usageLimitChatExceeded(int used, int limit);

  /// No description provided for @usageLimitChallengeExceeded.
  ///
  /// In en, this message translates to:
  /// **'Daily challenge limit reached ({used}/{limit}). Get GhostPro for unlimited challenges.'**
  String usageLimitChallengeExceeded(int used, int limit);

  /// No description provided for @usageLimitAiApprovalExceeded.
  ///
  /// In en, this message translates to:
  /// **'Daily BrAIn approval limit reached ({used}/{limit}). Get GhostPro or use friend approval.'**
  String usageLimitAiApprovalExceeded(int used, int limit);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
        'ar',
        'bn',
        'de',
        'en',
        'es',
        'fr',
        'hi',
        'it',
        'ja',
        'ka',
        'ko',
        'nl',
        'pl',
        'pt',
        'ru',
        'th',
        'tr',
        'vi',
        'zh'
      ].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'bn':
      return AppLocalizationsBn();
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'fr':
      return AppLocalizationsFr();
    case 'hi':
      return AppLocalizationsHi();
    case 'it':
      return AppLocalizationsIt();
    case 'ja':
      return AppLocalizationsJa();
    case 'ka':
      return AppLocalizationsKa();
    case 'ko':
      return AppLocalizationsKo();
    case 'nl':
      return AppLocalizationsNl();
    case 'pl':
      return AppLocalizationsPl();
    case 'pt':
      return AppLocalizationsPt();
    case 'ru':
      return AppLocalizationsRu();
    case 'th':
      return AppLocalizationsTh();
    case 'tr':
      return AppLocalizationsTr();
    case 'vi':
      return AppLocalizationsVi();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
