// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Nepali (`ne`).
class AppLocalizationsNe extends AppLocalizations {
  AppLocalizationsNe([String locale = 'ne']) : super(locale);

  @override
  String get appName => 'खोप';

  @override
  String get tagline => 'हरेक बच्चालाई, हरेक खोप — समयमै।';

  @override
  String get taglineNe => 'तपाईंको बच्चाको खोप, समयमै';

  @override
  String get loginIntro =>
      'रिमाइन्डर, डिजिटल खोप कार्ड र नजिकको स्वास्थ्य चौकी।';

  @override
  String get languageNepali => 'नेपाली';

  @override
  String get languageEnglish => 'English';

  @override
  String get continueAs => 'यस रूपमा जारी राख्नुहोस्';

  @override
  String get roleParent => 'अभिभावक';

  @override
  String get roleParentDesc => 'बच्चाको खोप हेर्नुहोस् र रिमाइन्डर पाउनुहोस्';

  @override
  String get roleStaff => 'स्वास्थ्य चौकी / महिला स्वास्थ्य स्वयंसेविका';

  @override
  String get roleStaffDesc =>
      'खोप रेकर्ड गर्नुहोस् र वडाका परिवारसँग सम्पर्क राख्नुहोस्';

  @override
  String get hpNotOnKhop => 'स्वास्थ्य चौकी खोपमा छैन?';

  @override
  String get registerIt => 'दर्ता गर्नुहोस्';

  @override
  String get mobileNumber => 'मोबाइल नम्बर';

  @override
  String get sendOtp => 'कोड पठाउनुहोस्';

  @override
  String get termsPrefix => 'जारी राखेर तपाईं';

  @override
  String get terms => 'सर्तहरू';

  @override
  String get and => 'र';

  @override
  String get privacyPolicy => 'गोपनीयता नीति';

  @override
  String get phoneInvalid =>
      '९७ वा ९८ बाट सुरु हुने १० अंकको मोबाइल नम्बर लेख्नुहोस्';

  @override
  String get verifyNumber => 'नम्बर प्रमाणित गर्नुहोस्';

  @override
  String get enterCode => '६ अंकको कोड लेख्नुहोस्';

  @override
  String sentTo(String phone) {
    return '$phone मा SMS पठाइयो';
  }

  @override
  String get changeNumber => 'नम्बर बदल्नुहोस्';

  @override
  String resendIn(String time) {
    return 'कोड आएन? $time पछि फेरि पठाउनुहोस्';
  }

  @override
  String get resendNow => 'कोड आएन? फेरि पठाउनुहोस्';

  @override
  String get codeResent => 'नयाँ कोड पठाइयो';

  @override
  String get verifyContinue => 'प्रमाणित गरी अघि बढ्नुहोस्';

  @override
  String get demoHint => 'डेमो नम्बरको कोड १२३४५६ हो';

  @override
  String get yourChildsRecord => 'तपाईंको बच्चाको रेकर्ड';

  @override
  String get weFoundYourChild => 'तपाईंको बच्चा भेटियो';

  @override
  String foundIntro(String post, String phone) {
    return '$postले तपाईंको नम्बर $phone मा एक बच्चा दर्ता गरेको छ।';
  }

