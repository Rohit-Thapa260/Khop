// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Khop';

  @override
  String get tagline => 'Every vaccine, on time — for every child.';

  @override
  String get taglineNe => 'तपाईंको बच्चाको खोप, समयमै';

  @override
  String get loginIntro =>
      'Reminders, a digital vaccine card and your nearest health post.';

  @override
  String get languageNepali => 'नेपाली';

  @override
  String get languageEnglish => 'English';

  @override
  String get continueAs => 'Continue as';

  @override
  String get roleParent => 'Parent / guardian';

  @override
  String get roleParentDesc => 'Track your child\'s vaccines and get reminders';

  @override
  String get roleStaff => 'Health post / FCHV';

  @override
  String get roleStaffDesc =>
      'Record doses and follow up with families in your ward';

  @override
  String get hpNotOnKhop => 'Health post not on Khop yet?';

  @override
  String get registerIt => 'Register it';

  @override
  String get mobileNumber => 'Mobile number';

  @override
  String get sendOtp => 'Send OTP';

  @override
  String get termsPrefix => 'By continuing you agree to the';

  @override
  String get terms => 'Terms';

  @override
  String get and => 'and';

  @override
  String get privacyPolicy => 'Privacy Policy';

  @override
  String get phoneInvalid =>
      'Enter a mobile number: 98 or 97 followed by 8 digits';

  @override
  String get verifyNumber => 'Verify your number';

  @override
  String get enterCode => 'Enter the 6-digit code';

  @override
  String sentTo(String phone) {
    return 'Sent by SMS to $phone';
  }

  @override
  String get changeNumber => 'Change number';

  @override
  String resendIn(String time) {
    return 'Didn\'t get it? Resend code in $time';
  }

  @override
  String get resendNow => 'Didn\'t get it? Resend code';

  @override
  String get codeResent => 'A new code is on its way';

  @override
  String get yourCode => 'Your verification code';

  @override
  String get codeAlsoSentBySms => 'Also sent by SMS to this number.';

  @override
  String get useCode => 'Use code';

  @override
  String get verifyContinue => 'Verify & continue';

  @override
  String get demoHint => 'Demo numbers use code 123456';

  @override
  String get yourChildsRecord => 'Your child\'s record';

  @override
  String get weFoundYourChild => 'We found your child';

  @override
  String foundIntro(String post, String phone) {
    return '$post registered a child with your number, $phone.';
  }

  @override
  String foundIntroMany(int count, String phone) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'A health post registered $countString children with your number, $phone.';
  }

  @override
  String recordedCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString doses recorded';
  }

  @override
  String get bcgRecorded => 'BCG recorded';

  @override
  String registeredBy(String name) {
    return 'Registered by $name';
  }

  @override
  String get isThisYourChild => 'Is this your child?';

  @override
  String get yesMyChild => 'Yes, this is my child';

  @override
  String get noAddMyself => 'No — add my child myself';

  @override
  String get wrongDetails =>
      'Wrong details? Your health post can correct them.';

  @override
  String get boy => 'Boy';

  @override
  String get girl => 'Girl';

  @override
  String bornOn(String date) {
    return 'Born $date';
  }

  @override
  String get addChild => 'Add a child';

  @override
  String get addChildIntro =>
      'We\'ll build the full vaccine schedule from the date of birth.';

  @override
  String get childsName => 'Child\'s name';

  @override
  String get childsNameHint => 'e.g. Aarav';

  @override
  String get dateOfBirth => 'Date of birth';

  @override
  String get bs => 'BS';

  @override
  String get ad => 'AD';

  @override
  String get year => 'Year';

  @override
  String get month => 'Month';

  @override
  String get day => 'Day';

  @override
  String get pickDate => 'Pick a date';

  @override
  String get sex => 'Sex';

  @override
  String get healthPost => 'Health post';

  @override
  String get selectHealthPost => 'Select your health post';

  @override
  String get noHealthPostYet => 'I don\'t know yet';

  @override
  String get someGiven => 'Some vaccines already given';

  @override
  String get someGivenDesc => 'You can tick them off from the paper card next';

  @override
  String get whichGiven => 'Which vaccines did your child already get?';

  @override
  String get createCard => 'Create vaccine card';

  @override
  String get required => 'Required';

  @override
  String get dobFuture => 'The date of birth cannot be in the future';

  @override
  String get dobTooOld => 'Khop is for children under 5';

  @override
  String get relation => 'You are the child\'s';

  @override
  String get mother => 'Mother';

  @override
  String get father => 'Father';

  @override
  String get guardian => 'Guardian';

  @override
  String get yourName => 'Your name';

  @override
  String get namaste => 'Namaste,';

  @override
  String get nextDue => 'Next due';

  @override
  String inDays(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'In $countString days',
      one: 'Tomorrow',
      zero: 'Today',
    );
    return '$_temp0';
  }

  @override
  String daysLate(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString days late',
      one: '1 day late',
    );
    return '$_temp0';
  }

  @override
  String visitVaccines(String age) {
    return '$age vaccines';
  }

  @override
  String get birthVaccines => 'Birth vaccines';

  @override
  String get directions => 'Directions';

  @override
  String get remindMe => 'Remind me';

  @override
  String get vaccineCard => 'Vaccine card';

  @override
  String dosesOf(String done, String total) {
    return '$done of $total doses';
  }

  @override
  String get allOnTime => 'All doses on time so far';

  @override
  String overdueCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString doses are overdue',
      one: '1 dose is overdue',
    );
    return '$_temp0';
  }

  @override
  String waitingVerify(String count) {
    return '$count marked by you, waiting for the health post';
  }

  @override
  String get comingUp => 'Coming up';

  @override
  String get fullSchedule => 'Full schedule';

  @override
  String get allDone => 'All vaccines done!';

  @override
  String allDoneDesc(String name) {
    return '$name has every dose in the national schedule.';
  }

  @override
  String get noChildrenYet => 'No children yet';

  @override
  String get noChildrenDesc =>
      'Add your child to get their full vaccine schedule and reminders.';

  @override
  String get markAsGiven => 'Mark as given';

  @override
  String get messages => 'Messages';

  @override
  String get notifications => 'Notifications';

  @override
  String ageWeeks(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString wks',
      one: '1 wk',
    );
    return '$_temp0';
  }

  @override
  String ageMonths(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString months',
      one: '1 month',
    );
    return '$_temp0';
  }

  @override
  String ageYears(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString yrs',
      one: '1 yr',
    );
    return '$_temp0';
  }

  @override
  String ageDays(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get navHome => 'Home';

  @override
  String get navSchedule => 'Schedule';

  @override
  String get navChildren => 'Children';

  @override
  String get navProfile => 'Profile';

  @override
  String get navToday => 'Today';

  @override
  String get navSessions => 'Sessions';

  @override
  String get navReports => 'Reports';

  @override
  String scheduleOf(String name) {
    return '$name\'s schedule';
  }

  @override
  String get filterAll => 'All';

  @override
  String get filterDue => 'Due';

  @override
  String get filterDone => 'Done';

  @override
  String givenOn(String date) {
    return 'Given $date';
  }

  @override
  String get markedByYou => 'Marked by you';

  @override
  String get markedByParent => 'Marked by parent';

  @override
  String verifiedBy(String name) {
    return 'Verified by $name';
  }

  @override
  String get due => 'due';

  @override
  String get overdue => 'overdue';

  @override
  String get legend =>
      'Solid green = recorded by a health post. Light green = marked by you. Based on Nepal\'s National Immunization Programme.';

  @override
  String get nothingHere => 'Nothing here';

  @override
  String get waitingSync => 'Waiting to sync';

  @override
  String markTitle(String age) {
    return 'Mark $age vaccines as given';
  }

  @override
  String markSubtitle(String name, String date) {
    return '$name · Due $date';
  }

  @override
  String get dateGiven => 'Date given';

  @override
  String get todaySuffix => '(today)';

  @override
  String get whereGiven => 'Where was it given?';

  @override
  String get otherPlace => 'Somewhere else';

  @override
  String get addPhoto => 'Add photo of vaccine card';

  @override
  String get addPhotoDesc => 'Optional — helps the health worker verify';

  @override
  String get markNote =>
      'This will show as \"Marked by you\" until a health worker verifies it. You can undo it if needed.';

  @override
  String get saveAsGiven => 'Save as given';

  @override
  String get cancel => 'Cancel';

  @override
  String savedAsGiven(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString doses marked as given',
      one: '1 dose marked as given',
    );
    return '$_temp0';
  }

  @override
  String get savedOffline =>
      'Saved on this phone. It will sync when you are online.';

  @override
  String get undo => 'Undo';

  @override
  String get undone => 'Mark undone';

  @override
  String get selectAtLeastOne => 'Select at least one vaccine';

  @override
  String get undoMark => 'Undo \"marked as given\"';

  @override
  String get photoNotAvailable =>
      'Photo upload will come in a later version. Show the paper card at your next visit.';

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String get settings => 'Settings';

  @override
  String get today => 'Today';

  @override
  String get earlier => 'Earlier';

  @override
  String get markAllRead => 'Mark all as read';

  @override
  String get noNotifications => 'No notifications yet';

  @override
  String get noNotificationsDesc =>
      'Reminders and updates from your health post will appear here.';

  @override
  String get reminders => 'Reminders';

  @override
  String remindersSubtitle(String name, String more) {
    return 'For $name and $more';
  }

  @override
  String get whenToRemind => 'When to remind me';

  @override
  String daysBefore(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString days before',
      one: '1 day before',
    );
    return '$_temp0';
  }

  @override
  String get onTheDay => 'On the day';

  @override
  String get atTime => '8:00 AM';

  @override
  String get howToRemind => 'How to remind me';

  @override
  String get appNotification => 'App notification';

  @override
  String smsTo(String phone) {
    return 'SMS to $phone';
  }

  @override
  String get smsWorksOffline => 'Works on any phone, no internet needed';

  @override
  String get reminderLanguage => 'Reminder language';

  @override
  String get smsPreview => 'SMS preview';

  @override
  String get settingsSaved => 'Saved';

  @override
  String get myChildren => 'My children';

  @override
  String linkedTo(String phone) {
    return 'Linked to $phone';
  }

  @override
  String nextDoseIn(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Next dose in $countString days',
      one: 'Next dose tomorrow',
      zero: 'Next dose today',
    );
    return '$_temp0';
  }

  @override
  String dosesOverdue(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString doses overdue',
      one: '1 dose overdue',
    );
    return '$_temp0';
  }

  @override
  String get allDosesDone => 'All doses done';

  @override
  String get childrenAutoLink =>
      'Children your health post registers with this number appear here automatically.';

  @override
  String get healthPostsNear => 'Health posts near you';

  @override
  String get basedOnLocation => 'Based on your ward';

  @override
  String get yourHealthPost => 'Your health post';

  @override
  String get otherHealthPosts => 'Other health posts nearby';

  @override
  String get registered => 'Registered';

  @override
  String vaccination(String days) {
    return 'Vaccination: $days';
  }

  @override
  String nextSession(String when) {
    return 'Next session: $when';
  }

  @override
  String get getDirections => 'Get directions';

  @override
  String get call => 'Call';

  @override
  String kmAway(String km) {
    return '$km km';
  }

  @override
  String ward(String n) {
    return 'Ward $n';
  }

  @override
  String get searchHealthPosts => 'Search by name or municipality';

  @override
  String get useMyHealthPost => 'Set as my health post';

  @override
  String get profile => 'Profile';

  @override
  String get parentLabel => 'Parent';

  @override
  String get myHealthPost => 'My health post';

  @override
  String get remindersMenu => 'Reminders';

  @override
  String remindersValue(String days) {
    return '$days days before · App + SMS';
  }

  @override
  String get language => 'Language';

  @override
  String get privacyData => 'Privacy & data';

  @override
  String get privacyDataValue => 'Share with my health post only';

  @override
  String get logout => 'Log out';

  @override
  String get logoutConfirm => 'Log out of Khop?';

  @override
  String get editName => 'Edit name';

  @override
  String get save => 'Save';

  @override
  String appVersion(String version) {
    return 'Khop $version';
  }

  @override
  String childrenCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString children',
      one: '1 child',
      zero: 'No children',
    );
    return '$_temp0';
  }

  @override
  String get chatWithHealthPost => 'Chat with your health post';

  @override
  String get chatOnlyNote =>
      'Only your health post can message you here. Never share your number with strangers.';

  @override
  String get typeMessage => 'Write a message…';

  @override
  String get send => 'Send';

  @override
  String get noMessages => 'No messages yet';

  @override
  String get noMessagesDesc => 'Your health post can send you updates here.';

  @override
  String get quickWillBeThere => 'We\'ll be there';

  @override
  String get quickChangeTime => 'Change time';

  @override
  String get quickPleaseCall => 'Please call me';

  @override
  String vaccineCardOf(String name) {
    return '$name\'s vaccine card';
  }

  @override
  String cardSubtitle(String date, String post) {
    return 'Born $date · $post';
  }

  @override
  String allUpToDate(String age) {
    return 'All vaccines up to $age done';
  }

  @override
  String verifiedCount(String verified, String marked) {
    return '$verified verified · $marked marked by parent';
  }

  @override
  String get shareCard => 'Share vaccine card (PDF)';

  @override
  String lot(String n) {
    return 'Lot $n';
  }

  @override
  String get notGivenYet => 'Not given yet';

  @override
  String hpDashboardGreeting(String name) {
    return 'Namaste, $name';
  }

  @override
  String get statOverdue => 'Overdue';

  @override
  String get statDueWeek => 'Due this week';

  @override
  String get statToVerify => 'To verify';

  @override
  String tabOverdue(String n) {
    return 'Overdue ($n)';
  }

  @override
  String tabDue(String n) {
    return 'Due ($n)';
  }

  @override
  String tabVerify(String n) {
    return 'To verify ($n)';
  }

  @override
  String get sms => 'SMS';

  @override
  String get markGiven => 'Mark given';

  @override
  String get verify => 'Verify';

  @override
  String motherOf(String name) {
    return 'Mother: $name';
  }

  @override
  String guardianOf(String relation, String name) {
    return '$relation: $name';
  }

  @override
  String get recordDose => 'Record a dose';

  @override
  String get nobodyOverdue => 'Nobody is overdue';

  @override
  String get nobodyOverdueDesc =>
      'Great work — every child in your area is on time.';

  @override
  String get nobodyDue => 'No vaccines due this week';

  @override
  String get nothingToVerify => 'No reports to verify';

  @override
  String get nothingToVerifyDesc =>
      'When parents mark doses as given, they appear here.';

  @override
  String staffRequestsBanner(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString staff requests waiting',
      one: '1 staff request waiting',
    );
    return '$_temp0';
  }

  @override
  String markedGivenOn(String date) {
    return 'Marked given $date';
  }

  @override
  String get contactParent => 'Contact parent';

  @override
  String callParent(String name) {
    return 'Call $name';
  }

  @override
  String get smsTemplate => 'SMS template';

  @override
  String get nepaliText => 'Nepali';

  @override
  String get englishText => 'English';

  @override
  String get sendSms => 'Send SMS';

  @override
  String get openSmsApp => 'Open in SMS app';

  @override
  String get smsSent => 'SMS sent';

  @override
  String lastContacted(String when) {
    return 'Last SMS $when';
  }

  @override
  String get dueVaccines => 'Due vaccines';

  @override
  String get verifyReport => 'Verify parent report';

  @override
  String reportedBy(String name) {
    return 'Marked as given by $name';
  }

  @override
  String get checkCard =>
      'Check the child\'s card or your register before you verify.';

  @override
  String get lotNumber => 'Lot number';

  @override
  String get optional => 'optional';

  @override
  String verifyDoses(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString doses',
      one: '1 dose',
    );
    return 'Verify $_temp0';
  }

  @override
  String get notGiven => 'Not given';

  @override
  String get notGivenReason => 'Tell the parent why (optional)';

  @override
  String get verified => 'Verified';

  @override
  String get reportRejected => 'Report sent back to the parent';

  @override
  String get recordADose => 'Record a dose';

  @override
  String recordFor(String name, String age) {
    return 'For $name · $age';
  }

  @override
  String get dueToday => 'Due now';

  @override
  String recordDoses(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString doses',
      one: '1 dose',
    );
    return 'Record $_temp0';
  }

  @override
  String get recorded => 'Recorded';

  @override
  String get alreadyRecorded => 'Already recorded';

  @override
  String get registerChild => 'Register a child';

  @override
  String get registerChildIntro =>
      'The parent gets an SMS and sees this child when they open Khop.';

  @override
  String get parentName => 'Parent / guardian name';

  @override
  String get parentPhone => 'Parent\'s mobile number';

  @override
  String get sendInvite => 'Send SMS invite to the parent';

  @override
  String get dosesGivenBefore => 'Doses already given';

  @override
  String get registerSave => 'Register child';

  @override
  String childRegistered(String name) {
    return '$name registered';
  }

  @override
  String get staffRequests => 'Staff requests';

  @override
  String staffRequestsSubtitle(String post) {
    return '$post · you are the in-charge';
  }

  @override
  String pendingTab(String n) {
    return 'Pending ($n)';
  }

  @override
  String activeTab(String n) {
    return 'Active staff ($n)';
  }

  @override
  String get pending => 'Pending';

  @override
  String get decline => 'Decline';

  @override
  String get approve => 'Approve';

  @override
  String get removeAccess => 'Remove access';

  @override
  String requestedAt(String when) {
    return 'Requested $when';
  }

  @override
  String get staffInfo =>
      'Approved staff can see and update records of children at this health post. You can remove access anytime from Active staff.';

  @override
  String get noPendingRequests => 'No pending requests';

  @override
  String get noPendingDesc => 'Share your health post code so staff can join.';

  @override
  String get roleFchv => 'FCHV';

  @override
  String get roleFchvLong => 'FCHV (महिला स्वास्थ्य स्वयंसेविका)';

  @override
  String get roleHealthWorker => 'Health worker';

  @override
  String get roleInCharge => 'In-charge';

  @override
  String approvedMsg(String name) {
    return '$name can now see records';
  }

  @override
  String get declinedMsg => 'Request declined';

  @override
  String get children => 'Children';

  @override
  String childrenSubtitle(String count, String post) {
    return '$count children · $post';
  }

  @override
  String get searchChildren => 'Search child, parent or phone';

  @override
  String get filterOverdue => 'Overdue';

  @override
  String get filterUpToDate => 'Up to date';

  @override
  String get filterToVerify => 'To verify';

  @override
  String get noChildrenFound => 'No children found';

  @override
  String get noChildrenFoundDesc =>
      'Try another name, or register a new child.';

  @override
  String get upToDate => 'Up to date';

  @override
  String get childProfile => 'Child profile';

  @override
  String get callGuardian => 'Call';

  @override
  String dosesSummary(String done, String total, String verified) {
    return '$done of $total doses · $verified verified';
  }

  @override
  String get joinHealthPost => 'Join your health post';

  @override
  String get joinIntro =>
      'Enter the code your health post in-charge shared with you. They\'ll approve your request before you can see children\'s records.';

  @override
  String get yourFullName => 'Your full name';

  @override
  String get healthPostCode => 'Health post code';

  @override
  String get noCode =>
      'No code? Ask your health post in-charge for the 6-character code.';

  @override
  String get yourRole => 'Your role';

  @override
  String get wardYouCover => 'Ward you cover';

  @override
  String get sendRequest => 'Send request';

  @override
  String get codeNotFound => 'No approved health post has this code';

  @override
  String get orRegister => 'Are you the in-charge? Register your health post';

  @override
  String get requestSent => 'Request sent';

  @override
  String get waitingApproval => 'Waiting for approval';

  @override
  String waitingIntro(String post) {
    return 'We\'ve sent your request to the in-charge of $post. They\'ll approve it from their Khop app.';
  }

  @override
  String get phoneVerified => 'Phone number verified';

  @override
  String get requestSentStep => 'Request sent to in-charge';

  @override
  String get approvedByInCharge => 'Approved by in-charge';

  @override
  String get usuallyDay => 'Usually within a day';

  @override
  String get waitingInfo =>
      'Until you\'re approved you can\'t see any child\'s records. This keeps families\' health data safe.';

  @override
  String get checkAgain => 'Check again';

  @override
  String get callHealthPost => 'Call the health post';

  @override
  String get stillPending => 'Still waiting for approval';

  @override
  String get requestDeclined => 'Your request was declined';

  @override
  String get requestDeclinedDesc =>
      'Check the code with your in-charge and try again.';

  @override
  String get tryAgain => 'Try again';

  @override
  String get registerHealthPost => 'Register your health post';

  @override
  String get forInCharge => 'For the health post in-charge';

  @override
  String get registerIntro =>
      'We\'ll check these details before your health post goes live on Khop.';

  @override
  String get hpName => 'Health post name';

  @override
  String get hpNameHint => 'e.g. Ward 5 Health Post';

  @override
  String get district => 'District';

  @override
  String get municipality => 'Municipality';

  @override
  String get municipalityHint => 'e.g. Tokha';

  @override
  String get wardNo => 'Ward no.';

  @override
  String get facilityCode => 'Facility code';

  @override
  String get facilityCodeHint => 'Official facility code';

  @override
  String get yourNameInCharge => 'Your name (in-charge)';

  @override
  String get inChargeHint => 'e.g. Hari Prasad Adhikari';

  @override
  String get hpPhone => 'Health post phone';

  @override
  String get vaccinationDays => 'Vaccination days and time';

  @override
  String get vaccinationDaysHint => 'e.g. Sun–Fri, 10 AM – 2 PM';

  @override
  String get photoLetter => 'Photo of official letter or staff ID';

  @override
  String get photoLetterDesc =>
      'Shows you\'re the in-charge of this health post';

  @override
  String get select => 'Select';

  @override
  String get submitReview => 'Submit for review';

  @override
  String get applicationSent => 'Application sent';

  @override
  String get checkingPost => 'We\'re checking your health post';

  @override
  String get checkingIntro =>
      'The Khop team will confirm with your health post or the municipality health section. This usually takes 1–2 working days.';

  @override
  String get detailsSubmitted => 'Details submitted';

  @override
  String get facilityCodeGiven => 'Facility code provided';

  @override
  String get verifiedByKhop => 'Verified by Khop team';

  @override
  String get workingDays => '1–2 working days';

  @override
  String get inReview => 'In review';

  @override
  String get smsWhenApproved =>
      'We\'ll send you an SMS as soon as your health post is approved.';

  @override
  String get editDetails => 'Contact Khop';

  @override
  String get rejectedTitle => 'Registration not approved';

  @override
  String postOnKhop(String post) {
    return '$post is on Khop';
  }

  @override
  String get shareCodeIntro =>
      'You\'re the in-charge. Share this code with your FCHVs and staff so they can join.';

  @override
  String get copy => 'Copy';

  @override
  String get copied => 'Code copied';

  @override
  String get shareBySms => 'Share by SMS';

  @override
  String get step1 => 'Staff enter this code on “Join your health post”';

  @override
  String get step2 => 'Their requests appear in Staff requests';

  @override
  String get step3 => 'You approve them — then they can see records';

  @override
  String get goDashboard => 'Go to dashboard';

  @override
  String get reviewRequests => 'Review staff requests';

  @override
  String shareCodeSms(String post, String code) {
    return 'Join $post on Khop with code $code. Download Khop and choose \"Health post / FCHV\".';
  }

  @override
  String get sessions => 'Vaccination sessions';

  @override
  String sessionsSubtitle(String post) {
    return '$post';
  }

  @override
  String get upcomingSessions => 'Upcoming';

  @override
  String get pastSessions => 'Past';

  @override
  String get addSession => 'Add session';

  @override
  String expectedChildren(String count) {
    return '$count children expected';
  }

  @override
  String get notifyParents => 'Notify parents';

  @override
  String parentsNotified(String count) {
    return '$count parents notified';
  }

  @override
  String get place => 'Place';

  @override
  String get startTime => 'Start';

  @override
  String get endTime => 'End';

  @override
  String get date => 'Date';

  @override
  String get noSessions => 'No sessions planned';

  @override
  String get noSessionsDesc =>
      'Add the next vaccination day so parents get a reminder.';

  @override
  String get reports => 'Reports';

  @override
  String get reportsMonth => 'Monthly report';

  @override
  String get dosesGiven => 'Doses given';

  @override
  String get coverage => 'Fully vaccinated (12–23 months)';

  @override
  String get byVaccine => 'Doses by vaccine';

  @override
  String get dropout => 'Penta 1 → Penta 3 dropout';

  @override
  String get shareReport => 'Share report';

  @override
  String get childrenRegistered => 'Children registered';

  @override
  String get hpMessages => 'Messages';

  @override
  String get noConversations => 'No conversations yet';

  @override
  String get errorGeneric => 'Something went wrong. Please try again.';

  @override
  String get errorNetwork => 'No internet connection. Showing saved data.';

  @override
  String get errorOffline => 'You\'re offline';

  @override
  String get retry => 'Retry';

  @override
  String get loading => 'Loading…';

  @override
  String showingSaved(String when) {
    return 'Offline — showing saved data from $when';
  }

  @override
  String get sessionExpired => 'Please log in again';

  @override
  String pendingSync(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString changes waiting to sync',
      one: '1 change waiting to sync',
    );
    return '$_temp0';
  }

  @override
  String get synced => 'All changes synced';

  @override
  String get yes => 'Yes';

  @override
  String get no => 'No';

  @override
  String get done => 'Done';

  @override
  String get close => 'Close';

  @override
  String get back => 'Back';

  @override
  String get admin => 'Admin';

  @override
  String get adminApprovals => 'Health post approvals';

  @override
  String get noPendingPosts => 'No health posts waiting for review';

  @override
  String wasDue(String date) {
    return 'Was due $date';
  }

  @override
  String get givenToday => 'Given today';

  @override
  String get tplOverdue => 'Overdue reminder';

  @override
  String get tplSession => 'Session day';

  @override
  String get tplOwn => 'Write my own';

  @override
  String get onlyStaffSee =>
      'Only approved staff at your health post can see this parent\'s number.';

  @override
  String get needsCheck => 'Needs check';

  @override
  String reportedOn(String when) {
    return 'Reported $when';
  }

  @override
  String get reportedAsGiven => 'Reported as given';

  @override
  String get where => 'Where';

  @override
  String get photoFromParent => 'Photo of vaccine card from parent';

  @override
  String get noPhoto => 'No photo attached';

  @override
  String get onceVerified =>
      'Once verified, the parent can no longer undo these doses.';

  @override
  String get dosesGivenToday => 'Doses given today';

  @override
  String get lotHint => 'e.g. B2309';

  @override
  String saveDoses(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Save $countString doses',
      one: 'Save 1 dose',
    );
    return '$_temp0';
  }

  @override
  String get searchChildParent => 'Search child or parent name';

  @override
  String get pickChildFirst => 'Search and pick a child first';

  @override
  String get registerSendInvite => 'Register & send invite';

  @override
  String get numberLinksInfo =>
      'This number links the child to the parent\'s Khop app. We\'ll send them an SMS invite to sign in.';

  @override
  String get usesApp => 'uses Khop app';

  @override
  String get noApp => 'SMS only';

  @override
  String get chat => 'Chat';

  @override
  String get vaccineSchedule => 'Vaccine schedule';

  @override
  String dueOn(String date) {
    return 'Due $date';
  }

  @override
  String registeredCount(String post, String count) {
    return '$post · $count registered';
  }

  @override
  String get reasonOptional => 'Reason (optional)';

  @override
  String get smsAllParents => 'SMS all parents';

  @override
  String get viewList => 'View list';

  @override
  String get planned => 'Planned';

  @override
  String childrenDue(String count) {
    return '$count children due';
  }

  @override
  String get thisMonth => 'This month';

  @override
  String get lastMonth => 'Last month';

  @override
  String get completed => 'Completed';

  @override
  String get downloadReport => 'Download monthly report (PDF)';

  @override
  String get landingParentTitle => 'Parent or guardian';

  @override
  String get landingParentDesc =>
      'Track your child\'s vaccines, get reminders and keep a digital vaccine card.';

  @override
  String get landingHpTitle => 'Health post';

  @override
  String get landingHpDesc =>
      'For the in-charge, health workers and FCHVs: record doses and follow up with families.';

  @override
  String get logIn => 'Log in';

  @override
  String get register => 'Register';

  @override
  String get adminLogin => 'Admin login';

  @override
  String get adminLoginSubtitle => 'Khop administrators only';

  @override
  String get adminIdentifier => 'Admin email or phone';

  @override
  String get parentLogin => 'Parent login';

  @override
  String get healthPostLogin => 'Health post login';

  @override
  String get hpLoginSubtitle => 'In-charge, health workers and FCHVs';

  @override
  String get password => 'Password';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get noAccount => 'No account yet?';

  @override
  String get workersGetAccountInfo =>
      'Health workers and FCHVs do not register themselves. Your in-charge creates your account and gives you a temporary password.';

  @override
  String get goParentLogin => 'Go to Parent login';

  @override
  String get goHpLogin => 'Go to Health post login';

  @override
  String get goAdminLogin => 'Go to Admin login';

  @override
  String get loginInstead => 'Log in instead';

  @override
  String passwordHint(int count) {
    return 'At least $count characters';
  }

  @override
  String passwordTooShort(int count) {
    return 'Use at least $count characters';
  }

  @override
  String get passwordsDontMatch => 'The passwords do not match';

  @override
  String get confirmPassword => 'Confirm password';

  @override
  String get newPassword => 'New password';

  @override
  String get currentPassword => 'Current password';

  @override
  String get temporaryPassword => 'Temporary password';

  @override
  String get changePassword => 'Change password';

  @override
  String get savePassword => 'Save password';

  @override
  String get passwordChanged => 'Password changed';

  @override
  String get setNewPassword => 'Set a new password';

  @override
  String get setOwnPasswordTitle => 'Set your own password';

  @override
  String get setOwnPasswordIntro =>
      'Your in-charge gave you a temporary password. Choose a new one that only you know before you continue.';

  @override
  String get forgotPasswordTitle => 'Reset password';

  @override
  String get resetStepPhone => 'Your registered mobile number';

  @override
  String get resetIntro =>
      'We will send a code to this number. This resets your password; it does not log you in.';

  @override
  String get passwordResetDone =>
      'Password changed. Log in with your new password.';

  @override
  String get nameTooShort => 'Enter the full name';

  @override
  String get errWrongCredentials => 'Wrong phone number or password.';

  @override
  String errTriesLeft(String count) {
    return '$count tries left before the account is locked.';
  }

  @override
  String errLocked(String minutes) {
    return 'Too many wrong passwords. This account is locked for $minutes minutes. Try again later or reset your password.';
  }

  @override
  String get errWrongPortalParent =>
      'This is a parent account. Use Parent login.';

  @override
  String get errWrongPortalHp =>
      'This is a health post account. Use Health post login.';

  @override
  String get errWrongPortalAdmin =>
      'This is the admin account. Use Admin login.';

  @override
  String get errPhoneRegistered =>
      'This phone number already has a Khop account.';

  @override
  String get errPhoneNotRegistered =>
      'No Khop account uses this phone number. Check the number or register.';

  @override
  String errOtpWrong(String count) {
    return 'Wrong code. $count attempts left.';
  }

  @override
  String get errOtpExpired => 'This code has expired. Request a new one.';

  @override
  String get errOtpLocked => 'Too many wrong attempts. Request a new code.';

  @override
  String get errOtpRateLimited =>
      'Too many codes requested. Please wait a few minutes.';

  @override
  String get errVerificationExpired =>
      'Your phone verification has expired. Verify your number again.';

  @override
  String get errAccountDisabled =>
      'This account has been deactivated. Contact your health post in-charge.';

  @override
  String get errHpPending => 'Your health post is waiting for admin approval.';

  @override
  String get errHpRejected =>
      'Your health post registration was not approved. Edit the details and send it again.';

  @override
  String get errHpSuspended =>
      'This health post has been suspended by the Khop admin.';

  @override
  String get errSamePassword =>
      'Choose a new password that is different from the current one.';

  @override
  String get errCurrentPasswordWrong => 'Your current password is not correct.';

  @override
  String stepOf(String step, String total) {
    return 'Step $step of $total';
  }

  @override
  String get next => 'Next';

  @override
  String get skipForNow => 'Skip for now';

  @override
  String get discardTitle => 'Discard changes?';

  @override
  String get discardBody => 'What you entered will be lost.';

  @override
  String get discard => 'Discard';

  @override
  String get keepEditing => 'Keep editing';

  @override
  String get exitTitle => 'Exit Khop?';

  @override
  String get exit => 'Exit';

  @override
  String get confirm => 'Confirm';

  @override
  String get edit => 'Edit';

  @override
  String get remove => 'Remove';

  @override
  String phoneVerifiedAs(String phone) {
    return '$phone is verified';
  }

  @override
  String get registerParentTitle => 'Register as a parent';

  @override
  String get regStepPhone => 'Your mobile number';

  @override
  String get regStepPhoneDesc =>
      'We send a code to check that this number is yours. You will log in with this number and a password.';

  @override
  String get regStepDetails => 'About you';

  @override
  String get relationshipToChild => 'Relationship to the child';

  @override
  String get relationOther => 'Other';

  @override
  String get regStepHealthPost => 'Choose your health post';

  @override
  String get regStepHealthPostDesc =>
      'Where your child gets vaccines. Only approved health posts are listed. You can skip this and choose later.';

  @override
  String get regStepChild => 'Add your child';

  @override
  String get regStepAnotherChild => 'Add another child';

  @override
  String regStepPastDoses(String name) {
    return 'Vaccines $name already had';
  }

  @override
  String get regStepPastDosesDesc =>
      'Tick the vaccines on the paper card. They show as marked by you (light green) until the health post verifies them.';

  @override
  String get regStepSummary => 'Check and finish';

  @override
  String get regStepSummaryDesc =>
      'Your account is created when you tap Create account.';

  @override
  String matchesWillLink(String count) {
    return 'A health post already registered $count child with your number. They will be linked automatically, so add only other children.';
  }

  @override
  String get skipNoOtherChild => 'No other child, continue';

  @override
  String foundAtHealthPost(String post) {
    return 'Registered by $post · will be linked';
  }

  @override
  String dosesMarkedCount(String count) {
    return '$count marked as given';
  }

  @override
  String get addAnotherChild => 'Add another child';

  @override
  String get createAccount => 'Create account';

  @override
  String get addOneChild => 'Add at least one child to continue.';

  @override
  String get welcomeToKhop => 'Welcome to Khop!';

  @override
  String welcomeLinked(String count) {
    return 'Welcome to Khop! $count child registered by your health post is now linked.';
  }

  @override
  String get you => 'You';

  @override
  String get dobBsAdHint =>
      'Switch between BS and AD in the date picker. Future dates are not allowed.';

  @override
  String get noPastDoses => 'No vaccines due yet';

  @override
  String get noPastDosesDesc => 'Nothing to tick for this age. Continue.';

  @override
  String get selectAllForAge => 'Select all for this age';

  @override
  String get clearAll => 'Clear';

  @override
  String get searchHealthPostsHint => 'Name, municipality or address';

  @override
  String get allDistricts => 'All districts';

  @override
  String get noHealthPostsFound => 'No health post found';

  @override
  String get noHealthPostsFoundDesc =>
      'Try another district or search word, or skip and choose later.';

  @override
  String childAdded(String name) {
    return '$name\'s vaccine card is ready';
  }

  @override
  String get editChild => 'Edit details';

  @override
  String get childUpdated => 'Details saved';

  @override
  String get dobChangeNote =>
      'A new date of birth moves the due dates of vaccines that are not given yet.';

  @override
  String get markPastDoses => 'Mark vaccines already given';

  @override
  String get openSchedule => 'Open schedule';

  @override
  String get regStepPhoneInCharge => 'In-charge\'s mobile number';

  @override
  String get regStepPhoneInChargeDesc =>
      'This number logs in to the health post account and gets the approval SMS.';

  @override
  String get regStepHpDetails => 'Health post details';

  @override
  String get regStepInCharge => 'In-charge and password';

  @override
  String get regStepInChargeDesc =>
      'You will manage this health post and add its workers once the Khop admin approves it.';

  @override
  String get hpType => 'Type';

  @override
  String get typeHealthPost => 'Health post';

  @override
  String get typePhc => 'Primary health care centre';

  @override
  String get typeHospital => 'Hospital';

  @override
  String get typeUrbanClinic => 'Urban health clinic';

  @override
  String get province => 'Province';

  @override
  String get address => 'Address';

  @override
  String get addressHint => 'Street or landmark';

  @override
  String get wardInvalid => 'Ward 1 to 40';

  @override
  String get hpPhoneInvalid => 'Enter a landline (01-4XXXXXX) or mobile number';

  @override
  String get hpDetailsNote =>
      'The Khop admin checks these details before the health post goes live.';

  @override
  String get applicationStatus => 'Registration status';

  @override
  String get checkStatus => 'Check status';

  @override
  String get statusUnchanged =>
      'No change yet. We will send an SMS when the admin decides.';

  @override
  String get hpApprovedWelcome => 'Your health post is approved. Welcome!';

  @override
  String get rejectedIntro =>
      'The Khop admin could not approve the registration. Read the reason, correct the details and send it again.';

  @override
  String rejectionReason(String reason) {
    return 'Reason: $reason';
  }

  @override
  String get editAndResubmit => 'Edit and send again';

  @override
  String get suspendedTitle => 'Health post suspended';

  @override
  String get suspendedIntro =>
      'The Khop admin has suspended this health post. Staff cannot use Khop until it is reinstated.';

  @override
  String get deactivatedTitle => 'Account deactivated';

  @override
  String get deactivatedIntro =>
      'Your in-charge has deactivated your account at this health post.';

  @override
  String get pullToRefresh => 'Pull down to refresh';

  @override
  String get resubmitSubtitle =>
      'Correct the details and send them to the Khop admin again';

  @override
  String get sendAgain => 'Send for review again';

  @override
  String get resubmitted => 'Sent for review again';

  @override
  String get statusPending => 'Pending';

  @override
  String get statusApproved => 'Approved';

  @override
  String get statusRejected => 'Rejected';

  @override
  String get statusSuspended => 'Suspended';

  @override
  String get statusActive => 'Active';

  @override
  String get statusDisabled => 'Deactivated';

  @override
  String get staff => 'Staff';

  @override
  String get staffSubtitle => 'Workers at your health post';

  @override
  String get staffCardDesc => 'Add workers, deactivate or reset passwords';

  @override
  String get addWorker => 'Add worker';

  @override
  String get addWorkerIntro =>
      'Create an account for a health worker or FCHV. Khop makes a temporary password; they choose their own at first login.';

  @override
  String get fullName => 'Full name';

  @override
  String get roleTitle => 'Role';

  @override
  String get sendPasswordBySms => 'Send the temporary password by SMS';

  @override
  String get sendPasswordBySmsDesc => 'Sent from Khop to the worker\'s phone';

  @override
  String get createAccountForWorker => 'Create account';

  @override
  String workerAdded(String name) {
    return '$name added';
  }

  @override
  String get tempPasswordIntro =>
      'Give this temporary password to the worker. They must set a new one when they first log in.';

  @override
  String get tempPasswordSent => 'Also sent by SMS.';

  @override
  String tempPasswordSms(String phone, String password) {
    return 'Khop: log in on Health post login with phone $phone and temporary password $password. You will set your own password.';
  }

  @override
  String get tempPasswordPending => 'Temporary password';

  @override
  String get newTempPassword => 'New temporary password';

  @override
  String get noWorkersYet => 'No workers yet';

  @override
  String get noWorkersYetDesc =>
      'Add your health workers and FCHVs so they can use Khop.';

  @override
  String get workerActions => 'Worker actions';

  @override
  String get deactivate => 'Deactivate';

  @override
  String get reactivate => 'Reactivate';

  @override
  String get resetPassword => 'Reset password';

  @override
  String deactivateQ(String name) {
    return 'Deactivate $name?';
  }

  @override
  String get deactivateBody =>
      'They are logged out on every phone and cannot log in until you reactivate them.';

  @override
  String reactivateQ(String name) {
    return 'Reactivate $name?';
  }

  @override
  String resetPasswordQ(String name) {
    return 'Reset $name\'s password?';
  }

  @override
  String get resetPasswordBody =>
      'Khop makes a new temporary password. The old one stops working and they must set a new one at next login.';

  @override
  String get workerDeactivated => 'Worker deactivated';

  @override
  String get workerReactivated => 'Worker reactivated';

  @override
  String get adminHome => 'Health posts';

  @override
  String noPostsInTab(String tab) {
    return 'No $tab health posts';
  }

  @override
  String approveQ(String name) {
    return 'Approve $name?';
  }

  @override
  String get approveBody =>
      'The in-charge can use the health post dashboard right away and gets a push notification and an SMS.';

  @override
  String get reinstate => 'Reinstate';

  @override
  String reinstateQ(String name) {
    return 'Reinstate $name?';
  }

  @override
  String rejectQ(String name) {
    return 'Reject $name?';
  }

  @override
  String get reject => 'Reject';

  @override
  String get suspend => 'Suspend';

  @override
  String suspendQ(String name) {
    return 'Suspend $name?';
  }

  @override
  String get suspendBody =>
      'All staff of this health post are logged out and cannot log in until you reinstate it.';

  @override
  String get postApproved => 'Health post approved';

  @override
  String get postRejected => 'Health post rejected';

  @override
  String get postSuspended => 'Health post suspended';

  @override
  String get reason => 'Reason';

  @override
  String get reasonHint => 'The in-charge sees this reason';

  @override
  String get reasonRequired => 'Give a reason for the in-charge';

  @override
  String get registrationDetails => 'Registration details';

  @override
  String get submittedOn => 'Submitted';

  @override
  String approvedByAdmin(String name) {
    return 'Approved by $name';
  }
}
