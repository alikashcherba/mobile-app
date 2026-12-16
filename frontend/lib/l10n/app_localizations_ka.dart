// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Georgian (`ka`).
class AppLocalizationsKa extends AppLocalizations {
  AppLocalizationsKa([String locale = 'ka']) : super(locale);

  @override
  String get profileStatRating => 'რეიტინგი';

  @override
  String get profileStatChallenges => 'ჩელენჯები';

  @override
  String get profileStatSuccessRate => 'წარმატების მაჩვენებელი';

  @override
  String get profileStatSouls => 'სულები';

  @override
  String get vibrationOn => 'ვიბრაცია ჩართულია';

  @override
  String get vibrationOff => 'ვიბრაცია გამორთულია';

  @override
  String get menuHelpSupport => 'დახმარება და მხარდაჭერა';

  @override
  String get menuPrivacyPolicy => 'კონფიდენციალურობის პოლიტიკა';

  @override
  String get menuLogout => 'გასვლა';

  @override
  String get snackLogoutError => 'გასვლა ვერ მოხერხდა. სცადეთ თავიდან.';

  @override
  String get editProfile => 'პროფილის რედაქტირება';

  @override
  String get primaryColor => 'ძირითადი ფერი';

  @override
  String get themeLight => 'ნათელი';

  @override
  String get themeDark => 'მუქი';

  @override
  String get themeSystem => 'სისტემური';

  @override
  String get languageTitle => 'ენა';

  @override
  String get languageSubtitleSystem => 'ტელეფონის ნაგულისხმევი';

  @override
  String get languageSheetTitle => 'აირჩიეთ ენა';

  @override
  String get languageOptionSystem => 'ტელეფონის ენის გამოყენება';

  @override
  String get navCreateChallenge => 'ჩელენჯის შექმნა';

  @override
  String get chatAttachGhostLabel => 'can i get a peek?';

  @override
  String get chatAttachTakePhoto => 'take a photo';

  @override
  String get chatAttachAddFiles => 'add photos & files';

  @override
  String get chatAttachShareLocation => 'share location';

  @override
  String get chatAttachWhatCanIDo => 'what can i do?';

  @override
  String get chatHintTypeMessage => 'Type your message...';

  @override
  String get botChatQuickCreateChallenge => 'Create challenge';

  @override
  String get botChatQuickHowItWorks => 'How it works';

  @override
  String get botChatQuickChallengeFriend => 'Challenge a friend';

  @override
  String get botChatQuickWallet => 'Aura vault';

  @override
  String get botChatQuickAskAnything => 'Ask anything';

  @override
  String get botChatQuickJustChat => 'Just chat';

  @override
  String get profileTitle => 'პროფილი';

  @override
  String get walletTitle => 'დროის ბანკი';

  @override
  String get notificationsTitle => 'შეტყობინებები';

  @override
  String get friendsTitle => 'შენი მეგობრები';

  @override
  String get noFriends => 'მეგობრები არ არის';

  @override
  String get addSome => 'დაამატე!';

  @override
  String get noResults => 'შედეგები არ არის';

  @override
  String get friendFallback => 'Friend';

  @override
  String get friendFallbackLower => 'friend';

  @override
  String get noMatches => 'No matches';

  @override
  String get sortByMessages => 'By messages';

  @override
  String get sortByRating => 'By rating';

  @override
  String get sortByAlphabet => 'By alphabet';

  @override
  String get createIChallenge => 'I challenge';

  @override
  String get createChallengeTitle => 'Create challenge';

  @override
  String get createChooseFriendsApprove =>
      'Choose friends to approve your proof';

  @override
  String get createVerdictDisclaimer =>
      'After a verdict is delivered, it cannot be contested. Choose friends you trust, and choose them wisely.';

  @override
  String get createMyself => 'myself';

  @override
  String get ratingTitle => 'Rating';

  @override
  String get noRatingData => 'No rating data';

  @override
  String get challengesCompletedSuffix => 'challenges completed';

  @override
  String get sortByScore => 'By score';

  @override
  String get sortMyPlace => 'My place';

  @override
  String get deadlinesCalendarTitle => 'Deadlines Calendar';

  @override
  String get noDeadlines => 'No Challenges';

  @override
  String get createOne => 'create one!';

  @override
  String get archiveTitle => 'Archive';

  @override
  String get noArchivedChallenges => 'No archived challenges';

  @override
  String get nothingInThisCategory => 'Nothing in this category';

  @override
  String get archiveSucceeded => 'Succeeded';

  @override
  String get archiveFailed => 'Failed';

  @override
  String get recurringLabel => 'Recurring';

  @override
  String get oneTimeLabel => 'One time';

  @override
  String chatBrianAutoReply(Object ghostName) {
    return 'I\'m $ghostName. What do you need?';
  }