  @override
  String foundIntroMany(int count, String phone) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'स्वास्थ्य चौकीले तपाईंको नम्बर $phone मा $countString बच्चा दर्ता गरेको छ।';
  }

  @override
  String recordedCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString खोप रेकर्ड भएको';
  }

  @override
  String get bcgRecorded => 'बीसीजी रेकर्ड भएको';

  @override
  String registeredBy(String name) {
    return '$nameले दर्ता गर्नुभएको';
  }

  @override
  String get isThisYourChild => 'के यो तपाईंको बच्चा हो?';

  @override
  String get yesMyChild => 'हो, यो मेरो बच्चा हो';

  @override
  String get noAddMyself => 'होइन — म आफैं थप्छु';

  @override
  String get wrongDetails => 'विवरण गलत छ? स्वास्थ्य चौकीले सच्याउन सक्छ।';

  @override
  String get boy => 'छोरा';

  @override
  String get girl => 'छोरी';

  @override
  String bornOn(String date) {
    return 'जन्म $date';
  }

  @override
  String get addChild => 'बच्चा थप्नुहोस्';

  @override
  String get addChildIntro => 'जन्म मितिबाट पूरा खोप तालिका बनाइन्छ।';

  @override
  String get childsName => 'बच्चाको नाम';

  @override
  String get childsNameHint => 'जस्तै: आरव';

  @override
  String get dateOfBirth => 'जन्म मिति';

  @override
  String get bs => 'वि.सं.';

  @override
  String get ad => 'ई.सं.';

  @override
  String get year => 'वर्ष';

  @override
  String get month => 'महिना';

  @override
  String get day => 'गते';

  @override
  String get pickDate => 'मिति छान्नुहोस्';

  @override
  String get sex => 'लिङ्ग';

  @override
  String get healthPost => 'स्वास्थ्य चौकी';

  @override
  String get selectHealthPost => 'आफ्नो स्वास्थ्य चौकी छान्नुहोस्';

  @override
  String get noHealthPostYet => 'अहिले थाहा छैन';

  @override
  String get someGiven => 'केही खोप लगाइसकेको छ';

  @override
  String get someGivenDesc => 'कागजी कार्ड हेरेर चिन्ह लगाउन सक्नुहुन्छ';

  @override
  String get whichGiven => 'बच्चालाई कुन खोप लगाइसकेको छ?';

  @override
  String get createCard => 'खोप कार्ड बनाउनुहोस्';

  @override
  String get required => 'आवश्यक छ';

  @override
  String get dobFuture => 'जन्म मिति भविष्यको हुन सक्दैन';

  @override
  String get dobTooOld => 'खोप ५ वर्षमुनिका बच्चाका लागि हो';

  @override
  String get relation => 'तपाईं बच्चाको';

  @override
  String get mother => 'आमा';

  @override
  String get father => 'बुबा';

  @override
  String get guardian => 'संरक्षक';

  @override
  String get yourName => 'तपाईंको नाम';

  @override
  String get namaste => 'नमस्ते,';

  @override
  String get nextDue => 'अर्को खोप';

  @override
  String inDays(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString दिनमा',
      one: 'भोलि',
      zero: 'आज',
    );
    return '$_temp0';
  }

  @override
  String daysLate(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString दिन ढिला';
  }

  @override
  String visitVaccines(String age) {
    return '$ageको खोप';
  }

  @override
  String get birthVaccines => 'जन्मको खोप';

  @override
  String get directions => 'बाटो';

  @override
  String get remindMe => 'सम्झाउनुहोस्';

  @override
  String get vaccineCard => 'खोप कार्ड';

  @override
  String dosesOf(String done, String total) {
    return '$total मध्ये $done खोप';
  }

  @override
  String get allOnTime => 'अहिलेसम्म सबै खोप समयमै';

  @override
  String overdueCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString खोप ढिला भयो';
  }

  @override
  String waitingVerify(String count) {
    return 'तपाईंले चिन्ह लगाएको $count, स्वास्थ्य चौकीको प्रमाणीकरण बाँकी';
  }

  @override
  String get comingUp => 'आउँदै गरेको';

  @override
  String get fullSchedule => 'पूरा तालिका';

  @override
  String get allDone => 'सबै खोप पूरा भयो!';

  @override
  String allDoneDesc(String name) {
    return '$nameले राष्ट्रिय तालिकाका सबै खोप लगाइसक्यो।';
  }

  @override
  String get noChildrenYet => 'अहिलेसम्म बच्चा थपिएको छैन';

  @override
  String get noChildrenDesc =>
      'पूरा खोप तालिका र रिमाइन्डरका लागि बच्चा थप्नुहोस्।';

  @override
  String get markAsGiven => 'लगाएको भनी चिन्ह लगाउनुहोस्';

  @override
  String get messages => 'सन्देश';

  @override
  String get notifications => 'सूचना';

  @override
  String ageWeeks(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString हप्ता';
  }

  @override
  String ageMonths(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString महिना';
  }

  @override
  String ageYears(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString वर्ष';
  }

  @override
  String ageDays(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString दिन';
  }

  @override
  String get navHome => 'गृहपृष्ठ';

  @override
  String get navSchedule => 'तालिका';

  @override
  String get navChildren => 'बच्चाहरू';

  @override
  String get navProfile => 'प्रोफाइल';

  @override
  String get navToday => 'आज';

  @override
  String get navSessions => 'सत्र';

  @override
  String get navReports => 'रिपोर्ट';

  @override
  String scheduleOf(String name) {
    return '$nameको खोप तालिका';
  }

  @override
  String get filterAll => 'सबै';

  @override
  String get filterDue => 'बाँकी';

  @override
  String get filterDone => 'लगाइसकेको';

  @override
  String givenOn(String date) {
    return '$date मा लगाइयो';
  }

  @override
  String get markedByYou => 'तपाईंले चिन्ह लगाउनुभयो';

  @override
  String get markedByParent => 'अभिभावकले चिन्ह लगाएको';

  @override
  String verifiedBy(String name) {
    return '$nameले प्रमाणित गर्नुभयो';
  }

  @override
  String get due => 'बाँकी';

  @override
  String get overdue => 'ढिला';

  @override
  String get legend =>
      'गाढा हरियो = स्वास्थ्य चौकीले रेकर्ड गरेको। हल्का हरियो = तपाईंले चिन्ह लगाएको। नेपालको राष्ट्रिय खोप कार्यक्रममा आधारित।';

  @override
  String get nothingHere => 'यहाँ केही छैन';

  @override
  String get waitingSync => 'सिंक हुन बाँकी';

  @override
  String markTitle(String age) {
    return '$ageको खोप लगाएको भनी चिन्ह लगाउनुहोस्';
  }

  @override
  String markSubtitle(String name, String date) {
    return '$name · $date मा बाँकी';
  }

  @override
  String get dateGiven => 'लगाएको मिति';

  @override
  String get todaySuffix => '(आज)';

  @override
  String get whereGiven => 'कहाँ लगाइयो?';

  @override
  String get otherPlace => 'अन्यत्र';

  @override
  String get addPhoto => 'खोप कार्डको फोटो थप्नुहोस्';

  @override
  String get addPhotoDesc =>
      'ऐच्छिक — स्वास्थ्यकर्मीलाई प्रमाणित गर्न सजिलो हुन्छ';

  @override
  String get markNote =>
      'स्वास्थ्यकर्मीले प्रमाणित नगरेसम्म यो \"तपाईंले चिन्ह लगाउनुभयो\" भनेर देखिन्छ। चाहिए पूर्ववत् गर्न सक्नुहुन्छ।';

  @override
  String get saveAsGiven => 'लगाएको भनी सेभ गर्नुहोस्';

  @override
  String get cancel => 'रद्द गर्नुहोस्';

  @override
  String savedAsGiven(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString खोप लगाएको भनी चिन्ह लगाइयो';
  }

  @override
  String get savedOffline => 'यो फोनमा सेभ भयो। इन्टरनेट आएपछि सिंक हुन्छ।';

  @override
  String get undo => 'पूर्ववत्';

  @override
  String get undone => 'चिन्ह हटाइयो';

  @override
  String get selectAtLeastOne => 'कम्तीमा एउटा खोप छान्नुहोस्';

  @override
  String get undoMark => '\"लगाएको\" चिन्ह हटाउनुहोस्';

  @override
  String get photoNotAvailable =>
      'फोटो अपलोड पछिल्लो संस्करणमा आउँछ। अर्को पटक कागजी कार्ड देखाउनुहोस्।';

  @override
  String get notificationsTitle => 'सूचनाहरू';

  @override
  String get settings => 'सेटिङ';

  @override
  String get today => 'आज';

  @override
  String get earlier => 'पहिले';

  @override
  String get markAllRead => 'सबै पढेको बनाउनुहोस्';

  @override
  String get noNotifications => 'अहिलेसम्म सूचना छैन';

  @override
  String get noNotificationsDesc =>
      'रिमाइन्डर र स्वास्थ्य चौकीका सूचना यहाँ देखिन्छन्।';

  @override
  String get reminders => 'रिमाइन्डर';

  @override
  String remindersSubtitle(String name, String more) {
    return '$name र $moreका लागि';
  }

  @override
  String get whenToRemind => 'कहिले सम्झाउने';

  @override
  String daysBefore(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString दिन अगाडि',
      one: '१ दिन अगाडि',
    );
    return '$_temp0';
  }

  @override
  String get onTheDay => 'खोपकै दिन';

  @override
  String get atTime => 'बिहान ८:००';

  @override
  String get howToRemind => 'कसरी सम्झाउने';

  @override
  String get appNotification => 'एप सूचना';

  @override
  String smsTo(String phone) {
    return '$phone मा SMS';
  }

  @override
  String get smsWorksOffline => 'जुनसुकै फोनमा, इन्टरनेट नचाहिने';

  @override
  String get reminderLanguage => 'रिमाइन्डरको भाषा';

  @override
  String get smsPreview => 'SMS को नमुना';

  @override
  String get settingsSaved => 'सेभ भयो';

  @override
  String get myChildren => 'मेरा बच्चाहरू';

  @override
  String linkedTo(String phone) {
    return '$phone सँग जोडिएको';
  }

  @override
  String nextDoseIn(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'अर्को खोप $countString दिनमा',
      one: 'अर्को खोप भोलि',
      zero: 'अर्को खोप आज',
    );
    return '$_temp0';
  }

  @override
  String dosesOverdue(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString खोप ढिला';
  }

  @override
  String get allDosesDone => 'सबै खोप पूरा';

  @override
  String get childrenAutoLink =>
      'स्वास्थ्य चौकीले यो नम्बरमा दर्ता गरेका बच्चा यहाँ आफैं देखिन्छन्।';

  @override
  String get healthPostsNear => 'नजिकका स्वास्थ्य चौकी';

  @override
  String get basedOnLocation => 'तपाईंको वडाअनुसार';

  @override
  String get yourHealthPost => 'तपाईंको स्वास्थ्य चौकी';

  @override
  String get otherHealthPosts => 'नजिकका अन्य स्वास्थ्य चौकी';

  @override
  String get registered => 'दर्ता भएको';

  @override
  String vaccination(String days) {
    return 'खोप: $days';
  }

  @override
  String nextSession(String when) {
    return 'अर्को सत्र: $when';
  }

  @override
  String get getDirections => 'बाटो हेर्नुहोस्';

  @override
  String get call => 'फोन';

  @override
  String kmAway(String km) {
    return '$km कि.मी.';
  }

  @override
  String ward(String n) {
    return 'वडा $n';
  }

  @override
  String get searchHealthPosts => 'नाम वा नगरपालिकाले खोज्नुहोस्';

  @override
  String get useMyHealthPost => 'मेरो स्वास्थ्य चौकी बनाउनुहोस्';

  @override
  String get profile => 'प्रोफाइल';

  @override
  String get parentLabel => 'अभिभावक';

  @override
  String get myHealthPost => 'मेरो स्वास्थ्य चौकी';

  @override
  String get remindersMenu => 'रिमाइन्डर';

  @override
  String remindersValue(String days) {
    return '$days दिन अगाडि · एप + SMS';
  }

  @override
  String get language => 'भाषा';

  @override
  String get privacyData => 'गोपनीयता र डाटा';

  @override
  String get privacyDataValue => 'मेरो स्वास्थ्य चौकीसँग मात्र';

  @override
  String get logout => 'लगआउट';

  @override
  String get logoutConfirm => 'खोपबाट लगआउट गर्ने?';

  @override
  String get editName => 'नाम बदल्नुहोस्';

  @override
  String get save => 'सेभ गर्नुहोस्';

  @override
  String appVersion(String version) {
    return 'खोप $version';
  }

  @override
  String childrenCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString बच्चा',
      zero: 'बच्चा छैन',
    );
    return '$_temp0';
  }

  @override
  String get chatWithHealthPost => 'स्वास्थ्य चौकीसँग कुरा गर्नुहोस्';

  @override
  String get chatOnlyNote =>
      'यहाँ तपाईंको स्वास्थ्य चौकीले मात्र सन्देश पठाउन सक्छ। अपरिचितसँग नम्बर साझा नगर्नुहोस्।';

  @override
  String get typeMessage => 'सन्देश लेख्नुहोस्…';

  @override
  String get send => 'पठाउनुहोस्';

  @override
  String get noMessages => 'अहिलेसम्म सन्देश छैन';

  @override
  String get noMessagesDesc => 'स्वास्थ्य चौकीले यहाँ जानकारी पठाउन सक्छ।';

  @override
  String get quickWillBeThere => 'हामी आउँछौं';

  @override
  String get quickChangeTime => 'समय बदल्न';

  @override
  String get quickPleaseCall => 'मलाई फोन गर्नुहोस्';

  @override
  String vaccineCardOf(String name) {
    return '$nameको खोप कार्ड';
  }

  @override
  String cardSubtitle(String date, String post) {
    return 'जन्म $date · $post';
  }

  @override
  String allUpToDate(String age) {
    return '$ageसम्मका सबै खोप पूरा';
  }

  @override
  String verifiedCount(String verified, String marked) {
    return '$verified प्रमाणित · $marked अभिभावकले चिन्ह लगाएको';
  }

  @override
  String get shareCard => 'खोप कार्ड साझा गर्नुहोस् (PDF)';

  @override
  String lot(String n) {
    return 'लट $n';
  }

  @override
  String get notGivenYet => 'अहिलेसम्म लगाइएको छैन';

  @override
  String hpDashboardGreeting(String name) {
    return 'नमस्ते, $name';
  }

  @override
  String get statOverdue => 'ढिला';

  @override
  String get statDueWeek => 'यो हप्ता';

  @override
  String get statToVerify => 'प्रमाणित गर्न';

  @override
  String tabOverdue(String n) {
    return 'ढिला ($n)';
  }

  @override
  String tabDue(String n) {
    return 'बाँकी ($n)';
  }

  @override
  String tabVerify(String n) {
    return 'प्रमाणित ($n)';
  }

  @override
  String get sms => 'SMS';

  @override
  String get markGiven => 'लगाइयो';

  @override
  String get verify => 'प्रमाणित';

  @override
  String motherOf(String name) {
    return 'आमा: $name';
  }

  @override
  String guardianOf(String relation, String name) {
    return '$relation: $name';
  }

  @override
  String get recordDose => 'खोप रेकर्ड';

  @override
  String get nobodyOverdue => 'कोही पनि ढिला छैन';

  @override
  String get nobodyOverdueDesc =>
      'राम्रो काम — तपाईंको क्षेत्रका सबै बच्चा समयमै छन्।';

  @override
  String get nobodyDue => 'यो हप्ता कुनै खोप बाँकी छैन';

  @override
  String get nothingToVerify => 'प्रमाणित गर्न कुनै रिपोर्ट छैन';

  @override
  String get nothingToVerifyDesc =>
      'अभिभावकले खोप लगाएको भनी चिन्ह लगाएपछि यहाँ देखिन्छ।';

  @override
  String staffRequestsBanner(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString कर्मचारी अनुरोध बाँकी';
  }

  @override
  String markedGivenOn(String date) {
    return '$date मा लगाएको भनियो';
  }

  @override
  String get contactParent => 'अभिभावकलाई सम्पर्क';

  @override
  String callParent(String name) {
    return '$nameलाई फोन गर्नुहोस्';
  }

  @override
  String get smsTemplate => 'SMS नमुना';

  @override
  String get nepaliText => 'नेपाली';

  @override
  String get englishText => 'English';

  @override
  String get sendSms => 'SMS पठाउनुहोस्';

  @override
  String get openSmsApp => 'SMS एपमा खोल्नुहोस्';

  @override
  String get smsSent => 'SMS पठाइयो';

  @override
  String lastContacted(String when) {
    return 'पछिल्लो SMS $when';
  }

  @override
  String get dueVaccines => 'बाँकी खोप';

  @override
  String get verifyReport => 'अभिभावकको रिपोर्ट प्रमाणित';

  @override
  String reportedBy(String name) {
    return '$nameले लगाएको भनी चिन्ह लगाउनुभयो';
  }

  @override
  String get checkCard =>
      'प्रमाणित गर्नु अघि बच्चाको कार्ड वा रजिस्टर हेर्नुहोस्।';

  @override
  String get lotNumber => 'लट नम्बर';

  @override
  String get optional => 'ऐच्छिक';

  @override
  String verifyDoses(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString खोप प्रमाणित गर्नुहोस्';
  }

  @override
  String get notGiven => 'लगाइएको छैन';

  @override
  String get notGivenReason => 'अभिभावकलाई कारण बताउनुहोस् (ऐच्छिक)';

  @override
  String get verified => 'प्रमाणित भयो';

  @override
  String get reportRejected => 'रिपोर्ट अभिभावकलाई फिर्ता पठाइयो';

  @override
  String get recordADose => 'खोप रेकर्ड गर्नुहोस्';

  @override
  String recordFor(String name, String age) {
    return '$name · $age';
  }

  @override
  String get dueToday => 'अहिले बाँकी';

  @override
  String recordDoses(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString खोप रेकर्ड गर्नुहोस्';
  }

  @override
  String get recorded => 'रेकर्ड भयो';

  @override
  String get alreadyRecorded => 'पहिल्यै रेकर्ड भएको';

  @override
  String get registerChild => 'बच्चा दर्ता गर्नुहोस्';

  @override
  String get registerChildIntro =>
      'अभिभावकलाई SMS जान्छ र खोप एप खोल्दा यो बच्चा देखिन्छ।';

  @override
  String get parentName => 'अभिभावकको नाम';

  @override
  String get parentPhone => 'अभिभावकको मोबाइल नम्बर';

  @override
  String get sendInvite => 'अभिभावकलाई SMS निमन्त्रणा पठाउनुहोस्';

  @override
  String get dosesGivenBefore => 'पहिल्यै लगाएका खोप';

  @override
  String get registerSave => 'बच्चा दर्ता गर्नुहोस्';

  @override
  String childRegistered(String name) {
    return '$name दर्ता भयो';
  }

  @override
  String get staffRequests => 'कर्मचारी अनुरोध';

  @override
  String staffRequestsSubtitle(String post) {
    return '$post · तपाईं इन्चार्ज हुनुहुन्छ';
  }

  @override
  String pendingTab(String n) {
    return 'बाँकी ($n)';
  }

  @override
  String activeTab(String n) {
    return 'सक्रिय कर्मचारी ($n)';
  }

  @override
  String get pending => 'बाँकी';

  @override
  String get decline => 'अस्वीकार';

  @override
  String get approve => 'स्वीकार';

  @override
  String get removeAccess => 'पहुँच हटाउनुहोस्';

  @override
  String requestedAt(String when) {
    return '$when मा अनुरोध';
  }

  @override
  String get staffInfo =>
      'स्वीकृत कर्मचारीले यस स्वास्थ्य चौकीका बच्चाको रेकर्ड हेर्न र अद्यावधिक गर्न सक्छन्। सक्रिय कर्मचारीबाट जुनसुकै बेला पहुँच हटाउन सक्नुहुन्छ।';

  @override
  String get noPendingRequests => 'कुनै अनुरोध बाँकी छैन';

  @override
  String get noPendingDesc =>
      'कर्मचारी जोडिन स्वास्थ्य चौकीको कोड साझा गर्नुहोस्।';

  @override
  String get roleFchv => 'म.स्वा.स्व.से.';

  @override
  String get roleFchvLong => 'FCHV (महिला स्वास्थ्य स्वयंसेविका)';

  @override
  String get roleHealthWorker => 'स्वास्थ्यकर्मी';

  @override
  String get roleInCharge => 'इन्चार्ज';

  @override
  String approvedMsg(String name) {
    return '$nameले अब रेकर्ड हेर्न सक्नुहुन्छ';
  }

  @override
  String get declinedMsg => 'अनुरोध अस्वीकार गरियो';

  @override
  String get children => 'बच्चाहरू';

  @override
  String childrenSubtitle(String count, String post) {
    return '$count बच्चा · $post';
  }

  @override
  String get searchChildren => 'बच्चा, अभिभावक वा फोन खोज्नुहोस्';

  @override
  String get filterOverdue => 'ढिला';

  @override
  String get filterUpToDate => 'समयमै';

  @override
  String get filterToVerify => 'प्रमाणित गर्न';

  @override
  String get noChildrenFound => 'कुनै बच्चा भेटिएन';

  @override
  String get noChildrenFoundDesc =>
      'अर्को नाम खोज्नुहोस् वा नयाँ बच्चा दर्ता गर्नुहोस्।';

  @override
  String get upToDate => 'समयमै';

  @override
  String get childProfile => 'बच्चाको प्रोफाइल';

  @override
  String get callGuardian => 'फोन';

  @override
  String dosesSummary(String done, String total, String verified) {
    return '$total मध्ये $done खोप · $verified प्रमाणित';
  }

  @override
  String get joinHealthPost => 'आफ्नो स्वास्थ्य चौकीमा जोडिनुहोस्';

  @override
  String get joinIntro =>
      'इन्चार्जले दिएको कोड लेख्नुहोस्। बच्चाको रेकर्ड हेर्नु अघि उहाँले तपाईंको अनुरोध स्वीकार गर्नुहुन्छ।';

  @override
  String get yourFullName => 'तपाईंको पूरा नाम';

  @override
  String get healthPostCode => 'स्वास्थ्य चौकी कोड';

  @override
  String get noCode => 'कोड छैन? ६ अक्षरको कोडका लागि इन्चार्जलाई सोध्नुहोस्।';

  @override
  String get yourRole => 'तपाईंको भूमिका';

  @override
  String get wardYouCover => 'तपाईंले हेर्ने वडा';

  @override
  String get sendRequest => 'अनुरोध पठाउनुहोस्';

  @override
  String get codeNotFound => 'यो कोडको कुनै स्वीकृत स्वास्थ्य चौकी छैन';

  @override
  String get orRegister => 'तपाईं इन्चार्ज हो? स्वास्थ्य चौकी दर्ता गर्नुहोस्';

  @override
  String get requestSent => 'अनुरोध पठाइयो';

  @override
  String get waitingApproval => 'स्वीकृतिको प्रतीक्षामा';

  @override
  String waitingIntro(String post) {
    return 'तपाईंको अनुरोध $postका इन्चार्जलाई पठाइयो। उहाँले खोप एपबाट स्वीकार गर्नुहुन्छ।';
  }

  @override
  String get phoneVerified => 'फोन नम्बर प्रमाणित भयो';

  @override
  String get requestSentStep => 'इन्चार्जलाई अनुरोध पठाइयो';

  @override
  String get approvedByInCharge => 'इन्चार्जबाट स्वीकृत';

  @override
  String get usuallyDay => 'प्रायः एक दिनभित्र';

  @override
  String get waitingInfo =>
      'स्वीकृत नभएसम्म तपाईंले कुनै बच्चाको रेकर्ड हेर्न सक्नुहुन्न। यसले परिवारको स्वास्थ्य जानकारी सुरक्षित राख्छ।';

  @override
  String get checkAgain => 'फेरि जाँच्नुहोस्';

  @override
  String get callHealthPost => 'स्वास्थ्य चौकीमा फोन गर्नुहोस्';

  @override
  String get stillPending => 'अझै स्वीकृत भएको छैन';

  @override
  String get requestDeclined => 'तपाईंको अनुरोध अस्वीकार भयो';

  @override
  String get requestDeclinedDesc =>
      'इन्चार्जसँग कोड जाँचेर फेरि प्रयास गर्नुहोस्।';

  @override
  String get tryAgain => 'फेरि प्रयास गर्नुहोस्';

  @override
  String get registerHealthPost => 'स्वास्थ्य चौकी दर्ता गर्नुहोस्';

  @override
  String get forInCharge => 'स्वास्थ्य चौकी इन्चार्जका लागि';

  @override
  String get registerIntro =>
      'स्वास्थ्य चौकी खोपमा सुरु हुनु अघि हामी यी विवरण जाँच्छौं।';

  @override
  String get hpName => 'स्वास्थ्य चौकीको नाम';

  @override
  String get hpNameHint => 'जस्तै: वडा ५ स्वास्थ्य चौकी';

  @override
  String get district => 'जिल्ला';

  @override
  String get municipality => 'नगरपालिका/गाउँपालिका';

  @override
  String get municipalityHint => 'जस्तै: टोखा';

  @override
  String get wardNo => 'वडा नं.';

  @override
  String get facilityCode => 'संस्था कोड';

  @override
  String get facilityCodeHint => 'आधिकारिक संस्था कोड';

  @override
  String get yourNameInCharge => 'तपाईंको नाम (इन्चार्ज)';

  @override
  String get inChargeHint => 'जस्तै: हरिप्रसाद अधिकारी';

  @override
  String get hpPhone => 'स्वास्थ्य चौकीको फोन';

  @override
  String get vaccinationDays => 'खोप दिने दिन र समय';

  @override
  String get vaccinationDaysHint => 'जस्तै: आइत–शुक्र, १० – २ बजे';

  @override
  String get photoLetter => 'आधिकारिक पत्र वा कर्मचारी परिचयपत्रको फोटो';

  @override
  String get photoLetterDesc =>
      'तपाईं यस स्वास्थ्य चौकीको इन्चार्ज हो भन्ने देखाउँछ';

  @override
  String get select => 'छान्नुहोस्';

  @override
  String get submitReview => 'जाँचका लागि पठाउनुहोस्';

  @override
  String get applicationSent => 'आवेदन पठाइयो';

  @override
  String get checkingPost => 'हामी तपाईंको स्वास्थ्य चौकी जाँच्दैछौं';

  @override
  String get checkingIntro =>
      'खोप टोलीले स्वास्थ्य चौकी वा नगरपालिकाको स्वास्थ्य शाखासँग पुष्टि गर्छ। प्रायः १–२ कार्यदिन लाग्छ।';

  @override
  String get detailsSubmitted => 'विवरण पठाइयो';

  @override
  String get facilityCodeGiven => 'संस्था कोड दिइयो';

  @override
  String get verifiedByKhop => 'खोप टोलीबाट प्रमाणित';

  @override
  String get workingDays => '१–२ कार्यदिन';

  @override
  String get inReview => 'जाँच हुँदै';

  @override
  String get smsWhenApproved =>
      'स्वास्थ्य चौकी स्वीकृत हुनासाथ हामी SMS पठाउँछौं।';

  @override
  String get editDetails => 'खोपलाई सम्पर्क गर्नुहोस्';

  @override
  String get rejectedTitle => 'दर्ता स्वीकृत भएन';

  @override
  String postOnKhop(String post) {
    return '$post खोपमा छ';
  }

  @override
  String get shareCodeIntro =>
      'तपाईं इन्चार्ज हुनुहुन्छ। स्वयंसेविका र कर्मचारी जोडिन यो कोड साझा गर्नुहोस्।';

  @override
  String get copy => 'कपी';

  @override
  String get copied => 'कोड कपी भयो';

  @override
  String get shareBySms => 'SMS बाट साझा';

  @override
  String get step1 =>
      'कर्मचारीले “स्वास्थ्य चौकीमा जोडिनुहोस्” मा यो कोड लेख्छन्';

  @override
  String get step2 => 'उनीहरूको अनुरोध कर्मचारी अनुरोधमा देखिन्छ';

  @override
  String get step3 => 'तपाईंले स्वीकार गरेपछि उनीहरूले रेकर्ड हेर्न सक्छन्';

  @override
  String get goDashboard => 'ड्यासबोर्डमा जानुहोस्';

  @override
  String get reviewRequests => 'कर्मचारी अनुरोध हेर्नुहोस्';

  @override
  String shareCodeSms(String post, String code) {
    return 'कोड $code प्रयोग गरी खोपमा $postमा जोडिनुहोस्। खोप एप डाउनलोड गरी \"स्वास्थ्य चौकी\" छान्नुहोस्।';
  }

  @override
  String get sessions => 'खोप सत्र';

  @override
  String sessionsSubtitle(String post) {
    return '$post';
  }

  @override
  String get upcomingSessions => 'आउँदै गरेका';

  @override
  String get pastSessions => 'बितेका';

  @override
  String get addSession => 'सत्र थप्नुहोस्';

  @override
  String expectedChildren(String count) {
    return '$count बच्चा अपेक्षित';
  }

  @override
  String get notifyParents => 'अभिभावकलाई सूचना दिनुहोस्';

  @override
  String parentsNotified(String count) {
    return '$count अभिभावकलाई सूचना दिइयो';
  }

  @override
  String get place => 'स्थान';

  @override
  String get startTime => 'सुरु';

  @override
  String get endTime => 'अन्त्य';

  @override
  String get date => 'मिति';

  @override
  String get noSessions => 'कुनै सत्र तय गरिएको छैन';

  @override
  String get noSessionsDesc =>
      'अभिभावकले रिमाइन्डर पाउन अर्को खोप दिवस थप्नुहोस्।';

  @override
  String get reports => 'रिपोर्ट';

  @override
  String get reportsMonth => 'मासिक रिपोर्ट';

  @override
  String get dosesGiven => 'लगाइएका खोप';

  @override
  String get coverage => 'पूर्ण खोप (१२–२३ महिना)';

  @override
  String get byVaccine => 'खोपअनुसार';

  @override
  String get dropout => 'पेन्टा १ → पेन्टा ३ ड्रपआउट';

  @override
  String get shareReport => 'रिपोर्ट साझा गर्नुहोस्';

  @override
  String get childrenRegistered => 'दर्ता भएका बच्चा';

  @override
  String get hpMessages => 'सन्देश';

  @override
  String get noConversations => 'अहिलेसम्म कुराकानी छैन';

  @override
  String get errorGeneric => 'केही गडबड भयो। फेरि प्रयास गर्नुहोस्।';

  @override
  String get errorNetwork => 'इन्टरनेट छैन। सेभ गरिएको डाटा देखाइँदैछ।';

  @override
  String get errorOffline => 'तपाईं अफलाइन हुनुहुन्छ';

  @override
  String get retry => 'फेरि प्रयास';

  @override
  String get loading => 'लोड हुँदैछ…';

  @override
  String showingSaved(String when) {
    return 'अफलाइन — $when को सेभ गरिएको डाटा';
  }

  @override
  String get sessionExpired => 'कृपया फेरि लगइन गर्नुहोस्';

  @override
  String pendingSync(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString परिवर्तन सिंक हुन बाँकी';
  }

  @override
  String get synced => 'सबै परिवर्तन सिंक भयो';

  @override
  String get yes => 'हो';

  @override
  String get no => 'होइन';

  @override
  String get done => 'भयो';

  @override
  String get close => 'बन्द';

  @override
  String get back => 'पछाडि';

  @override
  String get admin => 'एड्मिन';

  @override
  String get adminApprovals => 'स्वास्थ्य चौकी स्वीकृति';

  @override
  String get noPendingPosts => 'जाँच्न बाँकी कुनै स्वास्थ्य चौकी छैन';

  @override
  String wasDue(String date) {
    return '$date मा बाँकी थियो';
  }

  @override
  String get givenToday => 'आज लगाइएको';

  @override
  String get tplOverdue => 'ढिला भएको सम्झना';

  @override
  String get tplSession => 'खोप दिवस';

  @override
  String get tplOwn => 'आफैं लेख्छु';

  @override
  String get onlyStaffSee =>
      'यो नम्बर तपाईंको स्वास्थ्य चौकीका स्वीकृत कर्मचारीले मात्र देख्न सक्छन्।';

  @override
  String get needsCheck => 'जाँच्न बाँकी';

  @override
  String reportedOn(String when) {
    return '$when मा रिपोर्ट गरियो';
  }

  @override
  String get reportedAsGiven => 'लगाएको भनी रिपोर्ट';

  @override
  String get where => 'कहाँ';

  @override
  String get photoFromParent => 'अभिभावकले पठाएको खोप कार्डको फोटो';

  @override
  String get noPhoto => 'फोटो छैन';

  @override
  String get onceVerified =>
      'प्रमाणित भएपछि अभिभावकले यी खोप पूर्ववत् गर्न सक्दैनन्।';

  @override
  String get dosesGivenToday => 'आज लगाइएका खोप';

  @override
  String get lotHint => 'जस्तै: B2309';

  @override
  String saveDoses(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString खोप सेभ गर्नुहोस्';
  }

  @override
  String get searchChildParent => 'बच्चा वा अभिभावकको नाम खोज्नुहोस्';

  @override
  String get pickChildFirst => 'पहिले बच्चा खोजेर छान्नुहोस्';

  @override
  String get registerSendInvite => 'दर्ता गरी निमन्त्रणा पठाउनुहोस्';

  @override
  String get numberLinksInfo =>
      'यो नम्बरले बच्चालाई अभिभावकको खोप एपसँग जोड्छ। हामी उहाँलाई लगइन गर्न SMS निमन्त्रणा पठाउँछौं।';

  @override
  String get usesApp => 'खोप एप चलाउनुहुन्छ';

  @override
  String get noApp => 'SMS मात्र';

  @override
  String get chat => 'कुराकानी';

  @override
  String get vaccineSchedule => 'खोप तालिका';

  @override
  String dueOn(String date) {
    return '$date मा';
  }

  @override
  String registeredCount(String post, String count) {
    return '$post · $count दर्ता';
  }

  @override
  String get reasonOptional => 'कारण (ऐच्छिक)';

  @override
  String get smsAllParents => 'सबै अभिभावकलाई SMS';

  @override
  String get viewList => 'सूची हेर्नुहोस्';

  @override
  String get planned => 'तय भएको';

  @override
  String childrenDue(String count) {
    return '$count बच्चा बाँकी';
  }

  @override
  String get thisMonth => 'यो महिना';

  @override
  String get lastMonth => 'गत महिना';

  @override
  String get completed => 'पूरा भएका';

  @override
  String get downloadReport => 'मासिक रिपोर्ट डाउनलोड (PDF)';
}
