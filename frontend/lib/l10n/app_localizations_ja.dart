// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get profileStatRating => 'ランキング';

  @override
  String get profileStatChallenges => 'チャレンジ';

  @override
  String get profileStatSuccessRate => '成功率';

  @override
  String get profileStatSouls => 'ソウル';

  @override
  String get vibrationOn => 'バイブレーションON';

  @override
  String get vibrationOff => 'バイブレーションOFF';

  @override
  String get menuHelpSupport => 'ヘルプとサポート';

  @override
  String get menuPrivacyPolicy => 'プライバシーポリシー';

  @override
  String get menuLogout => 'ログアウト';

  @override
  String get snackLogoutError => 'ログアウトできませんでした。もう一度お試しください。';

  @override
  String get editProfile => 'プロフィールを編集';

  @override
  String get primaryColor => 'アクセントカラー';

  @override
  String get themeLight => 'ライト';

  @override
  String get themeDark => 'ダーク';

  @override
  String get themeSystem => 'システム';

  @override
  String get languageTitle => '言語';

  @override
  String get languageSubtitleSystem => '端末の設定に合わせる';

  @override
  String get languageSheetTitle => '言語を選択';

  @override
  String get languageOptionSystem => '端末の言語を使用';

  @override
  String get navCreateChallenge => 'チャレンジの作成';

  @override
  String get chatAttachGhostLabel => '覗いてもいいですか？';

  @override
  String get chatAttachTakePhoto => '写真を撮る';

  @override
  String get chatAttachAddFiles => '写真とファイルを追加する';

  @override
  String get chatAttachShareLocation => '位置情報を共有する';

  @override
  String get chatAttachWhatCanIDo => '私に何ができる？';

  @override
  String get chatHintTypeMessage => 'メッセージを入力してください...';

  @override
  String get botChatQuickCreateChallenge => 'チャレンジを作る';

  @override
  String get botChatQuickHowItWorks => '使い方';

  @override
  String get botChatQuickChallengeFriend => '友だちに挑戦';

  @override
  String get botChatQuickWallet => 'ウォレット';

  @override
  String get botChatQuickAskAnything => '何でも聞く';

  @override
  String get botChatQuickJustChat => '雑談する';

  @override
  String get profileTitle => 'プロフィール';

  @override
  String get walletTitle => '財布';

  @override
  String get notificationsTitle => '通知';

  @override
  String get friendsTitle => 'あなたの友達';

  @override
  String get noFriends => '友達がいない';

  @override
  String get addSome => 'いくつか追加してください！';

  @override
  String get noResults => '結果はありません';

  @override
  String get friendFallback => '友達';

  @override
  String get friendFallbackLower => '友人';

  @override
  String get noMatches => '一致しません';

  @override
  String get sortByMessages => 'メッセージで';

  @override
  String get sortByRating => '評価別';

  @override
  String get sortByAlphabet => 'アルファベット順';

  @override
  String get createIChallenge => '私は挑戦します';

  @override
  String get createChallengeTitle => 'チャレンジを作成する';

  @override
  String get createChooseFriendsApprove => '証明を承認する友達を選択してください';

  @override
  String get createVerdictDisclaimer =>
      '判決が言い渡された後は、異議を唱えることはできません。信頼できる友人を賢明に選びましょう。';

  @override
  String get createMyself => '自分自身';

  @override
  String get ratingTitle => '評価';

  @override
  String get noRatingData => '評価データなし';

  @override
  String get challengesCompletedSuffix => '完了した課題';

  @override
  String get sortByScore => 'スコア別';

  @override
  String get sortMyPlace => '私の場所';

  @override
  String get deadlinesCalendarTitle => '締切カレンダー';

  @override
  String get noDeadlines => 'チャレンジなし';

  @override
  String get createOne => '作成してください！';

  @override
  String get archiveTitle => 'アーカイブ';

  @override
  String get noArchivedChallenges => 'アーカイブされたチャレンジはありません';

  @override
  String get nothingInThisCategory => 'このカテゴリには何もありません';

  @override
  String get archiveSucceeded => '成功しました';

  @override
  String get archiveFailed => '失敗した';

  @override
  String get recurringLabel => '繰り返し発生する';

  @override
  String get oneTimeLabel => '一度';

  @override
  String chatBrianAutoReply(Object ghostName) {
    return '私は$ghostNameです！お手伝いします。 👻';
  }

  @override
  String chatGreetingTitle(Object ghostName) {
    return 'こんにちは、$ghostNameです！';
  }

  @override
  String chatGreetingSubtitle(Object nickname) {
    return 'どうしたらいいでしょうか、$nickname？';
  }

  @override
  String get chatBulletCreateChallenge => '具体的な課題を作成する';

  @override
  String get chatBulletChallengeFriend => '友達に挑戦する';

  @override
  String get chatBulletAskAnything => '私やこのアプリについて何か';

  @override
  String get chatBulletJustChat => '私とチャットしてください';

  @override
  String get chatFaqTitle => 'よくある質問:';

  @override
  String get chatFaqWithdrawQuestion => 'アプリから\\nお金を引き出すことはできますか?';

  @override
  String get chatFaqNoAnswer => '• いいえ';

  @override
  String get chatFaqRealDeadQuestion => 'この人は本当に亡くなった人なのでしょうか？';

  @override
  String get chatHowToUseTitle => 'このチャットの使用方法:';

  @override
  String get chatHowToUseAction => '添付するか入力して送信してください。';

  @override
  String get createTo => 'に';

  @override
  String get createHintAction => 'アクション';

  @override
  String get createIconLabel => 'アイコン';

  @override
  String get createOneTimeShort => '一度';

  @override
  String get createAllDayShort => '終日';

  @override
  String get createEveryLabel => '毎';

  @override
  String get createAtLabel => 'で';

  @override
  String get createTillLabel => 'まで';

  @override
  String get createHintTime => '時間';

  @override
  String get createHintEndDate => '終了日';

  @override
  String get createStakeIfFail => '失敗したら負けます';

  @override
  String get createHintStakeAmount => '賭け金額';

  @override
  String get createProofIntro => 'それを証明するために私はそうします';

  @override
  String get createVerificationBy => '検証は以下によって処理されます';

  @override
  String get createApproverFriends => '友達';

  @override
  String get createBrainApproverTypewriter =>
      'チャレンジ条件を満たしているか確認させていただきます。私が間違っている場合は、いつでも私の決定に異議を唱えることができます。';

  @override
  String get createEveryOptionDay => '日';

  @override
  String get createEveryOptionMonday => '月曜日';

  @override
  String get createEveryOptionTuesday => '火曜日';

  @override
  String get createEveryOptionWednesday => '水曜日';

  @override
  String get createEveryOptionThursday => '木曜日';

  @override
  String get createEveryOptionFriday => '金曜日';

  @override
  String get createEveryOptionSaturday => '土曜日';

  @override
  String get createEveryOptionSunday => '日曜日';

  @override
  String get createEveryOptionWeek => '週';

  @override
  String get createEveryOptionMonth => '月';

  @override
  String get createEveryOptionYear => '年';

  @override
  String get proofOptionTakePhoto => '写真を撮る';

  @override
  String get proofOptionTakeScreenshot => 'スクリーンショットを撮る';

  @override
  String get proofOptionRecordVideo => 'ビデオを録画する';

  @override
  String get proofOptionCheckInLocation => '現地でチェックインする';

  @override
  String get proofOptionShareScreenTime => 'スクリーンタイムを共有する';

  @override
  String get proofOptionStepCount => '歩数';

  @override
  String get proofOptionTapToConfirm => 'タップして確認します';

  @override
  String get proofOptionVoiceNote => 'ボイスメモ';

  @override
  String get searchHint => '検索...';

  @override
  String get searchChallenges => 'チャレンジを検索...';

  @override
  String get searchFriends => '友人を検索...';

  @override
  String get searchRating => 'ランキングを検索...';

  @override
  String get challengeDetailCancelTitle => 'チャレンジをキャンセルしますか?';

  @override
  String get challengeDetailCancelBody => '賭け金は返されません。';

  @override
  String get challengeDetailKeep => '保つ';

  @override
  String get challengeDetailCancelAction => 'チャレンジをキャンセルする';

  @override
  String get challengeFallbackTitle => 'チャレンジ';

  @override
  String get onboardingDontWasteYourTimeUse => '時間を無駄にせずに利用しましょう';

  @override
  String get onboardingGetStarted => '始めましょう';

  @override
  String get onboardingAlreadyHaveAccount => 'すでにアカウントを持っています';

  @override
  String get onboardingGoalOutcomeWasteLess => '時間を無駄にしない';

  @override
  String get onboardingGoalOutcomeProductive => 'より生産的になる';

  @override
  String get onboardingGoalOutcomeScreenTime => 'スクリーンタイムを減らす';

  @override
  String get onboardingGoalChoiceWasteLess => '時間を無駄にしない';

  @override
  String get onboardingGoalChoiceProductive => '生産性を高める';

  @override
  String get onboardingGoalChoiceScreenTime => 'スクリーンタイムを減らす';

  @override
  String get onboardingHowCanICallYou => 'どうやって電話すればいいですか？';

  @override
  String get onboardingNicknameHint => 'ニックネーム';

  @override
  String get onboardingTagHint => 'タグ';

  @override
  String get onboardingCallMeEllipsis => '電話してもいいよ…';

  @override
  String onboardingCallMeWithName(Object name) {
    return '$nameに電話してください';
  }

  @override
  String get onboardingGhostAssistantIntro => 'あなた専用のお化けアシスタントにごあいさつ。名前をつけて！';

  @override
  String get onboardingGhostNameHint => 'おばけ';

  @override
  String get onboardingGhostNameContinue => '続ける';

  @override
  String get onboardingSetGoalTitle => '目標を設定しましょう！';

  @override
  String get onboardingGoalContinuePlaceholder => 'したい …';

  @override
  String onboardingGoalContinueWithPhrase(Object phrase) {
    return '$phraseしたい';
  }

  @override
  String onboardingPaywallHeadlineWithGoal(Object goalPhrase) {
    return 'GhostPro を使用すると、$goalPhrase になります';
  }

  @override
  String get onboardingPaywallFeatureInfinityChallenges => '無限の挑戦';

  @override
  String get onboardingPaywallFeatureFreeRevivals => '無料復活';

  @override
  String get onboardingPaywallFeatureAiApproval => 'AI承認';

  @override
  String get onboardingPaywallFeatureAiChatbot => 'AIチャットボット';

  @override
  String get onboardingPaywallFeatureAppIcon => 'アプリアイコン';

  @override
  String get onboardingPlanFree => '無料';

  @override
  String get onboardingPlanPro => 'プロ';

  @override
  String get onboardingReachGoals => '目標を達成したい';

  @override
  String get onboardingMaybeLater => 'たぶん後で';

  @override
  String get onboardingYourNameHere => 'ここにあなたの名前';

  @override
  String get onboardingBrandGhosttime => 'ゴーストタイム';

  @override
  String get authNeedAtSymbol => '必要 @。';

  @override
  String get authAlreadyRegistered => 'すでに登録されています。';

  @override
  String get authPasswordRuleMinLength => '6文字以上';

  @override
  String get authPasswordRuleUppercase => '大文字';

  @override
  String get authPasswordRuleLowercase => '小文字';

  @override
  String get authPasswordRuleSpecial => '特別な文字';

  @override
  String get authConfirmMustMatch => '一致する必要があります。';

  @override
  String get authErrorGeneric => '認証に失敗しました。もう一度試してください。';

  @override
  String get authErrorFillEmailPassword => 'メールアドレスとパスワードを入力します。';

  @override
  String get authErrorEmailMustContainAt => 'メールには@が含まれている必要があります。';

  @override
  String get authErrorInvalidPassword => 'パスワードが無効です。';

  @override
  String get authErrorPasswordMismatch => 'パスワードと確認用パスワードが一致しません。';

  @override
  String get authErrorEmailTaken => 'このEメールはすでに登録されています。';

  @override
  String get authTitleLoginOrSignUp => 'ログインまたはサインアップしてください\n無料で始めましょう！';

  @override
  String get authFieldEmail => '電子メール';

  @override
  String get authFieldPassword => 'パスワード';

  @override
  String get authFieldConfirmPassword => 'パスワードを認証する';

  @override
  String get authOrDivider => 'または';

  @override
  String get authLogInWithApple => 'Appleでログイン';

  @override
  String get authPleaseWait => 'お待ちください...';

  @override
  String get authCreateAccount => 'アカウントを作成する';

  @override
  String get authTooltipShowPassword => 'パスワードを表示';

  @override
  String get authTooltipHidePassword => 'パスワードを隠す';

  @override
  String get authLogInWithGoogle => 'Googleでログイン';

  @override
  String get walletTopUp => '補充する';

  @override
  String get walletNoTransactionsYet => 'まだ取引はありません';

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
  String get notificationsEmpty => '通知はありません';

  @override
  String get calendarLegendLess => '少ない';

  @override
  String get calendarLegendMore => 'もっと';

  @override
  String get calendarNoActiveDeadlinesOnDate => 'この日付には有効な期限はありません';

  @override
  String calendarActiveOnDate(Object date) {
    return '$dateでアクティブです';
  }

  @override
  String get calendarStartLabel => '始める：';

  @override
  String get calendarEndLabel => '終わり：';

  @override
  String get homeNavCategories => 'カテゴリー';

  @override
  String get homeNavAllChallenges => 'すべてのチャレンジ';

  @override
  String get categoryTitleFitness => 'スポーツ＆ボディ';

  @override
  String get categoryTitleStudy => '勉強と心';

  @override
  String get categoryTitleHabits => '習慣と日課';

  @override
  String get categoryTitleFood => '食と健康';

  @override
  String get categoryTitleSocial => '社会とお金';

  @override
  String get categoryTitleCreative => 'クリエイティブで楽しい';

  @override
  String get categoryShortFitness => 'スポーツ';

  @override
  String get categoryShortStudy => '勉強';

  @override
  String get categoryShortHabits => '習慣';

  @override
  String get categoryShortFood => '食べ物';

  @override
  String get categoryShortSocial => '社交';

  @override
  String get categoryShortCreative => 'クリエイティブ';

  @override
  String categoryChallengeCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countチャレンジ',
    );
    return '$_temp0';
  }

  @override
  String get notifTitleCompleted => 'チャレンジが完了しました';

  @override
  String get notifTitleFriendRequest => '新しい友達リクエスト';

  @override
  String get notifTitleReminder => 'チャレンジリマインダー';

  @override
  String get notifTitleWon => 'チャレンジに勝利しました';

  @override
  String get notifTitleAccepted => '勝負を受けて立つ';

  @override
  String notifTitleChallengedBy(Object nick) {
    return '$nick があなたに挑戦しました';
  }

  @override
  String get notifTitleFailed => 'チャレンジは失敗しました！';

  @override
  String get notifTitleGeneric => '通知';

  @override
  String notifDescWon(Object nick, Object challenge) {
    return '$nick 失敗しました «$challenge»';
  }

  @override
  String notifDescAccepted(Object nick, Object challenge) {
    return '$nick がチャレンジを受け入れました «$challenge»';
  }

  @override
  String get demoNotifCompleted => '「5.5 GPA を獲得」を完了しました';

  @override
  String get demoNotifFriendRequest => 'DarkNinja はあなたの友達になりたいと思っています';

  @override
  String get demoNotifReminder => 'あなたのチャレンジ「10時間勉強」はあと2日で終了します';

  @override
  String get demoNotifWonNick => 'スタディプロ';

  @override
  String get demoNotifWonChallenge => '今月は本を3冊読みます';

  @override
  String get demoNotifAcceptedNick => 'スタディプロ';

  @override
  String get demoNotifAcceptedChallenge => 'ジャンクフードは一週間禁止';

  @override
  String get demoNotifChallengedNick => 'チャンプX';

  @override
  String get demoNotifChallengedMsg => '「試験前に睡眠時間が短い人」 — 30 ドルの賭け';

  @override
  String get demoNotifFailed => '「午前 6 時に起きて」を負けました — 15 ドル差し引かれます';

  @override
  String get demoNotifMessageNick => 'ゴーストハンター';

  @override
  String get demoNotifMessageMsg => 'やあ、次の挑戦の準備はできていますか?';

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