  @override
  String chatGreetingTitle(Object ghostName) {
    return 'Hi, I am $ghostName!';
  }

  @override
  String chatGreetingSubtitle(Object nickname) {
    return 'How can I help you, $nickname?';
  }

  @override
  String get chatBulletCreateChallenge => 'create a specific challenge';

  @override
  String get chatBulletChallengeFriend => 'challenge a friend';

  @override
  String get chatBulletAskAnything => 'anything about me or this app';

  @override
  String get chatBulletJustChat => 'just chat with me';

  @override
  String get chatFaqTitle => 'Frequently asked questions:';

  @override
  String get chatFaqWithdrawQuestion =>
      'Is it possible to withdraw money\\n from the app?';

  @override
  String get chatFaqNoAnswer => '• NO';

  @override
  String get chatFaqRealDeadQuestion => 'Is this a real dead person?';

  @override
  String get chatHowToUseTitle => 'How to use this chat:';

  @override
  String get chatHowToUseAction => 'attach or type then send!';

  @override
  String get createTo => 'to';

  @override
  String get createHintAction => 'action';

  @override
  String get createIconLabel => 'icon';

  @override
  String get createOneTimeShort => 'one time';

  @override
  String get createAllDayShort => 'all day';

  @override
  String get createEveryLabel => 'every';

  @override
  String get createAtLabel => 'at';

  @override
  String get createTillLabel => 'till';

  @override
  String get createHintTime => 'time';

  @override
  String get createHintEndDate => 'end date';

  @override
  String get createStakeIfFail => 'If I fail, I will lose';

  @override
  String get createHintStakeAmount => 'aura';

  @override
  String get createProofIntro => 'to prove it I will';

  @override
  String get createVerificationBy => 'verification is handled by';

  @override
  String get createApproverFriends => 'friends';

  @override
  String get createBrainApproverTypewriter =>
      'I\'ll check that you met the challenge terms. If I\'m wrong, you can always dispute my decision.';

  @override
  String get createEveryOptionDay => 'day';

  @override
  String get createEveryOptionMonday => 'monday';

  @override
  String get createEveryOptionTuesday => 'tuesday';

  @override
  String get createEveryOptionWednesday => 'wednesday';

  @override
  String get createEveryOptionThursday => 'thursday';

  @override
  String get createEveryOptionFriday => 'friday';

  @override
  String get createEveryOptionSaturday => 'saturday';

  @override
  String get createEveryOptionSunday => 'sunday';

  @override
  String get createEveryOptionWeek => 'week';

  @override
  String get createEveryOptionMonth => 'month';

  @override
  String get createEveryOptionYear => 'year';

  @override
  String get proofOptionTakePhoto => 'take a photo';

  @override
  String get proofOptionTakeScreenshot => 'take a screenshot';

  @override
  String get proofOptionRecordVideo => 'record a video';

  @override
  String get proofOptionCheckInLocation => 'check in at location';

  @override
  String get proofOptionShareScreenTime => 'share screen time';

  @override
  String get proofOptionStepCount => 'step count';

  @override
  String get proofOptionTapToConfirm => 'tap to confirm';

  @override
  String get proofOptionVoiceNote => 'voice note';

  @override
  String get searchHint => 'ძებნა...';

  @override
  String get searchChallenges => 'ჩელენჯების ძებნა...';

  @override
  String get searchFriends => 'მეგობრების ძებნა...';

  @override
  String get searchRating => 'რეიტინგის ძებნა...';

  @override
  String get challengeDetailCancelTitle => 'Cancel challenge?';

  @override
  String get challengeDetailCancelBody => 'You won\'t get this aura back.';

  @override
  String get challengeDetailKeep => 'Keep';

  @override
  String get challengeDetailCancelAction => 'Cancel challenge';

  @override
  String get challengeFallbackTitle => 'Challenge';

  @override
  String get onboardingDontWasteYourTimeUse => 'Don\'t waste your life, use';

  @override
  String get onboardingGetStarted => 'დაწყება';

  @override
  String get onboardingAlreadyHaveAccount => 'უკვე მაქვს ანგარიში';

  @override
  String get onboardingGoalOutcomeWasteLess => 'waste less time';

  @override
  String get onboardingGoalOutcomeProductive => 'be more productive';

  @override
  String get onboardingGoalOutcomeScreenTime => 'decrease my screen time';

  @override
  String get onboardingGoalChoiceWasteLess => 'Waste less time';

  @override
  String get onboardingGoalChoiceProductive => 'Be more productive';

  @override
  String get onboardingGoalChoiceScreenTime => 'Decrease my screen time';

  @override
  String get onboardingHowCanICallYou => 'How can I call you?';

  @override
  String get onboardingNicknameHint => 'Nickname';

