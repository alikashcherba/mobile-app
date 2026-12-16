// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get profileStatRating => 'التقييم';

  @override
  String get profileStatChallenges => 'التحديات';

  @override
  String get profileStatSuccessRate => 'معدل النجاح';

  @override
  String get profileStatSouls => 'أرواح';

  @override
  String get vibrationOn => 'الاهتزاز مفعّل';

  @override
  String get vibrationOff => 'الاهتزاز متوقف';

  @override
  String get menuHelpSupport => 'المساعدة والدعم';

  @override
  String get menuPrivacyPolicy => 'سياسة الخصوصية';

  @override
  String get menuLogout => 'تسجيل الخروج';

  @override
  String get snackLogoutError => 'تعذر تسجيل الخروج. حاول مرة أخرى.';

  @override
  String get editProfile => 'تعديل الملف الشخصي';

  @override
  String get primaryColor => 'اللون الأساسي';

  @override
  String get themeLight => 'فاتح';

  @override
  String get themeDark => 'داكن';

  @override
  String get themeSystem => 'النظام';

  @override
  String get languageTitle => 'اللغة';

  @override
  String get languageSubtitleSystem => 'حسب الهاتف';

  @override
  String get languageSheetTitle => 'اختر اللغة';

  @override
  String get languageOptionSystem => 'استخدام لغة الهاتف';

  @override
  String get navCreateChallenge => 'خلق التحدي';

  @override
  String get chatAttachGhostLabel => 'هل يمكنني الحصول على نظرة خاطفة؟';

  @override
  String get chatAttachTakePhoto => 'التقاط صورة';

  @override
  String get chatAttachAddFiles => 'إضافة الصور والملفات';

  @override
  String get chatAttachShareLocation => 'مشاركة الموقع';

  @override
  String get chatAttachWhatCanIDo => 'ماذا يمكنني أن أفعل؟';

  @override
  String get chatHintTypeMessage => 'اكتب رسالتك...';

  @override
  String get botChatQuickCreateChallenge => 'إنشاء تحدي';

  @override
  String get botChatQuickHowItWorks => 'كيف يعمل';

  @override
  String get botChatQuickChallengeFriend => 'تحدي صديق';

  @override
  String get botChatQuickWallet => 'المحفظة';

  @override
  String get botChatQuickAskAnything => 'اسأل عن أي شيء';

  @override
  String get botChatQuickJustChat => 'دردشة فقط';

  @override
  String get profileTitle => 'حساب تعريفي';

  @override
  String get walletTitle => 'محفظة';

  @override
  String get notificationsTitle => 'إشعارات';

  @override
  String get friendsTitle => 'أصدقائك';

  @override
  String get noFriends => 'لا أصدقاء';

  @override
  String get addSome => 'أضف بعض!';

  @override
  String get noResults => 'لا توجد نتائج';

  @override
  String get friendFallback => 'صديق';

  @override
  String get friendFallbackLower => 'صديق';

  @override
  String get noMatches => 'لا توجد مباريات';

  @override
  String get sortByMessages => 'عن طريق الرسائل';

  @override
  String get sortByRating => 'حسب التصنيف';

  @override
  String get sortByAlphabet => 'حسب الأبجدية';

  @override
  String get createIChallenge => 'أنا أتحدى';

  @override
  String get createChallengeTitle => 'خلق التحدي';

  @override
  String get createChooseFriendsApprove => 'اختر أصدقاء للموافقة على إثباتك';

  @override
  String get createVerdictDisclaimer =>
      'وبعد صدور الحكم لا يجوز الطعن فيه. اختر الأصدقاء الذين تثق بهم، واخترهم بحكمة.';

  @override
  String get createMyself => 'نفسي';

  @override
  String get ratingTitle => 'تصنيف';

  @override
  String get noRatingData => 'لا توجد بيانات التصنيف';

  @override
  String get challengesCompletedSuffix => 'اكتملت التحديات';

  @override
  String get sortByScore => 'بالنتيجة';

  @override
  String get sortMyPlace => 'مكاني';

  @override
  String get deadlinesCalendarTitle => 'تقويم المواعيد النهائية';

  @override
  String get noDeadlines => 'لا توجد تحديات';

  @override
  String get createOne => 'إنشاء واحدة!';

  @override
  String get archiveTitle => 'أرشيف';

  @override
  String get noArchivedChallenges => 'لا توجد تحديات مؤرشفة';

  @override
  String get nothingInThisCategory => 'لا شيء في هذه الفئة';

  @override
  String get archiveSucceeded => 'نجحت';

  @override
  String get archiveFailed => 'فشل';

  @override
  String get recurringLabel => 'يتكرر';

  @override
  String get oneTimeLabel => 'مرة واحدة';

  @override
  String chatBrianAutoReply(Object ghostName) {
    return 'أنا $ghostName! سأساعدك في ذلك. 👻';
  }

  @override
  String chatGreetingTitle(Object ghostName) {
    return 'مرحبًا، أنا $ghostName!';
  }

  @override
  String chatGreetingSubtitle(Object nickname) {
    return 'كيف يمكنني مساعدتك يا $nickname؟';
  }

  @override
  String get chatBulletCreateChallenge => 'إنشاء تحدي معين';

  @override
  String get chatBulletChallengeFriend => 'تحدي صديق';

  @override
  String get chatBulletAskAnything => 'أي شيء عني أو عن هذا التطبيق';

  @override
  String get chatBulletJustChat => 'مجرد الدردشة معي';

  @override
  String get chatFaqTitle => 'الأسئلة المتداولة:';

  @override
  String get chatFaqWithdrawQuestion =>
      'هل من الممكن سحب الأموال\\n من التطبيق؟';

  @override
  String get chatFaqNoAnswer => '• لا';

  @override
  String get chatFaqRealDeadQuestion => 'هل هذا شخص ميت حقيقي؟';

  @override
  String get chatHowToUseTitle => 'كيفية استخدام هذه الدردشة:';

  @override
  String get chatHowToUseAction => 'أرفق أو اكتب ثم أرسل!';

  @override
  String get createTo => 'ل';

  @override
  String get createHintAction => 'فعل';

  @override
  String get createIconLabel => 'رمز';

  @override
  String get createOneTimeShort => 'مرة واحدة';

  @override
  String get createAllDayShort => 'طوال اليوم';

  @override
  String get createEveryLabel => 'كل';

  @override
  String get createAtLabel => 'في';

  @override
  String get createTillLabel => 'حتى';

  @override
  String get createHintTime => 'وقت';

  @override
  String get createHintEndDate => 'تاريخ الانتهاء';

  @override
  String get createStakeIfFail => 'إذا فشلت، فسوف أخسر';

  @override
  String get createHintStakeAmount => 'مبلغ الحصة';

  @override
  String get createProofIntro => 'لإثبات ذلك سأفعل';

  @override
  String get createVerificationBy => 'يتم التعامل مع التحقق من قبل';

  @override
  String get createApproverFriends => 'أصدقاء';

  @override
  String get createBrainApproverTypewriter =>
      'سوف أتأكد من أنك استوفيت شروط التحدي. إذا كنت مخطئًا، يمكنك دائمًا الاعتراض على قراري.';

  @override
  String get createEveryOptionDay => 'يوم';

  @override
  String get createEveryOptionMonday => 'الاثنين';

  @override
  String get createEveryOptionTuesday => 'يوم الثلاثاء';

  @override
  String get createEveryOptionWednesday => 'الأربعاء';

  @override
  String get createEveryOptionThursday => 'يوم الخميس';

  @override
  String get createEveryOptionFriday => 'جمعة';

  @override
  String get createEveryOptionSaturday => 'السبت';

  @override
  String get createEveryOptionSunday => 'الأحد';

  @override
  String get createEveryOptionWeek => 'أسبوع';

  @override
  String get createEveryOptionMonth => 'شهر';

  @override
  String get createEveryOptionYear => 'سنة';

  @override
  String get proofOptionTakePhoto => 'التقاط صورة';

  @override
  String get proofOptionTakeScreenshot => 'التقط لقطة شاشة';

  @override
  String get proofOptionRecordVideo => 'تسجيل فيديو';

  @override
  String get proofOptionCheckInLocation => 'تحقق في الموقع';

  @override
  String get proofOptionShareScreenTime => 'مشاركة وقت الشاشة';

  @override
  String get proofOptionStepCount => 'عدد الخطوات';

  @override
  String get proofOptionTapToConfirm => 'انقر للتأكيد';

  @override
  String get proofOptionVoiceNote => 'ملاحظة صوتية';

  @override
  String get searchHint => 'يبحث...';

  @override
  String get searchChallenges => 'بحث عن تحديات...';

  @override
  String get searchFriends => 'بحث عن أصدقاء...';

  @override
  String get searchRating => 'بحث عن التصنيف...';

  @override
  String get challengeDetailCancelTitle => 'هل تريد إلغاء التحدي؟';

  @override
  String get challengeDetailCancelBody => 'لن تتلقى رهانك مرة أخرى.';

  @override
  String get challengeDetailKeep => 'يحفظ';

  @override
  String get challengeDetailCancelAction => 'إلغاء التحدي';

  @override
  String get challengeFallbackTitle => 'تحدي';

  @override
  String get onboardingDontWasteYourTimeUse => 'لا تضيع وقتك، استخدم';

  @override
  String get onboardingGetStarted => 'ابدأ';

  @override
  String get onboardingAlreadyHaveAccount => 'لدي حساب بالفعل';

  @override
  String get onboardingGoalOutcomeWasteLess => 'إضاعة وقت أقل';

  @override
  String get onboardingGoalOutcomeProductive => 'تكون أكثر إنتاجية';

  @override
  String get onboardingGoalOutcomeScreenTime => 'تقليل وقت الشاشة';

  @override
  String get onboardingGoalChoiceWasteLess => 'إضاعة وقت أقل';

  @override
  String get onboardingGoalChoiceProductive => 'كن أكثر إنتاجية';

  @override
  String get onboardingGoalChoiceScreenTime => 'تقليل وقت الشاشة';

  @override
  String get onboardingHowCanICallYou => 'كيف يمكنني الاتصال بك؟';

  @override
  String get onboardingNicknameHint => 'كنية';

  @override
  String get onboardingTagHint => 'علامة';

  @override
  String get onboardingCallMeEllipsis => 'يمكنك الاتصال بي…';

  @override
  String onboardingCallMeWithName(Object name) {
    return 'يمكنك الاتصال بي $name';
  }

  @override
  String get onboardingGhostAssistantIntro =>
      'تعرّف على مساعدك الشبح الشخصي. سمّه!';

  @override
  String get onboardingGhostNameHint => 'شبح';

  @override
  String get onboardingGhostNameContinue => 'متابعة';

  @override
  String get onboardingSetGoalTitle => 'حدد هدفك!';

  @override
  String get onboardingGoalContinuePlaceholder => 'أريد أن…';

  @override
  String onboardingGoalContinueWithPhrase(Object phrase) {
    return 'أريد $phrase';
  }

  @override
  String onboardingPaywallHeadlineWithGoal(Object goalPhrase) {
    return 'سوف $goalPhrase مع GhostPro';
  }

  @override
  String get onboardingPaywallFeatureInfinityChallenges => '∞ التحديات';

  @override
  String get onboardingPaywallFeatureFreeRevivals => 'إحياء مجاني';

  @override
  String get onboardingPaywallFeatureAiApproval => 'موافقة منظمة العفو الدولية';

  @override
  String get onboardingPaywallFeatureAiChatbot =>
      'روبوت الدردشة بالذكاء الاصطناعي';

  @override
  String get onboardingPaywallFeatureAppIcon => 'رمز التطبيق';

  @override
  String get onboardingPlanFree => 'حر';

  @override
  String get onboardingPlanPro => 'برو';

  @override
  String get onboardingReachGoals => 'أريد الوصول إلى أهدافي';

  @override
  String get onboardingMaybeLater => 'ربما في وقت لاحق';

  @override
  String get onboardingYourNameHere => 'اسمك هنا';

  @override
  String get onboardingBrandGhosttime => 'وقت الشبح';

  @override
  String get authNeedAtSymbol => 'يحتاج @.';

  @override
  String get authAlreadyRegistered => 'مسجلة بالفعل.';

  @override
  String get authPasswordRuleMinLength => '6+ أحرف';

  @override
  String get authPasswordRuleUppercase => 'كبيرة';

  @override
  String get authPasswordRuleLowercase => 'أحرف صغيرة';

  @override
  String get authPasswordRuleSpecial => 'حرف خاص';

  @override
  String get authConfirmMustMatch => 'يجب أن تتطابق.';

  @override
  String get authErrorGeneric => 'فشلت المصادقة. يرجى المحاولة مرة أخرى.';

  @override
  String get authErrorFillEmailPassword =>
      'املأ البريد الإلكتروني وكلمة المرور.';

  @override
  String get authErrorEmailMustContainAt =>
      'يجب أن يحتوي البريد الإلكتروني على @.';

  @override
  String get authErrorInvalidPassword => 'كلمة المرور غير صالحة.';

  @override
  String get authErrorPasswordMismatch =>
      'كلمة المرور وتأكيد كلمة المرور غير متطابقين.';

  @override
  String get authErrorEmailTaken => 'عنوان البريد الإلكترونى هذا مسجل بالفعل.';

  @override
  String get authTitleLoginOrSignUp =>
      'تسجيل الدخول أو الاشتراك في\nابدأ مجانًا!';

  @override
  String get authFieldEmail => 'بريد إلكتروني';

  @override
  String get authFieldPassword => 'كلمة المرور';

  @override
  String get authFieldConfirmPassword => 'تأكيد كلمة المرور';

  @override
  String get authOrDivider => 'أو';

  @override
  String get authLogInWithApple => 'تسجيل الدخول مع أبل';

  @override
  String get authPleaseWait => 'انتظر من فضلك...';

  @override
  String get authCreateAccount => 'إنشاء حساب';

  @override
  String get authTooltipShowPassword => 'إظهار كلمة المرور';

  @override
  String get authTooltipHidePassword => 'إخفاء كلمة المرور';

  @override
  String get authLogInWithGoogle => 'تسجيل الدخول مع جوجل';

  @override
  String get walletTopUp => 'اشحن رصيدك';

  @override
  String get walletNoTransactionsYet => 'لا توجد معاملات حتى الآن';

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
  String get notificationsEmpty => 'لا الإخطارات';

  @override
  String get calendarLegendLess => 'أقل';

  @override
  String get calendarLegendMore => 'أكثر';

  @override
  String get calendarNoActiveDeadlinesOnDate =>
      'لا توجد مواعيد نهائية نشطة في هذا التاريخ';

  @override
  String calendarActiveOnDate(Object date) {
    return 'نشط على $date';
  }

  @override
  String get calendarStartLabel => 'يبدأ:';

  @override
  String get calendarEndLabel => 'نهاية:';

  @override
  String get homeNavCategories => 'فئات';

  @override
  String get homeNavAllChallenges => 'جميع التحديات';

  @override
  String get categoryTitleFitness => 'الرياضة والجسم';

  @override
  String get categoryTitleStudy => 'الدراسة والعقل';

  @override
  String get categoryTitleHabits => 'العادات والروتين';

  @override
  String get categoryTitleFood => 'الغذاء والعافية';

  @override
  String get categoryTitleSocial => 'الاجتماعية والمال';

  @override
  String get categoryTitleCreative => 'الإبداعية والمرح';

  @override
  String get categoryShortFitness => 'رياضة';

  @override
  String get categoryShortStudy => 'يذاكر';

  @override
  String get categoryShortHabits => 'العادات';

  @override
  String get categoryShortFood => 'طعام';

  @override
  String get categoryShortSocial => 'اجتماعي';

  @override
  String get categoryShortCreative => 'مبدع';

  @override
  String categoryChallengeCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count تحديات',
      one: 'تحدٍ واحد',
    );
    return '$_temp0';
  }

  @override
  String get notifTitleCompleted => 'اكتمل التحدي';

  @override
  String get notifTitleFriendRequest => 'طلب صداقة جديد';

  @override
  String get notifTitleReminder => 'تذكير التحدي';

  @override
  String get notifTitleWon => 'فاز التحدي';

  @override
  String get notifTitleAccepted => 'قبلت التحدى';

  @override
  String notifTitleChallengedBy(Object nick) {
    return '$nick تحديتك';
  }

  @override
  String get notifTitleFailed => 'فشل التحدي!';

  @override
  String get notifTitleGeneric => 'إشعار';

  @override
  String notifDescWon(Object nick, Object challenge) {
    return '$nick فاشل «$challenge»';
  }

  @override
  String notifDescAccepted(Object nick, Object challenge) {
    return '$nick قبلت التحدي «$challenge»';
  }

  @override
  String get demoNotifCompleted => 'لقد أكملت بنجاح \"الحصول على 5.5 GPA\"';

  @override
  String get demoNotifFriendRequest => 'DarkNinja يريد أن يكون صديقك';

  @override
  String get demoNotifReminder =>
      'التحدي الخاص بك \"دراسة 10 ساعات\" سينتهي خلال يومين';

  @override
  String get demoNotifWonNick => 'ستاديبرو';

  @override
  String get demoNotifWonChallenge => 'قراءة 3 كتب هذا الشهر';

  @override
  String get demoNotifAcceptedNick => 'ستاديبرو';

  @override
  String get demoNotifAcceptedChallenge =>
      'عدم تناول الوجبات السريعة لمدة أسبوع';

  @override
  String get demoNotifChallengedNick => 'تشامبكس';

  @override
  String get demoNotifChallengedMsg =>
      '\"من ينام أقل قبل الامتحانات\" — رهان 30 دولارًا';

  @override
  String get demoNotifFailed =>
      'لقد فقدت \"الاستيقاظ الساعة 6 صباحًا\" - تم خصم 15 دولارًا';

  @override
  String get demoNotifMessageNick => 'GhostHunter';

  @override
  String get demoNotifMessageMsg => 'مهلا، على استعداد للتحدي القادم؟';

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
