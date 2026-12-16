// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get profileStatRating => 'Рейтинг';

  @override
  String get profileStatChallenges => 'Челленджи';

  @override
  String get profileStatSuccessRate => 'Успешность';

  @override
  String get profileStatSouls => 'Аура';

  @override
  String get vibrationOn => 'Вибрация вкл.';

  @override
  String get vibrationOff => 'Вибрация выкл.';

  @override
  String get menuHelpSupport => 'Помощь и поддержка';

  @override
  String get menuPrivacyPolicy => 'Политика конфиденциальности';

  @override
  String get menuLogout => 'Выйти';

  @override
  String get snackLogoutError => 'Не удалось выйти. Попробуйте ещё раз.';

  @override
  String get editProfile => 'Редактировать профиль';

  @override
  String get primaryColor => 'Основной цвет';

  @override
  String get themeLight => 'Светлая';

  @override
  String get themeDark => 'Тёмная';

  @override
  String get themeSystem => 'Как в системе';

  @override
  String get languageTitle => 'Язык';

  @override
  String get languageSubtitleSystem => 'Как на телефоне';

  @override
  String get languageSheetTitle => 'Выберите язык';

  @override
  String get languageOptionSystem => 'Язык телефона';

  @override
  String get navCreateChallenge => 'Создать челлендж';

  @override
  String get chatAttachGhostLabel => 'можно посмотреть?';

  @override
  String get chatAttachTakePhoto => 'сделать фото';

  @override
  String get chatAttachAddFiles => 'добавить фото и файлы';

  @override
  String get chatAttachShareLocation => 'поделиться геолокацией';

  @override
  String get chatAttachWhatCanIDo => 'что я умею?';

  @override
  String get chatHintTypeMessage => 'Введите сообщение...';

  @override
  String get botChatQuickCreateChallenge => 'Создать челлендж';

  @override
  String get botChatQuickHowItWorks => 'Как это работает';

  @override
  String get botChatQuickChallengeFriend => 'Вызов другу';

  @override
  String get botChatQuickWallet => 'Хранилище ауры';

  @override
  String get botChatQuickAskAnything => 'Спросить про приложение';

  @override
  String get botChatQuickJustChat => 'Просто поболтать';

  @override
  String get profileTitle => 'Профиль';

  @override
  String get walletTitle => 'Хранилище ауры';

  @override
  String get notificationsTitle => 'Уведомления';

  @override
  String get friendsTitle => 'Твои друзья';

  @override
  String get noFriends => 'Нет друзей';

  @override
  String get addSome => 'добавь друзей!';

  @override
  String get noResults => 'Ничего не найдено';

  @override
  String get friendFallback => 'Друг';

  @override
  String get friendFallbackLower => 'друга';

  @override
  String get noMatches => 'Совпадений нет';

  @override
  String get sortByMessages => 'По сообщениям';

  @override
  String get sortByRating => 'По рейтингу';

  @override
  String get sortByAlphabet => 'По алфавиту';

  @override
  String get createIChallenge => 'Я бросаю вызов';

  @override
  String get createChallengeTitle => 'Создать челлендж';

  @override
  String get createChooseFriendsApprove =>
      'Выбери друзей, которые подтвердят твое докозательство';

  @override
  String get createVerdictDisclaimer =>
      'После вынесения вердикта его нельзя оспорить. Выбирай друзей, которым доверяешь, и выбирай внимательно.';

  @override
  String get createMyself => 'себе';

  @override
  String get ratingTitle => 'Рейтинг';

  @override
  String get noRatingData => 'Нет данных рейтинга';

  @override
  String get challengesCompletedSuffix => 'челленджей завершено';

  @override
  String get sortByScore => 'По очкам';

  @override
  String get sortMyPlace => 'Моё место';

  @override
  String get deadlinesCalendarTitle => 'Календарь дедлайнов';

  @override
  String get noDeadlines => 'Нет челленджей';

  @override
  String get createOne => 'создай один!';

  @override
  String get archiveTitle => 'Архив';

  @override
  String get noArchivedChallenges => 'Нет архивных челленджей';

  @override
  String get nothingInThisCategory => 'В этой категории ничего нет';

  @override
  String get archiveSucceeded => 'Успешно';

  @override
  String get archiveFailed => 'Провалено';

  @override
  String get recurringLabel => 'Повторяющийся';

  @override
  String get oneTimeLabel => 'Разовый';

  @override
  String chatBrianAutoReply(Object ghostName) {
    return 'Я $ghostName. Чем помочь?';
  }

  @override
  String chatGreetingTitle(Object ghostName) {
    return 'Привет, я $ghostName!';
  }

  @override
  String chatGreetingSubtitle(Object nickname) {
    return 'Чем я могу помочь, $nickname?';
  }

  @override
  String get chatBulletCreateChallenge => 'создать конкретный челлендж';

  @override
  String get chatBulletChallengeFriend => 'бросить вызов другу';

  @override
  String get chatBulletAskAnything =>
      'спросить что угодно обо мне или приложении';

  @override
  String get chatBulletJustChat => 'просто пообщаться со мной';

  @override
  String get chatFaqTitle => 'Частые вопросы:';

  @override
  String get chatFaqWithdrawQuestion =>
      'Можно ли вывести деньги\\n из приложения?';

  @override
  String get chatFaqNoAnswer => '• Нет';

  @override
  String get chatFaqRealDeadQuestion => 'Это реальный умерший человек?';

  @override
  String get chatHowToUseTitle => 'Как пользоваться этим чатом:';

  @override
  String get chatHowToUseAction => 'прикрепи или напиши, затем отправь!';

  @override
  String get createTo => 'сделать';

  @override
  String get createHintAction => 'действие';

  @override
  String get createIconLabel => 'иконка';

  @override
  String get createOneTimeShort => 'разово';

  @override
  String get createAllDayShort => 'весь день';

  @override
  String get createEveryLabel => 'каждый';

  @override
  String get createAtLabel => 'в';

  @override
  String get createTillLabel => 'до';

  @override
  String get createHintTime => 'время';

  @override
  String get createHintEndDate => 'дата окончания';

  @override
  String get createStakeIfFail => 'Если проиграю, потеряю';

  @override
  String get createHintStakeAmount => 'ауры';

  @override
  String get createProofIntro => 'для доказательства я';

  @override
  String get createVerificationBy => 'проверку проводит';

  @override
  String get createApproverFriends => 'друзья';

  @override
  String get createBrainApproverTypewriter =>
      'Я проверю, что ты выполнил условия челленджа. Если ошибусь, ты всегда сможешь оспорить решение.';

  @override
  String get createEveryOptionDay => 'день';

  @override
  String get createEveryOptionMonday => 'понедельник';

  @override
  String get createEveryOptionTuesday => 'вторник';

  @override
  String get createEveryOptionWednesday => 'среда';

  @override
  String get createEveryOptionThursday => 'четверг';

  @override
  String get createEveryOptionFriday => 'пятница';

  @override
  String get createEveryOptionSaturday => 'суббота';

  @override
  String get createEveryOptionSunday => 'воскресенье';

  @override
  String get createEveryOptionWeek => 'неделя';

  @override
  String get createEveryOptionMonth => 'месяц';

  @override
  String get createEveryOptionYear => 'год';

  @override
  String get proofOptionTakePhoto => 'сделать фото';

  @override
  String get proofOptionTakeScreenshot => 'сделать скриншот';

  @override
  String get proofOptionRecordVideo => 'записать видео';

  @override
  String get proofOptionCheckInLocation => 'отметка на карте';

  @override
  String get proofOptionShareScreenTime => 'поделиться экранным временем';

  @override
  String get proofOptionStepCount => 'шаги';

  @override
  String get proofOptionTapToConfirm => 'нажать для подтверждения';

  @override
  String get proofOptionVoiceNote => 'голосовая заметка';

  @override
  String get searchHint => 'Поиск...';

  @override
  String get searchChallenges => 'Поиск челленджей...';

  @override
  String get searchFriends => 'Поиск друзей...';

  @override
  String get searchRating => 'Поиск по рейтингу...';

  @override
  String get challengeDetailCancelTitle => 'Отменить челлендж?';

  @override
  String get challengeDetailCancelBody => 'Эту ауру не вернут.';

  @override
  String get challengeDetailKeep => 'Оставить';

  @override
  String get challengeDetailCancelAction => 'Отменить челлендж';

  @override
  String get challengeFallbackTitle => 'Челлендж';

  @override
  String get onboardingDontWasteYourTimeUse => 'Не трать время зря, используй';

  @override
  String get onboardingGetStarted => 'Начать';

  @override
  String get onboardingAlreadyHaveAccount => 'У меня уже есть аккаунт';

  @override
  String get onboardingGoalOutcomeWasteLess =>
      'меньше тратить времени в пустую';

  @override
  String get onboardingGoalOutcomeProductive => 'стать продуктивнее';

  @override
  String get onboardingGoalOutcomeScreenTime => 'снизишь экранное время';

  @override
  String get onboardingGoalChoiceWasteLess => 'Меньше тратить времени';

  @override
  String get onboardingGoalChoiceProductive => 'Быть продуктивнее';

  @override
  String get onboardingGoalChoiceScreenTime => 'Снизить экранное время';

  @override
  String get onboardingHowCanICallYou => 'Как мне тебя называть?';

  @override
  String get onboardingNicknameHint => 'Никнейм';

  @override
  String get onboardingTagHint => 'тег';

  @override
  String get onboardingCallMeEllipsis => 'Можешь звать меня …';

  @override
  String onboardingCallMeWithName(Object name) {
    return 'Можешь звать меня $name';
  }

  @override
  String get onboardingGhostAssistantIntro =>
      'Познакомься со своим личным помощником-приведением. Назови его!';

  @override
  String get onboardingGhostNameHint => 'Приведение';

  @override
  String get onboardingGhostNameContinue => 'Далее';

  @override
  String get onboardingSetGoalTitle => 'Выбери свою цель!';

  @override
  String get onboardingGoalContinuePlaceholder => 'Я хочу …';

  @override
  String onboardingGoalContinueWithPhrase(Object phrase) {
    return 'Я хочу $phrase';
  }

  @override
  String onboardingPaywallHeadlineWithGoal(Object goalPhrase) {
    return 'Ты $goalPhrase с GhostPro';
  }

  @override
  String get onboardingPaywallFeatureInfinityChallenges => '∞ Челленджей';

  @override
  String get onboardingPaywallFeatureFreeRevivals => 'Бесплатные возрождения';

  @override
  String get onboardingPaywallFeatureAiApproval => 'Проверка ИИ';

  @override
  String get onboardingPaywallFeatureAiChatbot => 'ИИ чат-бот';

  @override
  String get onboardingPaywallFeatureAppIcon => 'Иконка приложения';

  @override
  String get onboardingPlanFree => 'Бесплатно';

  @override
  String get onboardingPlanPro => 'Pro';

  @override
  String get onboardingReachGoals => 'Я хочу достичь своих целей';

  @override
  String get onboardingMaybeLater => 'Может позже';

  @override
  String get onboardingYourNameHere => 'Твоё имя';

  @override
  String get onboardingBrandGhosttime => 'Ghosttime';

  @override
  String get authNeedAtSymbol => 'Нужен символ @.';

  @override
  String get authAlreadyRegistered => 'Уже зарегистрирован.';

  @override
  String get authPasswordRuleMinLength => '6+ символов';

  @override
  String get authPasswordRuleUppercase => 'заглавная';

  @override
  String get authPasswordRuleLowercase => 'строчная';

  @override
  String get authPasswordRuleSpecial => 'спецсимвол';

  @override
  String get authConfirmMustMatch => 'Должно совпадать.';

  @override
  String get authErrorGeneric => 'Ошибка авторизации. Попробуй еще раз.';

  @override
  String get authErrorFillEmailPassword => 'Заполни email и пароль.';

  @override
  String get authErrorEmailMustContainAt => 'Email должен содержать @.';

  @override
  String get authErrorInvalidPassword => 'Некорректный пароль.';

  @override
  String get authErrorPasswordMismatch =>
      'Пароль и подтверждение не совпадают.';

  @override
  String get authErrorEmailTaken => 'Этот email уже зарегистрирован.';

  @override
  String get authTitleLoginOrSignUp =>
      'Войди или зарегистрируйся,\nчтобы начать бесплатно!';

  @override
  String get authFieldEmail => 'Email';

  @override
  String get authFieldPassword => 'Пароль';

  @override
  String get authFieldConfirmPassword => 'Подтвердите пароль';

  @override
  String get authOrDivider => 'или';

  @override
  String get authLogInWithApple => 'Войти через Apple';

  @override
  String get authPleaseWait => 'Пожалуйста, подождите...';

  @override
  String get authCreateAccount => 'Создать аккаунт';

  @override
  String get authTooltipShowPassword => 'Показать пароль';

  @override
  String get authTooltipHidePassword => 'Скрыть пароль';

  @override
  String get authLogInWithGoogle => 'Войти через Google';

  @override
  String get walletTopUp => 'Пополнить';

  @override
  String get walletNoTransactionsYet => 'Здесь появятся покупки и награды.';

  @override
  String get timeBankHeroHoursLabel => 'АУРА';

  @override
  String get timeBankHeroMinutesLabel => '';

  @override
  String get timeBankSubtitle =>
      'Зарабатывай ауру, выполняя челленджи. Трать ее на действия в челленджах и оформление профиля.';

  @override
  String get timeBuyRealMoneySection => 'Купить ауру за деньги';

  @override
  String get timePackSmallTitle => '100 ауры';

  @override
  String get timePackSmallPrice => '99 ₽';

  @override
  String get timePackMediumTitle => '500 ауры';

  @override
  String get timePackMediumPrice => '449 ₽';

  @override
  String get timePackLargeTitle => '1000 ауры';

  @override
  String get timePackLargePrice => '1499 ₽';

  @override
  String timePackGrantMinutes(int minutes) {
    return '+$minutes ауры';
  }

  @override
  String get cosmeticShopTitle => 'Магазин оформления';

  @override
  String get cosmeticItemFrameGoldTitle => 'Золотая рамка';

  @override
  String get cosmeticItemFrameGoldSubtitle => 'Кольцо вокруг аватара.';

  @override
  String get cosmeticItemFrameNeonTitle => 'Неоновое кольцо';

  @override
  String get cosmeticItemFrameNeonSubtitle => 'Пульсирующее свечение.';

  @override
  String get cosmeticItemGifAvatarTitle => 'GIF-аватар';

  @override
  String get cosmeticItemGifAvatarSubtitle => 'Анимированные аватарки.';

  @override
  String get cosmeticItemAuraTitle => 'Аура';

  @override
  String get cosmeticItemAuraSubtitle => 'Мягкое свечение за аватаром.';

  @override
  String cosmeticPriceMinutes(int minutes) {
    return '$minutes ауры';
  }

  @override
  String get cosmeticOwned => 'Есть';

  @override
  String get cosmeticEquip => 'Примерить';

  @override
  String get challengeDetailStakeLabel => 'Ставка ауры';

  @override
  String get challengeStakeMinutesWord => 'ауры';

  @override
  String get notificationsEmpty => 'Нет уведомлений';

  @override
  String get calendarLegendLess => 'Меньше';

  @override
  String get calendarLegendMore => 'Больше';

  @override
  String get calendarNoActiveDeadlinesOnDate =>
      'Нет активных дедлайнов в этот день';

  @override
  String calendarActiveOnDate(Object date) {
    return 'Активны: $date';
  }

  @override
  String get calendarStartLabel => 'Начало:';

  @override
  String get calendarEndLabel => 'Конец:';

  @override
  String get homeNavCategories => 'Категории';

  @override
  String get homeNavAllChallenges => 'Все челленджи';

  @override
  String get categoryTitleFitness => 'Спорт и тело';

  @override
  String get categoryTitleStudy => 'Учеба и развитие';

  @override
  String get categoryTitleHabits => 'Привычки и рутина';

  @override
  String get categoryTitleFood => 'Питание и здоровье';

  @override
  String get categoryTitleSocial => 'Социум и деньги';

  @override
  String get categoryTitleCreative => 'Творчество и фан';

  @override
  String get categoryShortFitness => 'Спорт';

  @override
  String get categoryShortStudy => 'Учеба';

  @override
  String get categoryShortHabits => 'Привычки';

  @override
  String get categoryShortFood => 'Питание';

  @override
  String get categoryShortSocial => 'Социум';

  @override
  String get categoryShortCreative => 'Творчество';

  @override
  String categoryChallengeCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count челленджей',
      many: '$count челленджей',
      few: '$count челленджа',
      one: '$count челлендж',
    );
    return '$_temp0';
  }

  @override
  String get notifTitleCompleted => 'Челлендж выполнен';

  @override
  String get notifTitleFriendRequest => 'Новая заявка в друзья';

  @override
  String get notifTitleReminder => 'Напоминание о челлендже';

  @override
  String get notifTitleWon => 'Челлендж выигран';

  @override
  String get notifTitleAccepted => 'Челлендж принят';

  @override
  String notifTitleChallengedBy(Object nick) {
    return '$nick бросил тебе вызов';
  }

  @override
  String get notifTitleFailed => 'Челлендж провален!';

  @override
  String get notifTitleGeneric => 'Уведомление';

  @override
  String notifDescWon(Object nick, Object challenge) {
    return '$nick проиграл «$challenge»';
  }

  @override
  String notifDescAccepted(Object nick, Object challenge) {
    return '$nick принял челлендж «$challenge»';
  }

  @override
  String get demoNotifCompleted => 'Ты успешно выполнил «Get 5.5 GPA»';

  @override
  String get demoNotifFriendRequest => 'DarkNinja хочет добавиться в друзья';

  @override
  String get demoNotifReminder =>
      'Челлендж «Study 10 hours» заканчивается через 2 дня';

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
      '«Who sleeps less before exams» — ставка 30 ауры';

  @override
  String get demoNotifFailed =>
      'Ты проиграл «Wake up at 6am» — списано 15 ауры';

  @override
  String get demoNotifMessageNick => 'GhostHunter';

  @override
  String get demoNotifMessageMsg => 'Привет, готов к следующему челленджу?';

  @override
  String usageLimitChatExceeded(int used, int limit) {
    return 'Дневной лимит ИИ-чата исчерпан ($used/$limit). Оформи GhostPro для безлимитных сообщений.';
  }

  @override
  String usageLimitChallengeExceeded(int used, int limit) {
    return 'Дневной лимит челленджей исчерпан ($used/$limit). Оформи GhostPro для безлимитных челленджей.';
  }

  @override
  String usageLimitAiApprovalExceeded(int used, int limit) {
    return 'Дневной лимит проверок BrAIn исчерпан ($used/$limit). Оформи GhostPro или выбери проверку друзьями.';
  }
}