  @override
  String get onboardingTagHint => 'tag';

  @override
  String get onboardingCallMeEllipsis => 'You can call me …';

  @override
  String onboardingCallMeWithName(Object name) {
    return 'You can call me $name';
  }

  @override
  String get onboardingGhostAssistantIntro =>
      'Meet your personal ghost assistant. Name it!';

  @override
  String get onboardingGhostNameHint => 'Ghost';

  @override
  String get onboardingGhostNameContinue => 'Continue';

  @override
  String get onboardingSetGoalTitle => 'Set your goal!';

  @override
  String get onboardingGoalContinuePlaceholder => 'I want to …';

  @override
  String onboardingGoalContinueWithPhrase(Object phrase) {
    return 'I want to $phrase';
  }

  @override
  String onboardingPaywallHeadlineWithGoal(Object goalPhrase) {
    return 'You will $goalPhrase with GhostPro';
  }

  @override
  String get onboardingPaywallFeatureInfinityChallenges => '∞ Challenges';

  @override
  String get onboardingPaywallFeatureFreeRevivals => 'Free revivals';

  @override
  String get onboardingPaywallFeatureAiApproval => 'AI approval';

  @override
  String get onboardingPaywallFeatureAiChatbot => 'AI chat-bot';

  @override
  String get onboardingPaywallFeatureAppIcon => 'App icon';

  @override
  String get onboardingPlanFree => 'Free';

  @override
  String get onboardingPlanPro => 'Pro';

  @override
  String get onboardingReachGoals => 'I want to reach my goals';

  @override
  String get onboardingMaybeLater => 'Maybe later';

  @override
  String get onboardingYourNameHere => 'Your name here';

  @override
  String get onboardingBrandGhosttime => 'Ghosttime';

  @override
  String get authNeedAtSymbol => 'Need @.';

  @override
  String get authAlreadyRegistered => 'Already registered.';

  @override
  String get authPasswordRuleMinLength => '6+ characters';

  @override
  String get authPasswordRuleUppercase => 'uppercase';

  @override
  String get authPasswordRuleLowercase => 'lowercase';

  @override
  String get authPasswordRuleSpecial => 'special char';

  @override
  String get authConfirmMustMatch => 'Must match.';

  @override
  String get authErrorGeneric => 'Authentication failed. Please try again.';

  @override
  String get authErrorFillEmailPassword => 'Fill in email and password.';

  @override
  String get authErrorEmailMustContainAt => 'Email must contain @.';

  @override
  String get authErrorInvalidPassword => 'Invalid password.';

  @override
  String get authErrorPasswordMismatch =>
      'Password and confirm password do not match.';

  @override
  String get authErrorEmailTaken => 'This email is already registered.';

  @override
  String get authTitleLoginOrSignUp => 'Login or sign up to\nstart for free!';

  @override
  String get authFieldEmail => 'ელფოსტა';

  @override
  String get authFieldPassword => 'პაროლი';

  @override
  String get authFieldConfirmPassword => 'დაადასტურე პაროლი';

  @override
  String get authOrDivider => 'or';

  @override
  String get authLogInWithApple => 'Log in with Apple';

  @override
  String get authPleaseWait => 'Please wait...';

  @override
  String get authCreateAccount => 'ანგარიშის შექმნა';

  @override
  String get authTooltipShowPassword => 'Show password';

  @override
  String get authTooltipHidePassword => 'Hide password';

  @override
  String get authLogInWithGoogle => 'Google-ით შესვლა';

  @override
  String get walletTopUp => 'Buy aura';

  @override
  String get walletNoTransactionsYet =>
      'Purchases and rewards will appear here.';

  @override
  String get timeBankHeroHoursLabel => 'AURA';

  @override
  String get timeBankHeroMinutesLabel => '';

  @override
  String get timeBankSubtitle =>
      'Complete challenges to earn aura. Spend it on challenge actions and cosmetic upgrades.';

  @override
  String get timeBuyRealMoneySection => 'Buy aura with money';

  @override
  String get timePackSmallTitle => '100 aura';

  @override
  String get timePackSmallPrice => '\$0.99';

  @override
  String get timePackMediumTitle => '500 aura';

  @override
  String get timePackMediumPrice => '\$4.99';

  @override
  String get timePackLargeTitle => '1000 aura';

  @override
  String get timePackLargePrice => '\$19.99';

  @override
  String timePackGrantMinutes(int minutes) {
    return '+$minutes aura';
  }

  @override
  String get cosmeticShopTitle => 'Looks shop';

  @override
  String get cosmeticItemFrameGoldTitle => 'Gold frame';

  @override
  String get cosmeticItemFrameGoldSubtitle =>
      'Premium ring around your avatar.';

  @override
  String get cosmeticItemFrameNeonTitle => 'Neon ring';

  @override
  String get cosmeticItemFrameNeonSubtitle =>
      'Pulse glow on your profile photo.';

  @override
  String get cosmeticItemGifAvatarTitle => 'GIF avatar pack';

  @override
  String get cosmeticItemGifAvatarSubtitle =>
      'Animated loops for your profile.';

  @override
  String get cosmeticItemAuraTitle => 'Aura glow';

  @override
  String get cosmeticItemAuraSubtitle => 'Soft halo behind your avatar.';

  @override
  String cosmeticPriceMinutes(int minutes) {
    return '$minutes aura';
  }

  @override
  String get cosmeticOwned => 'Owned';

  @override
  String get cosmeticEquip => 'Preview';

  @override
  String get challengeDetailStakeLabel => 'Aura stake';

  @override
  String get challengeStakeMinutesWord => 'aura';

  @override
  String get notificationsEmpty => 'No notifications';

  @override
  String get calendarLegendLess => 'Less';

  @override
  String get calendarLegendMore => 'More';

  @override
  String get calendarNoActiveDeadlinesOnDate =>
      'No active deadlines on this date';

  @override
  String calendarActiveOnDate(Object date) {
    return 'Active on $date';
  }

  @override
  String get calendarStartLabel => 'Start:';

  @override
  String get calendarEndLabel => 'End:';

  @override
  String get homeNavCategories => 'კატეგორიები';

  @override
  String get homeNavAllChallenges => 'ყველა ჩელენჯი';

  @override
  String get categoryTitleFitness => 'Sport & body';

  @override
  String get categoryTitleStudy => 'Study & mind';

  @override
  String get categoryTitleHabits => 'Habits & routine';

  @override
  String get categoryTitleFood => 'Food & wellness';

  @override
  String get categoryTitleSocial => 'Social & money';

  @override
  String get categoryTitleCreative => 'Creative & fun';

  @override
  String get categoryShortFitness => 'Sport';

  @override
  String get categoryShortStudy => 'Study';

  @override
  String get categoryShortHabits => 'Habits';

  @override
  String get categoryShortFood => 'Food';

  @override
  String get categoryShortSocial => 'Social';

  @override
  String get categoryShortCreative => 'Creative';

  @override
  String categoryChallengeCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count challenges',
      one: '1 challenge',
    );
    return '$_temp0';
  }

  @override
  String get notifTitleCompleted => 'Challenge completed';

  @override
  String get notifTitleFriendRequest => 'New friend request';

  @override
  String get notifTitleReminder => 'Challenge reminder';

  @override
  String get notifTitleWon => 'Challenge won';

  @override
  String get notifTitleAccepted => 'Challenge accepted';

  @override
  String notifTitleChallengedBy(Object nick) {
    return '$nick challenged you';
  }

  @override
  String get notifTitleFailed => 'Challenge failed!';

  @override
  String get notifTitleGeneric => 'Notification';

  @override
  String notifDescWon(Object nick, Object challenge) {
    return '$nick failed «$challenge»';
  }

  @override
  String notifDescAccepted(Object nick, Object challenge) {
    return '$nick accepted challenge «$challenge»';
  }

  @override
  String get demoNotifCompleted => 'You successfully completed \"Get 5.5 GPA\"';

  @override
  String get demoNotifFriendRequest => 'DarkNinja wants to be your friend';

  @override
  String get demoNotifReminder =>
      'Your challenge \"Study 10 hours\" ends in 2 days';

  @override
  String get demoNotifWonNick => 'StudyPro';

  @override
  String get demoNotifWonChallenge => 'Read 3 books this month';

  @override
  String get demoNotifAcceptedNick => 'StudyPro';

  @override
  String get demoNotifAcceptedChallenge => 'No junk food for a week';

  @override
  String get demoNotifChallengedNick => 'ChampX';

  @override
  String get demoNotifChallengedMsg =>
      '\"Who sleeps less before exams\" — 30 aura at stake';

  @override
  String get demoNotifFailed =>
      'You lost \"Wake up at 6am\" — 15 aura deducted';

  @override
  String get demoNotifMessageNick => 'GhostHunter';

  @override
  String get demoNotifMessageMsg => 'Hey, ready for the next challenge?';

  @override
  String usageLimitChatExceeded(int used, int limit) {
    return 'Daily AI chat limit reached ($used/$limit). Get GhostPro for unlimited messages.';
  }

  @override
  String usageLimitChallengeExceeded(int used, int limit) {
    return 'Daily challenge limit reached ($used/$limit). Get GhostPro for unlimited challenges.';
  }

  @override
  String usageLimitAiApprovalExceeded(int used, int limit) {
    return 'Daily BrAIn approval limit reached ($used/$limit). Get GhostPro or use friend approval.';
  }
}
