import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ne.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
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
    Locale('ne'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Khop'**
  String get appName;

  /// No description provided for @tagline.
  ///
  /// In en, this message translates to:
  /// **'Every vaccine, on time — for every child.'**
  String get tagline;

  /// No description provided for @taglineNe.
  ///
  /// In en, this message translates to:
  /// **'तपाईंको बच्चाको खोप, समयमै'**
  String get taglineNe;

  /// No description provided for @loginIntro.
  ///
  /// In en, this message translates to:
  /// **'Reminders, a digital vaccine card and your nearest health post.'**
  String get loginIntro;

  /// No description provided for @languageNepali.
  ///
  /// In en, this message translates to:
  /// **'नेपाली'**
  String get languageNepali;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @continueAs.
  ///
  /// In en, this message translates to:
  /// **'Continue as'**
  String get continueAs;

  /// No description provided for @roleParent.
  ///
  /// In en, this message translates to:
  /// **'Parent / guardian'**
  String get roleParent;

  /// No description provided for @roleParentDesc.
  ///
  /// In en, this message translates to:
  /// **'Track your child\'s vaccines and get reminders'**
  String get roleParentDesc;

  /// No description provided for @roleStaff.
  ///
  /// In en, this message translates to:
  /// **'Health post / FCHV'**
  String get roleStaff;

  /// No description provided for @roleStaffDesc.
  ///
  /// In en, this message translates to:
  /// **'Record doses and follow up with families in your ward'**
  String get roleStaffDesc;

  /// No description provided for @hpNotOnKhop.
  ///
  /// In en, this message translates to:
  /// **'Health post not on Khop yet?'**
  String get hpNotOnKhop;

  /// No description provided for @registerIt.
  ///
  /// In en, this message translates to:
  /// **'Register it'**
  String get registerIt;

  /// No description provided for @mobileNumber.
  ///
  /// In en, this message translates to:
  /// **'Mobile number'**
  String get mobileNumber;

  /// No description provided for @sendOtp.
  ///
  /// In en, this message translates to:
  /// **'Send OTP'**
  String get sendOtp;

  /// No description provided for @termsPrefix.
  ///
  /// In en, this message translates to:
  /// **'By continuing you agree to the'**
  String get termsPrefix;

  /// No description provided for @terms.
  ///
  /// In en, this message translates to:
  /// **'Terms'**
  String get terms;

  /// No description provided for @and.
  ///
  /// In en, this message translates to:
  /// **'and'**
  String get and;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get privacyPolicy;

  /// No description provided for @phoneInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a mobile number: 98 or 97 followed by 8 digits'**
  String get phoneInvalid;

  /// No description provided for @verifyNumber.
  ///
  /// In en, this message translates to:
  /// **'Verify your number'**
  String get verifyNumber;

  /// No description provided for @enterCode.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code'**
  String get enterCode;

  /// No description provided for @sentTo.
  ///
  /// In en, this message translates to:
  /// **'Sent by SMS to {phone}'**
  String sentTo(String phone);

  /// No description provided for @changeNumber.
  ///
  /// In en, this message translates to:
  /// **'Change number'**
  String get changeNumber;

  /// No description provided for @resendIn.
  ///
  /// In en, this message translates to:
  /// **'Didn\'t get it? Resend code in {time}'**
  String resendIn(String time);

  /// No description provided for @resendNow.
  ///
  /// In en, this message translates to:
  /// **'Didn\'t get it? Resend code'**
  String get resendNow;

  /// No description provided for @codeResent.
  ///
  /// In en, this message translates to:
  /// **'A new code is on its way'**
  String get codeResent;

  /// No description provided for @yourCode.
  ///
  /// In en, this message translates to:
  /// **'Your verification code'**
  String get yourCode;

  /// No description provided for @codeAlsoSentBySms.
  ///
  /// In en, this message translates to:
  /// **'Also sent by SMS to this number.'**
  String get codeAlsoSentBySms;

  /// No description provided for @useCode.
  ///
  /// In en, this message translates to:
  /// **'Use code'**
  String get useCode;

  /// No description provided for @verifyContinue.
  ///
  /// In en, this message translates to:
  /// **'Verify & continue'**
  String get verifyContinue;

  /// No description provided for @demoHint.
  ///
  /// In en, this message translates to:
  /// **'Demo numbers use code 123456'**
  String get demoHint;

  /// No description provided for @yourChildsRecord.
  ///
  /// In en, this message translates to:
  /// **'Your child\'s record'**
  String get yourChildsRecord;

  /// No description provided for @weFoundYourChild.
  ///
  /// In en, this message translates to:
  /// **'We found your child'**
  String get weFoundYourChild;

  /// No description provided for @foundIntro.
  ///
  /// In en, this message translates to:
  /// **'{post} registered a child with your number, {phone}.'**
  String foundIntro(String post, String phone);

  /// No description provided for @foundIntroMany.
  ///
  /// In en, this message translates to:
  /// **'A health post registered {count} children with your number, {phone}.'**
  String foundIntroMany(int count, String phone);

  /// No description provided for @recordedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} doses recorded'**
  String recordedCount(int count);

  /// No description provided for @bcgRecorded.
  ///
  /// In en, this message translates to:
  /// **'BCG recorded'**
  String get bcgRecorded;

  /// No description provided for @registeredBy.
  ///
  /// In en, this message translates to:
  /// **'Registered by {name}'**
  String registeredBy(String name);

  /// No description provided for @isThisYourChild.
  ///
  /// In en, this message translates to:
  /// **'Is this your child?'**
  String get isThisYourChild;

  /// No description provided for @yesMyChild.
  ///
  /// In en, this message translates to:
  /// **'Yes, this is my child'**
  String get yesMyChild;

  /// No description provided for @noAddMyself.
  ///
  /// In en, this message translates to:
  /// **'No — add my child myself'**
  String get noAddMyself;

  /// No description provided for @wrongDetails.
  ///
  /// In en, this message translates to:
  /// **'Wrong details? Your health post can correct them.'**
  String get wrongDetails;

  /// No description provided for @boy.
  ///
  /// In en, this message translates to:
  /// **'Boy'**
  String get boy;

  /// No description provided for @girl.
  ///
  /// In en, this message translates to:
  /// **'Girl'**
  String get girl;

  /// No description provided for @bornOn.
  ///
  /// In en, this message translates to:
  /// **'Born {date}'**
  String bornOn(String date);

  /// No description provided for @addChild.
  ///
  /// In en, this message translates to:
  /// **'Add a child'**
  String get addChild;

  /// No description provided for @addChildIntro.
  ///
  /// In en, this message translates to:
  /// **'We\'ll build the full vaccine schedule from the date of birth.'**
  String get addChildIntro;

  /// No description provided for @childsName.
  ///
  /// In en, this message translates to:
  /// **'Child\'s name'**
  String get childsName;

  /// No description provided for @childsNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Aarav'**
  String get childsNameHint;

  /// No description provided for @dateOfBirth.
  ///
  /// In en, this message translates to:
  /// **'Date of birth'**
  String get dateOfBirth;

  /// No description provided for @bs.
  ///
  /// In en, this message translates to:
  /// **'BS'**
  String get bs;

  /// No description provided for @ad.
  ///
  /// In en, this message translates to:
  /// **'AD'**
  String get ad;

  /// No description provided for @year.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get year;

  /// No description provided for @month.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get month;

  /// No description provided for @day.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get day;

  /// No description provided for @pickDate.
  ///
  /// In en, this message translates to:
  /// **'Pick a date'**
  String get pickDate;

  /// No description provided for @sex.
  ///
  /// In en, this message translates to:
  /// **'Sex'**
  String get sex;

  /// No description provided for @healthPost.
  ///
  /// In en, this message translates to:
  /// **'Health post'**
  String get healthPost;

  /// No description provided for @selectHealthPost.
  ///
  /// In en, this message translates to:
  /// **'Select your health post'**
  String get selectHealthPost;

  /// No description provided for @noHealthPostYet.
  ///
  /// In en, this message translates to:
  /// **'I don\'t know yet'**
  String get noHealthPostYet;

  /// No description provided for @someGiven.
  ///
  /// In en, this message translates to:
  /// **'Some vaccines already given'**
  String get someGiven;

  /// No description provided for @someGivenDesc.
  ///
  /// In en, this message translates to:
  /// **'You can tick them off from the paper card next'**
  String get someGivenDesc;

  /// No description provided for @whichGiven.
  ///
  /// In en, this message translates to:
  /// **'Which vaccines did your child already get?'**
  String get whichGiven;

  /// No description provided for @createCard.
  ///
  /// In en, this message translates to:
  /// **'Create vaccine card'**
  String get createCard;

  /// No description provided for @required.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get required;

  /// No description provided for @dobFuture.
  ///
  /// In en, this message translates to:
  /// **'The date of birth cannot be in the future'**
  String get dobFuture;

  /// No description provided for @dobTooOld.
  ///
  /// In en, this message translates to:
  /// **'Khop is for children under 5'**
  String get dobTooOld;

  /// No description provided for @relation.
  ///
  /// In en, this message translates to:
  /// **'You are the child\'s'**
  String get relation;

  /// No description provided for @mother.
  ///
  /// In en, this message translates to:
  /// **'Mother'**
  String get mother;

  /// No description provided for @father.
  ///
  /// In en, this message translates to:
  /// **'Father'**
  String get father;

  /// No description provided for @guardian.
  ///
  /// In en, this message translates to:
  /// **'Guardian'**
  String get guardian;

  /// No description provided for @yourName.
  ///
  /// In en, this message translates to:
  /// **'Your name'**
  String get yourName;

  /// No description provided for @namaste.
  ///
  /// In en, this message translates to:
  /// **'Namaste,'**
  String get namaste;

  /// No description provided for @nextDue.
  ///
  /// In en, this message translates to:
  /// **'Next due'**
  String get nextDue;

  /// No description provided for @inDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Today} =1{Tomorrow} other{In {count} days}}'**
  String inDays(int count);

  /// No description provided for @daysLate.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day late} other{{count} days late}}'**
  String daysLate(int count);

  /// No description provided for @visitVaccines.
  ///
  /// In en, this message translates to:
  /// **'{age} vaccines'**
  String visitVaccines(String age);

  /// No description provided for @birthVaccines.
  ///
  /// In en, this message translates to:
  /// **'Birth vaccines'**
  String get birthVaccines;

  /// No description provided for @directions.
  ///
  /// In en, this message translates to:
  /// **'Directions'**
  String get directions;

  /// No description provided for @remindMe.
  ///
  /// In en, this message translates to:
  /// **'Remind me'**
  String get remindMe;

  /// No description provided for @vaccineCard.
  ///
  /// In en, this message translates to:
  /// **'Vaccine card'**
  String get vaccineCard;

  /// No description provided for @dosesOf.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} doses'**
  String dosesOf(String done, String total);

  /// No description provided for @allOnTime.
  ///
  /// In en, this message translates to:
  /// **'All doses on time so far'**
  String get allOnTime;

  /// No description provided for @overdueCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 dose is overdue} other{{count} doses are overdue}}'**
  String overdueCount(int count);

  /// No description provided for @waitingVerify.
  ///
  /// In en, this message translates to:
  /// **'{count} marked by you, waiting for the health post'**
  String waitingVerify(String count);

  /// No description provided for @comingUp.
  ///
  /// In en, this message translates to:
  /// **'Coming up'**
  String get comingUp;

  /// No description provided for @fullSchedule.
  ///
  /// In en, this message translates to:
  /// **'Full schedule'**
  String get fullSchedule;

  /// No description provided for @allDone.
  ///
  /// In en, this message translates to:
  /// **'All vaccines done!'**
  String get allDone;

  /// No description provided for @allDoneDesc.
  ///
  /// In en, this message translates to:
  /// **'{name} has every dose in the national schedule.'**
  String allDoneDesc(String name);

  /// No description provided for @noChildrenYet.
  ///
  /// In en, this message translates to:
  /// **'No children yet'**
  String get noChildrenYet;

  /// No description provided for @noChildrenDesc.
  ///
  /// In en, this message translates to:
  /// **'Add your child to get their full vaccine schedule and reminders.'**
  String get noChildrenDesc;

  /// No description provided for @markAsGiven.
  ///
  /// In en, this message translates to:
  /// **'Mark as given'**
  String get markAsGiven;

  /// No description provided for @messages.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get messages;

  /// No description provided for @notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// No description provided for @ageWeeks.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 wk} other{{count} wks}}'**
  String ageWeeks(int count);

  /// No description provided for @ageMonths.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 month} other{{count} months}}'**
  String ageMonths(int count);

  /// No description provided for @ageYears.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 yr} other{{count} yrs}}'**
  String ageYears(int count);

  /// No description provided for @ageDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day} other{{count} days}}'**
  String ageDays(int count);

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navSchedule.
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get navSchedule;

  /// No description provided for @navChildren.
  ///
  /// In en, this message translates to:
  /// **'Children'**
  String get navChildren;

  /// No description provided for @navProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfile;

  /// No description provided for @navToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get navToday;

  /// No description provided for @navSessions.
  ///
  /// In en, this message translates to:
  /// **'Sessions'**
  String get navSessions;

  /// No description provided for @navReports.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get navReports;

  /// No description provided for @scheduleOf.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s schedule'**
  String scheduleOf(String name);

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @filterDue.
  ///
  /// In en, this message translates to:
  /// **'Due'**
  String get filterDue;

  /// No description provided for @filterDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get filterDone;

  /// No description provided for @givenOn.
  ///
  /// In en, this message translates to:
  /// **'Given {date}'**
  String givenOn(String date);

  /// No description provided for @markedByYou.
  ///
  /// In en, this message translates to:
  /// **'Marked by you'**
  String get markedByYou;

  /// No description provided for @markedByParent.
  ///
  /// In en, this message translates to:
  /// **'Marked by parent'**
  String get markedByParent;

  /// No description provided for @verifiedBy.
  ///
  /// In en, this message translates to:
  /// **'Verified by {name}'**
  String verifiedBy(String name);

  /// No description provided for @due.
  ///
  /// In en, this message translates to:
  /// **'due'**
  String get due;

  /// No description provided for @overdue.
  ///
  /// In en, this message translates to:
  /// **'overdue'**
  String get overdue;

  /// No description provided for @legend.
  ///
  /// In en, this message translates to:
  /// **'Solid green = recorded by a health post. Light green = marked by you. Based on Nepal\'s National Immunization Programme.'**
  String get legend;

  /// No description provided for @nothingHere.
  ///
  /// In en, this message translates to:
  /// **'Nothing here'**
  String get nothingHere;

  /// No description provided for @waitingSync.
  ///
  /// In en, this message translates to:
  /// **'Waiting to sync'**
  String get waitingSync;

  /// No description provided for @markTitle.
  ///
  /// In en, this message translates to:
  /// **'Mark {age} vaccines as given'**
  String markTitle(String age);

  /// No description provided for @markSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{name} · Due {date}'**
  String markSubtitle(String name, String date);

  /// No description provided for @dateGiven.
  ///
  /// In en, this message translates to:
  /// **'Date given'**
  String get dateGiven;

  /// No description provided for @todaySuffix.
  ///
  /// In en, this message translates to:
  /// **'(today)'**
  String get todaySuffix;

  /// No description provided for @whereGiven.
  ///
  /// In en, this message translates to:
  /// **'Where was it given?'**
  String get whereGiven;

  /// No description provided for @otherPlace.
  ///
  /// In en, this message translates to:
  /// **'Somewhere else'**
  String get otherPlace;

  /// No description provided for @addPhoto.
  ///
  /// In en, this message translates to:
  /// **'Add photo of vaccine card'**
  String get addPhoto;

  /// No description provided for @addPhotoDesc.
  ///
  /// In en, this message translates to:
  /// **'Optional — helps the health worker verify'**
  String get addPhotoDesc;

  /// No description provided for @markNote.
  ///
  /// In en, this message translates to:
  /// **'This will show as \"Marked by you\" until a health worker verifies it. You can undo it if needed.'**
  String get markNote;

  /// No description provided for @saveAsGiven.
  ///
  /// In en, this message translates to:
  /// **'Save as given'**
  String get saveAsGiven;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @savedAsGiven.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 dose marked as given} other{{count} doses marked as given}}'**
  String savedAsGiven(int count);

  /// No description provided for @savedOffline.
  ///
  /// In en, this message translates to:
  /// **'Saved on this phone. It will sync when you are online.'**
  String get savedOffline;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @undone.
  ///
  /// In en, this message translates to:
  /// **'Mark undone'**
  String get undone;

  /// No description provided for @selectAtLeastOne.
  ///
  /// In en, this message translates to:
  /// **'Select at least one vaccine'**
  String get selectAtLeastOne;

  /// No description provided for @undoMark.
  ///
  /// In en, this message translates to:
  /// **'Undo \"marked as given\"'**
  String get undoMark;

  /// No description provided for @photoNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'Photo upload will come in a later version. Show the paper card at your next visit.'**
  String get photoNotAvailable;

  /// No description provided for @notificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notificationsTitle;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @earlier.
  ///
  /// In en, this message translates to:
  /// **'Earlier'**
  String get earlier;

  /// No description provided for @markAllRead.
  ///
  /// In en, this message translates to:
  /// **'Mark all as read'**
  String get markAllRead;

  /// No description provided for @noNotifications.
  ///
  /// In en, this message translates to:
  /// **'No notifications yet'**
  String get noNotifications;

  /// No description provided for @noNotificationsDesc.
  ///
  /// In en, this message translates to:
  /// **'Reminders and updates from your health post will appear here.'**
  String get noNotificationsDesc;

  /// No description provided for @reminders.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get reminders;

  /// No description provided for @remindersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'For {name} and {more}'**
  String remindersSubtitle(String name, String more);

  /// No description provided for @whenToRemind.
  ///
  /// In en, this message translates to:
  /// **'When to remind me'**
  String get whenToRemind;

  /// No description provided for @daysBefore.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day before} other{{count} days before}}'**
  String daysBefore(int count);

  /// No description provided for @onTheDay.
  ///
  /// In en, this message translates to:
  /// **'On the day'**
  String get onTheDay;

  /// No description provided for @atTime.
  ///
  /// In en, this message translates to:
  /// **'8:00 AM'**
  String get atTime;

  /// No description provided for @howToRemind.
  ///
  /// In en, this message translates to:
  /// **'How to remind me'**
  String get howToRemind;

  /// No description provided for @appNotification.
  ///
  /// In en, this message translates to:
  /// **'App notification'**
  String get appNotification;

  /// No description provided for @smsTo.
  ///
  /// In en, this message translates to:
  /// **'SMS to {phone}'**
  String smsTo(String phone);

  /// No description provided for @smsWorksOffline.
  ///
  /// In en, this message translates to:
  /// **'Works on any phone, no internet needed'**
  String get smsWorksOffline;

  /// No description provided for @reminderLanguage.
  ///
  /// In en, this message translates to:
  /// **'Reminder language'**
  String get reminderLanguage;

  /// No description provided for @smsPreview.
  ///
  /// In en, this message translates to:
  /// **'SMS preview'**
  String get smsPreview;

  /// No description provided for @settingsSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get settingsSaved;

  /// No description provided for @myChildren.
  ///
  /// In en, this message translates to:
  /// **'My children'**
  String get myChildren;

  /// No description provided for @linkedTo.
  ///
  /// In en, this message translates to:
  /// **'Linked to {phone}'**
  String linkedTo(String phone);

  /// No description provided for @nextDoseIn.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Next dose today} =1{Next dose tomorrow} other{Next dose in {count} days}}'**
  String nextDoseIn(int count);

  /// No description provided for @dosesOverdue.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 dose overdue} other{{count} doses overdue}}'**
  String dosesOverdue(int count);

  /// No description provided for @allDosesDone.
  ///
  /// In en, this message translates to:
  /// **'All doses done'**
  String get allDosesDone;

  /// No description provided for @childrenAutoLink.
  ///
  /// In en, this message translates to:
  /// **'Children your health post registers with this number appear here automatically.'**
  String get childrenAutoLink;

  /// No description provided for @healthPostsNear.
  ///
  /// In en, this message translates to:
  /// **'Health posts near you'**
  String get healthPostsNear;

  /// No description provided for @basedOnLocation.
  ///
  /// In en, this message translates to:
  /// **'Based on your ward'**
  String get basedOnLocation;

  /// No description provided for @yourHealthPost.
  ///
  /// In en, this message translates to:
  /// **'Your health post'**
  String get yourHealthPost;

  /// No description provided for @otherHealthPosts.
  ///
  /// In en, this message translates to:
  /// **'Other health posts nearby'**
  String get otherHealthPosts;

  /// No description provided for @registered.
  ///
  /// In en, this message translates to:
  /// **'Registered'**
  String get registered;

  /// No description provided for @vaccination.
  ///
  /// In en, this message translates to:
  /// **'Vaccination: {days}'**
  String vaccination(String days);

  /// No description provided for @nextSession.
  ///
  /// In en, this message translates to:
  /// **'Next session: {when}'**
  String nextSession(String when);

  /// No description provided for @getDirections.
  ///
  /// In en, this message translates to:
  /// **'Get directions'**
  String get getDirections;

  /// No description provided for @call.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get call;

  /// No description provided for @kmAway.
  ///
  /// In en, this message translates to:
  /// **'{km} km'**
  String kmAway(String km);

  /// No description provided for @ward.
  ///
  /// In en, this message translates to:
  /// **'Ward {n}'**
  String ward(String n);

  /// No description provided for @searchHealthPosts.
  ///
  /// In en, this message translates to:
  /// **'Search by name or municipality'**
  String get searchHealthPosts;

  /// No description provided for @useMyHealthPost.
  ///
  /// In en, this message translates to:
  /// **'Set as my health post'**
  String get useMyHealthPost;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @parentLabel.
  ///
  /// In en, this message translates to:
  /// **'Parent'**
  String get parentLabel;

  /// No description provided for @myHealthPost.
  ///
  /// In en, this message translates to:
  /// **'My health post'**
  String get myHealthPost;

  /// No description provided for @remindersMenu.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get remindersMenu;

  /// No description provided for @remindersValue.
  ///
  /// In en, this message translates to:
  /// **'{days} days before · App + SMS'**
  String remindersValue(String days);

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @privacyData.
  ///
  /// In en, this message translates to:
  /// **'Privacy & data'**
  String get privacyData;

  /// No description provided for @privacyDataValue.
  ///
  /// In en, this message translates to:
  /// **'Share with my health post only'**
  String get privacyDataValue;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get logout;

  /// No description provided for @logoutConfirm.
  ///
  /// In en, this message translates to:
  /// **'Log out of Khop?'**
  String get logoutConfirm;

  /// No description provided for @editName.
  ///
  /// In en, this message translates to:
  /// **'Edit name'**
  String get editName;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @appVersion.
  ///
  /// In en, this message translates to:
  /// **'Khop {version}'**
  String appVersion(String version);

  /// No description provided for @childrenCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No children} =1{1 child} other{{count} children}}'**
  String childrenCount(int count);

  /// No description provided for @chatWithHealthPost.
  ///
  /// In en, this message translates to:
  /// **'Chat with your health post'**
  String get chatWithHealthPost;

  /// No description provided for @chatOnlyNote.
  ///
  /// In en, this message translates to:
  /// **'Only your health post can message you here. Never share your number with strangers.'**
  String get chatOnlyNote;

  /// No description provided for @typeMessage.
  ///
  /// In en, this message translates to:
  /// **'Write a message…'**
  String get typeMessage;

  /// No description provided for @send.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get send;

  /// No description provided for @noMessages.
  ///
  /// In en, this message translates to:
  /// **'No messages yet'**
  String get noMessages;

  /// No description provided for @noMessagesDesc.
  ///
  /// In en, this message translates to:
  /// **'Your health post can send you updates here.'**
  String get noMessagesDesc;

  /// No description provided for @quickWillBeThere.
  ///
  /// In en, this message translates to:
  /// **'We\'ll be there'**
  String get quickWillBeThere;

  /// No description provided for @quickChangeTime.
  ///
  /// In en, this message translates to:
  /// **'Change time'**
  String get quickChangeTime;

  /// No description provided for @quickPleaseCall.
  ///
  /// In en, this message translates to:
  /// **'Please call me'**
  String get quickPleaseCall;

  /// No description provided for @vaccineCardOf.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s vaccine card'**
  String vaccineCardOf(String name);

  /// No description provided for @cardSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Born {date} · {post}'**
  String cardSubtitle(String date, String post);

  /// No description provided for @allUpToDate.
  ///
  /// In en, this message translates to:
  /// **'All vaccines up to {age} done'**
  String allUpToDate(String age);

  /// No description provided for @verifiedCount.
  ///
  /// In en, this message translates to:
  /// **'{verified} verified · {marked} marked by parent'**
  String verifiedCount(String verified, String marked);

  /// No description provided for @shareCard.
  ///
  /// In en, this message translates to:
  /// **'Share vaccine card (PDF)'**
  String get shareCard;

  /// No description provided for @lot.
  ///
  /// In en, this message translates to:
  /// **'Lot {n}'**
  String lot(String n);

  /// No description provided for @notGivenYet.
  ///
  /// In en, this message translates to:
  /// **'Not given yet'**
  String get notGivenYet;

  /// No description provided for @hpDashboardGreeting.
  ///
  /// In en, this message translates to:
  /// **'Namaste, {name}'**
  String hpDashboardGreeting(String name);

  /// No description provided for @statOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get statOverdue;

  /// No description provided for @statDueWeek.
  ///
  /// In en, this message translates to:
  /// **'Due this week'**
  String get statDueWeek;

  /// No description provided for @statToVerify.
  ///
  /// In en, this message translates to:
  /// **'To verify'**
  String get statToVerify;

  /// No description provided for @tabOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue ({n})'**
  String tabOverdue(String n);

  /// No description provided for @tabDue.
  ///
  /// In en, this message translates to:
  /// **'Due ({n})'**
  String tabDue(String n);

  /// No description provided for @tabVerify.
  ///
  /// In en, this message translates to:
  /// **'To verify ({n})'**
  String tabVerify(String n);

  /// No description provided for @sms.
  ///
  /// In en, this message translates to:
  /// **'SMS'**
  String get sms;

  /// No description provided for @markGiven.
  ///
  /// In en, this message translates to:
  /// **'Mark given'**
  String get markGiven;

  /// No description provided for @verify.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get verify;

  /// No description provided for @motherOf.
  ///
  /// In en, this message translates to:
  /// **'Mother: {name}'**
  String motherOf(String name);

  /// No description provided for @guardianOf.
  ///
  /// In en, this message translates to:
  /// **'{relation}: {name}'**
  String guardianOf(String relation, String name);

  /// No description provided for @recordDose.
  ///
  /// In en, this message translates to:
  /// **'Record a dose'**
  String get recordDose;

  /// No description provided for @nobodyOverdue.
  ///
  /// In en, this message translates to:
  /// **'Nobody is overdue'**
  String get nobodyOverdue;

  /// No description provided for @nobodyOverdueDesc.
  ///
  /// In en, this message translates to:
  /// **'Great work — every child in your area is on time.'**
  String get nobodyOverdueDesc;

  /// No description provided for @nobodyDue.
  ///
  /// In en, this message translates to:
  /// **'No vaccines due this week'**
  String get nobodyDue;

  /// No description provided for @nothingToVerify.
  ///
  /// In en, this message translates to:
  /// **'No reports to verify'**
  String get nothingToVerify;

  /// No description provided for @nothingToVerifyDesc.
  ///
  /// In en, this message translates to:
  /// **'When parents mark doses as given, they appear here.'**
  String get nothingToVerifyDesc;

  /// No description provided for @staffRequestsBanner.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 staff request waiting} other{{count} staff requests waiting}}'**
  String staffRequestsBanner(int count);

  /// No description provided for @markedGivenOn.
  ///
  /// In en, this message translates to:
  /// **'Marked given {date}'**
  String markedGivenOn(String date);

  /// No description provided for @contactParent.
  ///
  /// In en, this message translates to:
  /// **'Contact parent'**
  String get contactParent;

  /// No description provided for @callParent.
  ///
  /// In en, this message translates to:
  /// **'Call {name}'**
  String callParent(String name);

  /// No description provided for @smsTemplate.
  ///
  /// In en, this message translates to:
  /// **'SMS template'**
  String get smsTemplate;

  /// No description provided for @nepaliText.
  ///
  /// In en, this message translates to:
  /// **'Nepali'**
  String get nepaliText;

  /// No description provided for @englishText.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get englishText;

  /// No description provided for @sendSms.
  ///
  /// In en, this message translates to:
  /// **'Send SMS'**
  String get sendSms;

  /// No description provided for @openSmsApp.
  ///
  /// In en, this message translates to:
  /// **'Open in SMS app'**
  String get openSmsApp;

  /// No description provided for @smsSent.
  ///
  /// In en, this message translates to:
  /// **'SMS sent'**
  String get smsSent;

  /// No description provided for @lastContacted.
  ///
  /// In en, this message translates to:
  /// **'Last SMS {when}'**
  String lastContacted(String when);

  /// No description provided for @dueVaccines.
  ///
  /// In en, this message translates to:
  /// **'Due vaccines'**
  String get dueVaccines;

  /// No description provided for @verifyReport.
  ///
  /// In en, this message translates to:
  /// **'Verify parent report'**
  String get verifyReport;

  /// No description provided for @reportedBy.
  ///
  /// In en, this message translates to:
  /// **'Marked as given by {name}'**
  String reportedBy(String name);

  /// No description provided for @checkCard.
  ///
  /// In en, this message translates to:
  /// **'Check the child\'s card or your register before you verify.'**
  String get checkCard;

  /// No description provided for @lotNumber.
  ///
  /// In en, this message translates to:
  /// **'Lot number'**
  String get lotNumber;

  /// No description provided for @optional.
  ///
  /// In en, this message translates to:
  /// **'optional'**
  String get optional;

  /// No description provided for @verifyDoses.
  ///
  /// In en, this message translates to:
  /// **'Verify {count, plural, =1{1 dose} other{{count} doses}}'**
  String verifyDoses(int count);

  /// No description provided for @notGiven.
  ///
  /// In en, this message translates to:
  /// **'Not given'**
  String get notGiven;

  /// No description provided for @notGivenReason.
  ///
  /// In en, this message translates to:
  /// **'Tell the parent why (optional)'**
  String get notGivenReason;

  /// No description provided for @verified.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get verified;

  /// No description provided for @reportRejected.
  ///
  /// In en, this message translates to:
  /// **'Report sent back to the parent'**
  String get reportRejected;

  /// No description provided for @recordADose.
  ///
  /// In en, this message translates to:
  /// **'Record a dose'**
  String get recordADose;

  /// No description provided for @recordFor.
  ///
  /// In en, this message translates to:
  /// **'For {name} · {age}'**
  String recordFor(String name, String age);

  /// No description provided for @dueToday.
  ///
  /// In en, this message translates to:
  /// **'Due now'**
  String get dueToday;

  /// No description provided for @recordDoses.
  ///
  /// In en, this message translates to:
  /// **'Record {count, plural, =1{1 dose} other{{count} doses}}'**
  String recordDoses(int count);

  /// No description provided for @recorded.
  ///
  /// In en, this message translates to:
  /// **'Recorded'**
  String get recorded;

  /// No description provided for @alreadyRecorded.
  ///
  /// In en, this message translates to:
  /// **'Already recorded'**
  String get alreadyRecorded;

  /// No description provided for @registerChild.
  ///
  /// In en, this message translates to:
  /// **'Register a child'**
  String get registerChild;

  /// No description provided for @registerChildIntro.
  ///
  /// In en, this message translates to:
  /// **'The parent gets an SMS and sees this child when they open Khop.'**
  String get registerChildIntro;

  /// No description provided for @parentName.
  ///
  /// In en, this message translates to:
  /// **'Parent / guardian name'**
  String get parentName;

  /// No description provided for @parentPhone.
  ///
  /// In en, this message translates to:
  /// **'Parent\'s mobile number'**
  String get parentPhone;

  /// No description provided for @sendInvite.
  ///
  /// In en, this message translates to:
  /// **'Send SMS invite to the parent'**
  String get sendInvite;

  /// No description provided for @dosesGivenBefore.
  ///
  /// In en, this message translates to:
  /// **'Doses already given'**
  String get dosesGivenBefore;

  /// No description provided for @registerSave.
  ///
  /// In en, this message translates to:
  /// **'Register child'**
  String get registerSave;

  /// No description provided for @childRegistered.
  ///
  /// In en, this message translates to:
  /// **'{name} registered'**
  String childRegistered(String name);

  /// No description provided for @staffRequests.
  ///
  /// In en, this message translates to:
  /// **'Staff requests'**
  String get staffRequests;

  /// No description provided for @staffRequestsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{post} · you are the in-charge'**
  String staffRequestsSubtitle(String post);

  /// No description provided for @pendingTab.
  ///
  /// In en, this message translates to:
  /// **'Pending ({n})'**
  String pendingTab(String n);

  /// No description provided for @activeTab.
  ///
  /// In en, this message translates to:
  /// **'Active staff ({n})'**
  String activeTab(String n);

  /// No description provided for @pending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get pending;

  /// No description provided for @decline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get decline;

  /// No description provided for @approve.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get approve;

  /// No description provided for @removeAccess.
  ///
  /// In en, this message translates to:
  /// **'Remove access'**
  String get removeAccess;

  /// No description provided for @requestedAt.
  ///
  /// In en, this message translates to:
  /// **'Requested {when}'**
  String requestedAt(String when);

  /// No description provided for @staffInfo.
  ///
  /// In en, this message translates to:
  /// **'Approved staff can see and update records of children at this health post. You can remove access anytime from Active staff.'**
  String get staffInfo;

  /// No description provided for @noPendingRequests.
  ///
  /// In en, this message translates to:
  /// **'No pending requests'**
  String get noPendingRequests;

  /// No description provided for @noPendingDesc.
  ///
  /// In en, this message translates to:
  /// **'Share your health post code so staff can join.'**
  String get noPendingDesc;

  /// No description provided for @roleFchv.
  ///
  /// In en, this message translates to:
  /// **'FCHV'**
  String get roleFchv;

  /// No description provided for @roleFchvLong.
  ///
  /// In en, this message translates to:
  /// **'FCHV (महिला स्वास्थ्य स्वयंसेविका)'**
  String get roleFchvLong;

  /// No description provided for @roleHealthWorker.
  ///
  /// In en, this message translates to:
  /// **'Health worker'**
  String get roleHealthWorker;

  /// No description provided for @roleInCharge.
  ///
  /// In en, this message translates to:
  /// **'In-charge'**
  String get roleInCharge;

  /// No description provided for @approvedMsg.
  ///
  /// In en, this message translates to:
  /// **'{name} can now see records'**
  String approvedMsg(String name);

  /// No description provided for @declinedMsg.
  ///
  /// In en, this message translates to:
  /// **'Request declined'**
  String get declinedMsg;

  /// No description provided for @children.
  ///
  /// In en, this message translates to:
  /// **'Children'**
  String get children;

  /// No description provided for @childrenSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{count} children · {post}'**
  String childrenSubtitle(String count, String post);

  /// No description provided for @searchChildren.
  ///
  /// In en, this message translates to:
  /// **'Search child, parent or phone'**
  String get searchChildren;

  /// No description provided for @filterOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get filterOverdue;

  /// No description provided for @filterUpToDate.
  ///
  /// In en, this message translates to:
  /// **'Up to date'**
  String get filterUpToDate;

  /// No description provided for @filterToVerify.
  ///
  /// In en, this message translates to:
  /// **'To verify'**
  String get filterToVerify;

  /// No description provided for @noChildrenFound.
  ///
  /// In en, this message translates to:
  /// **'No children found'**
  String get noChildrenFound;

  /// No description provided for @noChildrenFoundDesc.
  ///
  /// In en, this message translates to:
  /// **'Try another name, or register a new child.'**
  String get noChildrenFoundDesc;

  /// No description provided for @upToDate.
  ///
  /// In en, this message translates to:
  /// **'Up to date'**
  String get upToDate;

  /// No description provided for @childProfile.
  ///
  /// In en, this message translates to:
  /// **'Child profile'**
  String get childProfile;

  /// No description provided for @callGuardian.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get callGuardian;

  /// No description provided for @dosesSummary.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} doses · {verified} verified'**
  String dosesSummary(String done, String total, String verified);

  /// No description provided for @joinHealthPost.
  ///
  /// In en, this message translates to:
  /// **'Join your health post'**
  String get joinHealthPost;

  /// No description provided for @joinIntro.
  ///
  /// In en, this message translates to:
  /// **'Enter the code your health post in-charge shared with you. They\'ll approve your request before you can see children\'s records.'**
  String get joinIntro;

  /// No description provided for @yourFullName.
  ///
  /// In en, this message translates to:
  /// **'Your full name'**
  String get yourFullName;

  /// No description provided for @healthPostCode.
  ///
  /// In en, this message translates to:
  /// **'Health post code'**
  String get healthPostCode;

  /// No description provided for @noCode.
  ///
  /// In en, this message translates to:
  /// **'No code? Ask your health post in-charge for the 6-character code.'**
  String get noCode;

  /// No description provided for @yourRole.
  ///
  /// In en, this message translates to:
  /// **'Your role'**
  String get yourRole;

  /// No description provided for @wardYouCover.
  ///
  /// In en, this message translates to:
  /// **'Ward you cover'**
  String get wardYouCover;

  /// No description provided for @sendRequest.
  ///
  /// In en, this message translates to:
  /// **'Send request'**
  String get sendRequest;

  /// No description provided for @codeNotFound.
  ///
  /// In en, this message translates to:
  /// **'No approved health post has this code'**
  String get codeNotFound;

  /// No description provided for @orRegister.
  ///
  /// In en, this message translates to:
  /// **'Are you the in-charge? Register your health post'**
  String get orRegister;

  /// No description provided for @requestSent.
  ///
  /// In en, this message translates to:
  /// **'Request sent'**
  String get requestSent;

  /// No description provided for @waitingApproval.
  ///
  /// In en, this message translates to:
  /// **'Waiting for approval'**
  String get waitingApproval;

  /// No description provided for @waitingIntro.
  ///
  /// In en, this message translates to:
  /// **'We\'ve sent your request to the in-charge of {post}. They\'ll approve it from their Khop app.'**
  String waitingIntro(String post);

  /// No description provided for @phoneVerified.
  ///
  /// In en, this message translates to:
  /// **'Phone number verified'**
  String get phoneVerified;

  /// No description provided for @requestSentStep.
  ///
  /// In en, this message translates to:
  /// **'Request sent to in-charge'**
  String get requestSentStep;

  /// No description provided for @approvedByInCharge.
  ///
  /// In en, this message translates to:
  /// **'Approved by in-charge'**
  String get approvedByInCharge;

  /// No description provided for @usuallyDay.
  ///
  /// In en, this message translates to:
  /// **'Usually within a day'**
  String get usuallyDay;

  /// No description provided for @waitingInfo.
  ///
  /// In en, this message translates to:
  /// **'Until you\'re approved you can\'t see any child\'s records. This keeps families\' health data safe.'**
  String get waitingInfo;

  /// No description provided for @checkAgain.
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get checkAgain;

  /// No description provided for @callHealthPost.
  ///
  /// In en, this message translates to:
  /// **'Call the health post'**
  String get callHealthPost;

  /// No description provided for @stillPending.
  ///
  /// In en, this message translates to:
  /// **'Still waiting for approval'**
  String get stillPending;

  /// No description provided for @requestDeclined.
  ///
  /// In en, this message translates to:
  /// **'Your request was declined'**
  String get requestDeclined;

  /// No description provided for @requestDeclinedDesc.
  ///
  /// In en, this message translates to:
  /// **'Check the code with your in-charge and try again.'**
  String get requestDeclinedDesc;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// No description provided for @registerHealthPost.
  ///
  /// In en, this message translates to:
  /// **'Register your health post'**
  String get registerHealthPost;

  /// No description provided for @forInCharge.
  ///
  /// In en, this message translates to:
  /// **'For the health post in-charge'**
  String get forInCharge;

  /// No description provided for @registerIntro.
  ///
  /// In en, this message translates to:
  /// **'We\'ll check these details before your health post goes live on Khop.'**
  String get registerIntro;

  /// No description provided for @hpName.
  ///
  /// In en, this message translates to:
  /// **'Health post name'**
  String get hpName;

  /// No description provided for @hpNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Ward 5 Health Post'**
  String get hpNameHint;

  /// No description provided for @district.
  ///
  /// In en, this message translates to:
  /// **'District'**
  String get district;

  /// No description provided for @municipality.
  ///
  /// In en, this message translates to:
  /// **'Municipality'**
  String get municipality;

  /// No description provided for @municipalityHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Tokha'**
  String get municipalityHint;

  /// No description provided for @wardNo.
  ///
  /// In en, this message translates to:
  /// **'Ward no.'**
  String get wardNo;

  /// No description provided for @facilityCode.
  ///
  /// In en, this message translates to:
  /// **'Facility code'**
  String get facilityCode;

  /// No description provided for @facilityCodeHint.
  ///
  /// In en, this message translates to:
  /// **'Official facility code'**
  String get facilityCodeHint;

  /// No description provided for @yourNameInCharge.
  ///
  /// In en, this message translates to:
  /// **'Your name (in-charge)'**
  String get yourNameInCharge;

  /// No description provided for @inChargeHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Hari Prasad Adhikari'**
  String get inChargeHint;

  /// No description provided for @hpPhone.
  ///
  /// In en, this message translates to:
  /// **'Health post phone'**
  String get hpPhone;

  /// No description provided for @vaccinationDays.
  ///
  /// In en, this message translates to:
  /// **'Vaccination days and time'**
  String get vaccinationDays;

  /// No description provided for @vaccinationDaysHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Sun–Fri, 10 AM – 2 PM'**
  String get vaccinationDaysHint;

  /// No description provided for @photoLetter.
  ///
  /// In en, this message translates to:
  /// **'Photo of official letter or staff ID'**
  String get photoLetter;

  /// No description provided for @photoLetterDesc.
  ///
  /// In en, this message translates to:
  /// **'Shows you\'re the in-charge of this health post'**
  String get photoLetterDesc;

  /// No description provided for @select.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get select;

  /// No description provided for @submitReview.
  ///
  /// In en, this message translates to:
  /// **'Submit for review'**
  String get submitReview;

  /// No description provided for @applicationSent.
  ///
  /// In en, this message translates to:
  /// **'Application sent'**
  String get applicationSent;

  /// No description provided for @checkingPost.
  ///
  /// In en, this message translates to:
  /// **'We\'re checking your health post'**
  String get checkingPost;

  /// No description provided for @checkingIntro.
  ///
  /// In en, this message translates to:
  /// **'The Khop team will confirm with your health post or the municipality health section. This usually takes 1–2 working days.'**
  String get checkingIntro;

  /// No description provided for @detailsSubmitted.
  ///
  /// In en, this message translates to:
  /// **'Details submitted'**
  String get detailsSubmitted;

  /// No description provided for @facilityCodeGiven.
  ///
  /// In en, this message translates to:
  /// **'Facility code provided'**
  String get facilityCodeGiven;

  /// No description provided for @verifiedByKhop.
  ///
  /// In en, this message translates to:
  /// **'Verified by Khop team'**
  String get verifiedByKhop;

  /// No description provided for @workingDays.
  ///
  /// In en, this message translates to:
  /// **'1–2 working days'**
  String get workingDays;

  /// No description provided for @inReview.
  ///
  /// In en, this message translates to:
  /// **'In review'**
  String get inReview;

  /// No description provided for @smsWhenApproved.
  ///
  /// In en, this message translates to:
  /// **'We\'ll send you an SMS as soon as your health post is approved.'**
  String get smsWhenApproved;

  /// No description provided for @editDetails.
  ///
  /// In en, this message translates to:
  /// **'Contact Khop'**
  String get editDetails;

  /// No description provided for @rejectedTitle.
  ///
  /// In en, this message translates to:
  /// **'Registration not approved'**
  String get rejectedTitle;

  /// No description provided for @postOnKhop.
  ///
  /// In en, this message translates to:
  /// **'{post} is on Khop'**
  String postOnKhop(String post);

  /// No description provided for @shareCodeIntro.
  ///
  /// In en, this message translates to:
  /// **'You\'re the in-charge. Share this code with your FCHVs and staff so they can join.'**
  String get shareCodeIntro;

  /// No description provided for @copy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copy;

  /// No description provided for @copied.
  ///
  /// In en, this message translates to:
  /// **'Code copied'**
  String get copied;

  /// No description provided for @shareBySms.
  ///
  /// In en, this message translates to:
  /// **'Share by SMS'**
  String get shareBySms;

  /// No description provided for @step1.
  ///
  /// In en, this message translates to:
  /// **'Staff enter this code on “Join your health post”'**
  String get step1;

  /// No description provided for @step2.
  ///
  /// In en, this message translates to:
  /// **'Their requests appear in Staff requests'**
  String get step2;

  /// No description provided for @step3.
  ///
  /// In en, this message translates to:
  /// **'You approve them — then they can see records'**
  String get step3;

  /// No description provided for @goDashboard.
  ///
  /// In en, this message translates to:
  /// **'Go to dashboard'**
  String get goDashboard;

  /// No description provided for @reviewRequests.
  ///
  /// In en, this message translates to:
  /// **'Review staff requests'**
  String get reviewRequests;

  /// No description provided for @shareCodeSms.
  ///
  /// In en, this message translates to:
  /// **'Join {post} on Khop with code {code}. Download Khop and choose \"Health post / FCHV\".'**
  String shareCodeSms(String post, String code);

  /// No description provided for @sessions.
  ///
  /// In en, this message translates to:
  /// **'Vaccination sessions'**
  String get sessions;

  /// No description provided for @sessionsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{post}'**
  String sessionsSubtitle(String post);

  /// No description provided for @upcomingSessions.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get upcomingSessions;

  /// No description provided for @pastSessions.
  ///
  /// In en, this message translates to:
  /// **'Past'**
  String get pastSessions;

  /// No description provided for @addSession.
  ///
  /// In en, this message translates to:
  /// **'Add session'**
  String get addSession;

  /// No description provided for @expectedChildren.
  ///
  /// In en, this message translates to:
  /// **'{count} children expected'**
  String expectedChildren(String count);

  /// No description provided for @notifyParents.
  ///
  /// In en, this message translates to:
  /// **'Notify parents'**
  String get notifyParents;

  /// No description provided for @parentsNotified.
  ///
  /// In en, this message translates to:
  /// **'{count} parents notified'**
  String parentsNotified(String count);

  /// No description provided for @place.
  ///
  /// In en, this message translates to:
  /// **'Place'**
  String get place;

  /// No description provided for @startTime.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get startTime;

  /// No description provided for @endTime.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get endTime;

  /// No description provided for @date.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get date;

  /// No description provided for @noSessions.
  ///
  /// In en, this message translates to:
  /// **'No sessions planned'**
  String get noSessions;

  /// No description provided for @noSessionsDesc.
  ///
  /// In en, this message translates to:
  /// **'Add the next vaccination day so parents get a reminder.'**
  String get noSessionsDesc;

  /// No description provided for @reports.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get reports;

  /// No description provided for @reportsMonth.
  ///
  /// In en, this message translates to:
  /// **'Monthly report'**
  String get reportsMonth;

  /// No description provided for @dosesGiven.
  ///
  /// In en, this message translates to:
  /// **'Doses given'**
  String get dosesGiven;

  /// No description provided for @coverage.
  ///
  /// In en, this message translates to:
  /// **'Fully vaccinated (12–23 months)'**
  String get coverage;

  /// No description provided for @byVaccine.
  ///
  /// In en, this message translates to:
  /// **'Doses by vaccine'**
  String get byVaccine;

  /// No description provided for @dropout.
  ///
  /// In en, this message translates to:
  /// **'Penta 1 → Penta 3 dropout'**
  String get dropout;

  /// No description provided for @shareReport.
  ///
  /// In en, this message translates to:
  /// **'Share report'**
  String get shareReport;

  /// No description provided for @childrenRegistered.
  ///
  /// In en, this message translates to:
  /// **'Children registered'**
  String get childrenRegistered;

  /// No description provided for @hpMessages.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get hpMessages;

  /// No description provided for @noConversations.
  ///
  /// In en, this message translates to:
  /// **'No conversations yet'**
  String get noConversations;

  /// No description provided for @errorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get errorGeneric;

  /// No description provided for @errorNetwork.
  ///
  /// In en, this message translates to:
  /// **'No internet connection. Showing saved data.'**
  String get errorNetwork;

  /// No description provided for @errorOffline.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline'**
  String get errorOffline;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get loading;

  /// No description provided for @showingSaved.
  ///
  /// In en, this message translates to:
  /// **'Offline — showing saved data from {when}'**
  String showingSaved(String when);

  /// No description provided for @sessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Please log in again'**
  String get sessionExpired;

  /// No description provided for @pendingSync.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 change waiting to sync} other{{count} changes waiting to sync}}'**
  String pendingSync(int count);

  /// No description provided for @synced.
  ///
  /// In en, this message translates to:
  /// **'All changes synced'**
  String get synced;

  /// No description provided for @yes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get yes;

  /// No description provided for @no.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get no;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @admin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get admin;

  /// No description provided for @adminApprovals.
  ///
  /// In en, this message translates to:
  /// **'Health post approvals'**
  String get adminApprovals;

  /// No description provided for @noPendingPosts.
  ///
  /// In en, this message translates to:
  /// **'No health posts waiting for review'**
  String get noPendingPosts;

  /// No description provided for @wasDue.
  ///
  /// In en, this message translates to:
  /// **'Was due {date}'**
  String wasDue(String date);

  /// No description provided for @givenToday.
  ///
  /// In en, this message translates to:
  /// **'Given today'**
  String get givenToday;

  /// No description provided for @tplOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue reminder'**
  String get tplOverdue;

  /// No description provided for @tplSession.
  ///
  /// In en, this message translates to:
  /// **'Session day'**
  String get tplSession;

  /// No description provided for @tplOwn.
  ///
  /// In en, this message translates to:
  /// **'Write my own'**
  String get tplOwn;

  /// No description provided for @onlyStaffSee.
  ///
  /// In en, this message translates to:
  /// **'Only approved staff at your health post can see this parent\'s number.'**
  String get onlyStaffSee;

  /// No description provided for @needsCheck.
  ///
  /// In en, this message translates to:
  /// **'Needs check'**
  String get needsCheck;

  /// No description provided for @reportedOn.
  ///
  /// In en, this message translates to:
  /// **'Reported {when}'**
  String reportedOn(String when);

  /// No description provided for @reportedAsGiven.
  ///
  /// In en, this message translates to:
  /// **'Reported as given'**
  String get reportedAsGiven;

  /// No description provided for @where.
  ///
  /// In en, this message translates to:
  /// **'Where'**
  String get where;

  /// No description provided for @photoFromParent.
  ///
  /// In en, this message translates to:
  /// **'Photo of vaccine card from parent'**
  String get photoFromParent;

  /// No description provided for @noPhoto.
  ///
  /// In en, this message translates to:
  /// **'No photo attached'**
  String get noPhoto;

  /// No description provided for @onceVerified.
  ///
  /// In en, this message translates to:
  /// **'Once verified, the parent can no longer undo these doses.'**
  String get onceVerified;

  /// No description provided for @dosesGivenToday.
  ///
  /// In en, this message translates to:
  /// **'Doses given today'**
  String get dosesGivenToday;

  /// No description provided for @lotHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. B2309'**
  String get lotHint;

  /// No description provided for @saveDoses.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Save 1 dose} other{Save {count} doses}}'**
  String saveDoses(int count);

  /// No description provided for @searchChildParent.
  ///
  /// In en, this message translates to:
  /// **'Search child or parent name'**
  String get searchChildParent;

  /// No description provided for @pickChildFirst.
  ///
  /// In en, this message translates to:
  /// **'Search and pick a child first'**
  String get pickChildFirst;

  /// No description provided for @registerSendInvite.
  ///
  /// In en, this message translates to:
  /// **'Register & send invite'**
  String get registerSendInvite;

  /// No description provided for @numberLinksInfo.
  ///
  /// In en, this message translates to:
  /// **'This number links the child to the parent\'s Khop app. We\'ll send them an SMS invite to sign in.'**
  String get numberLinksInfo;

  /// No description provided for @usesApp.
  ///
  /// In en, this message translates to:
  /// **'uses Khop app'**
  String get usesApp;

  /// No description provided for @noApp.
  ///
  /// In en, this message translates to:
  /// **'SMS only'**
  String get noApp;

  /// No description provided for @chat.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get chat;

  /// No description provided for @vaccineSchedule.
  ///
  /// In en, this message translates to:
  /// **'Vaccine schedule'**
  String get vaccineSchedule;

  /// No description provided for @dueOn.
  ///
  /// In en, this message translates to:
  /// **'Due {date}'**
  String dueOn(String date);

  /// No description provided for @registeredCount.
  ///
  /// In en, this message translates to:
  /// **'{post} · {count} registered'**
  String registeredCount(String post, String count);

  /// No description provided for @reasonOptional.
  ///
  /// In en, this message translates to:
  /// **'Reason (optional)'**
  String get reasonOptional;

  /// No description provided for @smsAllParents.
  ///
  /// In en, this message translates to:
  /// **'SMS all parents'**
  String get smsAllParents;

  /// No description provided for @viewList.
  ///
  /// In en, this message translates to:
  /// **'View list'**
  String get viewList;

  /// No description provided for @planned.
  ///
  /// In en, this message translates to:
  /// **'Planned'**
  String get planned;

  /// No description provided for @childrenDue.
  ///
  /// In en, this message translates to:
  /// **'{count} children due'**
  String childrenDue(String count);

  /// No description provided for @thisMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get thisMonth;

  /// No description provided for @lastMonth.
  ///
  /// In en, this message translates to:
  /// **'Last month'**
  String get lastMonth;

  /// No description provided for @completed.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get completed;

  /// No description provided for @downloadReport.
  ///
  /// In en, this message translates to:
  /// **'Download monthly report (PDF)'**
  String get downloadReport;

  /// No description provided for @landingParentTitle.
  ///
  /// In en, this message translates to:
  /// **'Parent or guardian'**
  String get landingParentTitle;

  /// No description provided for @landingParentDesc.
  ///
  /// In en, this message translates to:
  /// **'Track your child\'s vaccines, get reminders and keep a digital vaccine card.'**
  String get landingParentDesc;

  /// No description provided for @landingHpTitle.
  ///
  /// In en, this message translates to:
  /// **'Health post'**
  String get landingHpTitle;

  /// No description provided for @landingHpDesc.
  ///
  /// In en, this message translates to:
  /// **'For the in-charge, health workers and FCHVs: record doses and follow up with families.'**
  String get landingHpDesc;

  /// No description provided for @logIn.
  ///
  /// In en, this message translates to:
  /// **'Log in'**
  String get logIn;

  /// No description provided for @register.
  ///
  /// In en, this message translates to:
  /// **'Register'**
  String get register;

  /// No description provided for @adminLogin.
  ///
  /// In en, this message translates to:
  /// **'Admin login'**
  String get adminLogin;

  /// No description provided for @adminLoginSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Khop administrators only'**
  String get adminLoginSubtitle;

  /// No description provided for @adminIdentifier.
  ///
  /// In en, this message translates to:
  /// **'Admin email or phone'**
  String get adminIdentifier;

  /// No description provided for @parentLogin.
  ///
  /// In en, this message translates to:
  /// **'Parent login'**
  String get parentLogin;

  /// No description provided for @healthPostLogin.
  ///
  /// In en, this message translates to:
  /// **'Health post login'**
  String get healthPostLogin;

  /// No description provided for @hpLoginSubtitle.
  ///
  /// In en, this message translates to:
  /// **'In-charge, health workers and FCHVs'**
  String get hpLoginSubtitle;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePassword;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword;

  /// No description provided for @noAccount.
  ///
  /// In en, this message translates to:
  /// **'No account yet?'**
  String get noAccount;

  /// No description provided for @workersGetAccountInfo.
  ///
  /// In en, this message translates to:
  /// **'Health workers and FCHVs do not register themselves. Your in-charge creates your account and gives you a temporary password.'**
  String get workersGetAccountInfo;

  /// No description provided for @goParentLogin.
  ///
  /// In en, this message translates to:
  /// **'Go to Parent login'**
  String get goParentLogin;

  /// No description provided for @goHpLogin.
  ///
  /// In en, this message translates to:
  /// **'Go to Health post login'**
  String get goHpLogin;

  /// No description provided for @goAdminLogin.
  ///
  /// In en, this message translates to:
  /// **'Go to Admin login'**
  String get goAdminLogin;

  /// No description provided for @loginInstead.
  ///
  /// In en, this message translates to:
  /// **'Log in instead'**
  String get loginInstead;

  /// No description provided for @passwordHint.
  ///
  /// In en, this message translates to:
  /// **'At least {count} characters'**
  String passwordHint(int count);

  /// No description provided for @passwordTooShort.
  ///
  /// In en, this message translates to:
  /// **'Use at least {count} characters'**
  String passwordTooShort(int count);

  /// No description provided for @passwordsDontMatch.
  ///
  /// In en, this message translates to:
  /// **'The passwords do not match'**
  String get passwordsDontMatch;

  /// No description provided for @confirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get confirmPassword;

  /// No description provided for @newPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get newPassword;

  /// No description provided for @currentPassword.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get currentPassword;

  /// No description provided for @temporaryPassword.
  ///
  /// In en, this message translates to:
  /// **'Temporary password'**
  String get temporaryPassword;

  /// No description provided for @changePassword.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get changePassword;

  /// No description provided for @savePassword.
  ///
  /// In en, this message translates to:
  /// **'Save password'**
  String get savePassword;

  /// No description provided for @passwordChanged.
  ///
  /// In en, this message translates to:
  /// **'Password changed'**
  String get passwordChanged;

  /// No description provided for @setNewPassword.
  ///
  /// In en, this message translates to:
  /// **'Set a new password'**
  String get setNewPassword;

  /// No description provided for @setOwnPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Set your own password'**
  String get setOwnPasswordTitle;

  /// No description provided for @setOwnPasswordIntro.
  ///
  /// In en, this message translates to:
  /// **'Your in-charge gave you a temporary password. Choose a new one that only you know before you continue.'**
  String get setOwnPasswordIntro;

  /// No description provided for @forgotPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset password'**
  String get forgotPasswordTitle;

  /// No description provided for @resetStepPhone.
  ///
  /// In en, this message translates to:
  /// **'Your registered mobile number'**
  String get resetStepPhone;

  /// No description provided for @resetIntro.
  ///
  /// In en, this message translates to:
  /// **'We will send a code to this number. This resets your password; it does not log you in.'**
  String get resetIntro;

  /// No description provided for @passwordResetDone.
  ///
  /// In en, this message translates to:
  /// **'Password changed. Log in with your new password.'**
  String get passwordResetDone;

  /// No description provided for @nameTooShort.
  ///
  /// In en, this message translates to:
  /// **'Enter the full name'**
  String get nameTooShort;

  /// No description provided for @errWrongCredentials.
  ///
  /// In en, this message translates to:
  /// **'Wrong phone number or password.'**
  String get errWrongCredentials;

  /// No description provided for @errTriesLeft.
  ///
  /// In en, this message translates to:
  /// **'{count} tries left before the account is locked.'**
  String errTriesLeft(String count);

  /// No description provided for @errLocked.
  ///
  /// In en, this message translates to:
  /// **'Too many wrong passwords. This account is locked for {minutes} minutes. Try again later or reset your password.'**
  String errLocked(String minutes);

  /// No description provided for @errWrongPortalParent.
  ///
  /// In en, this message translates to:
  /// **'This is a parent account. Use Parent login.'**
  String get errWrongPortalParent;

  /// No description provided for @errWrongPortalHp.
  ///
  /// In en, this message translates to:
  /// **'This is a health post account. Use Health post login.'**
  String get errWrongPortalHp;

  /// No description provided for @errWrongPortalAdmin.
  ///
  /// In en, this message translates to:
  /// **'This is the admin account. Use Admin login.'**
  String get errWrongPortalAdmin;

  /// No description provided for @errPhoneRegistered.
  ///
  /// In en, this message translates to:
  /// **'This phone number already has a Khop account.'**
  String get errPhoneRegistered;

  /// No description provided for @errPhoneNotRegistered.
  ///
  /// In en, this message translates to:
  /// **'No Khop account uses this phone number. Check the number or register.'**
  String get errPhoneNotRegistered;

  /// No description provided for @errOtpWrong.
  ///
  /// In en, this message translates to:
  /// **'Wrong code. {count} attempts left.'**
  String errOtpWrong(String count);

  /// No description provided for @errOtpExpired.
  ///
  /// In en, this message translates to:
  /// **'This code has expired. Request a new one.'**
  String get errOtpExpired;

  /// No description provided for @errOtpLocked.
  ///
  /// In en, this message translates to:
  /// **'Too many wrong attempts. Request a new code.'**
  String get errOtpLocked;

  /// No description provided for @errOtpRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many codes requested. Please wait a few minutes.'**
  String get errOtpRateLimited;

  /// No description provided for @errVerificationExpired.
  ///
  /// In en, this message translates to:
  /// **'Your phone verification has expired. Verify your number again.'**
  String get errVerificationExpired;

  /// No description provided for @errAccountDisabled.
  ///
  /// In en, this message translates to:
  /// **'This account has been deactivated. Contact your health post in-charge.'**
  String get errAccountDisabled;

  /// No description provided for @errHpPending.
  ///
  /// In en, this message translates to:
  /// **'Your health post is waiting for admin approval.'**
  String get errHpPending;

  /// No description provided for @errHpRejected.
  ///
  /// In en, this message translates to:
  /// **'Your health post registration was not approved. Edit the details and send it again.'**
  String get errHpRejected;

  /// No description provided for @errHpSuspended.
  ///
  /// In en, this message translates to:
  /// **'This health post has been suspended by the Khop admin.'**
  String get errHpSuspended;

  /// No description provided for @errSamePassword.
  ///
  /// In en, this message translates to:
  /// **'Choose a new password that is different from the current one.'**
  String get errSamePassword;

  /// No description provided for @errCurrentPasswordWrong.
  ///
  /// In en, this message translates to:
  /// **'Your current password is not correct.'**
  String get errCurrentPasswordWrong;

  /// No description provided for @stepOf.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {total}'**
  String stepOf(String step, String total);

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @skipForNow.
  ///
  /// In en, this message translates to:
  /// **'Skip for now'**
  String get skipForNow;

  /// No description provided for @discardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get discardTitle;

  /// No description provided for @discardBody.
  ///
  /// In en, this message translates to:
  /// **'What you entered will be lost.'**
  String get discardBody;

  /// No description provided for @discard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discard;

  /// No description provided for @keepEditing.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get keepEditing;

  /// No description provided for @exitTitle.
  ///
  /// In en, this message translates to:
  /// **'Exit Khop?'**
  String get exitTitle;

  /// No description provided for @exit.
  ///
  /// In en, this message translates to:
  /// **'Exit'**
  String get exit;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @phoneVerifiedAs.
  ///
  /// In en, this message translates to:
  /// **'{phone} is verified'**
  String phoneVerifiedAs(String phone);

  /// No description provided for @registerParentTitle.
  ///
  /// In en, this message translates to:
  /// **'Register as a parent'**
  String get registerParentTitle;

  /// No description provided for @regStepPhone.
  ///
  /// In en, this message translates to:
  /// **'Your mobile number'**
  String get regStepPhone;

  /// No description provided for @regStepPhoneDesc.
  ///
  /// In en, this message translates to:
  /// **'We send a code to check that this number is yours. You will log in with this number and a password.'**
  String get regStepPhoneDesc;

  /// No description provided for @regStepDetails.
  ///
  /// In en, this message translates to:
  /// **'About you'**
  String get regStepDetails;

  /// No description provided for @relationshipToChild.
  ///
  /// In en, this message translates to:
  /// **'Relationship to the child'**
  String get relationshipToChild;

  /// No description provided for @relationOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get relationOther;

  /// No description provided for @regStepHealthPost.
  ///
  /// In en, this message translates to:
  /// **'Choose your health post'**
  String get regStepHealthPost;

  /// No description provided for @regStepHealthPostDesc.
  ///
  /// In en, this message translates to:
  /// **'Where your child gets vaccines. Only approved health posts are listed. You can skip this and choose later.'**
  String get regStepHealthPostDesc;

  /// No description provided for @regStepChild.
  ///
  /// In en, this message translates to:
  /// **'Add your child'**
  String get regStepChild;

  /// No description provided for @regStepAnotherChild.
  ///
  /// In en, this message translates to:
  /// **'Add another child'**
  String get regStepAnotherChild;

  /// No description provided for @regStepPastDoses.
  ///
  /// In en, this message translates to:
  /// **'Vaccines {name} already had'**
  String regStepPastDoses(String name);

  /// No description provided for @regStepPastDosesDesc.
  ///
  /// In en, this message translates to:
  /// **'Tick the vaccines on the paper card. They show as marked by you (light green) until the health post verifies them.'**
  String get regStepPastDosesDesc;

  /// No description provided for @regStepSummary.
  ///
  /// In en, this message translates to:
  /// **'Check and finish'**
  String get regStepSummary;

  /// No description provided for @regStepSummaryDesc.
  ///
  /// In en, this message translates to:
  /// **'Your account is created when you tap Create account.'**
  String get regStepSummaryDesc;

  /// No description provided for @matchesWillLink.
  ///
  /// In en, this message translates to:
  /// **'A health post already registered {count} child with your number. They will be linked automatically, so add only other children.'**
  String matchesWillLink(String count);

  /// No description provided for @skipNoOtherChild.
  ///
  /// In en, this message translates to:
  /// **'No other child, continue'**
  String get skipNoOtherChild;

  /// No description provided for @foundAtHealthPost.
  ///
  /// In en, this message translates to:
  /// **'Registered by {post} · will be linked'**
  String foundAtHealthPost(String post);

  /// No description provided for @dosesMarkedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} marked as given'**
  String dosesMarkedCount(String count);

  /// No description provided for @addAnotherChild.
  ///
  /// In en, this message translates to:
  /// **'Add another child'**
  String get addAnotherChild;

  /// No description provided for @createAccount.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get createAccount;

  /// No description provided for @addOneChild.
  ///
  /// In en, this message translates to:
  /// **'Add at least one child to continue.'**
  String get addOneChild;

  /// No description provided for @welcomeToKhop.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Khop!'**
  String get welcomeToKhop;

  /// No description provided for @welcomeLinked.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Khop! {count} child registered by your health post is now linked.'**
  String welcomeLinked(String count);

  /// No description provided for @you.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get you;

  /// No description provided for @dobBsAdHint.
  ///
  /// In en, this message translates to:
  /// **'Switch between BS and AD in the date picker. Future dates are not allowed.'**
  String get dobBsAdHint;

  /// No description provided for @noPastDoses.
  ///
  /// In en, this message translates to:
  /// **'No vaccines due yet'**
  String get noPastDoses;

  /// No description provided for @noPastDosesDesc.
  ///
  /// In en, this message translates to:
  /// **'Nothing to tick for this age. Continue.'**
  String get noPastDosesDesc;

  /// No description provided for @selectAllForAge.
  ///
  /// In en, this message translates to:
  /// **'Select all for this age'**
  String get selectAllForAge;

  /// No description provided for @clearAll.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clearAll;

  /// No description provided for @searchHealthPostsHint.
  ///
  /// In en, this message translates to:
  /// **'Name, municipality or address'**
  String get searchHealthPostsHint;

  /// No description provided for @allDistricts.
  ///
  /// In en, this message translates to:
  /// **'All districts'**
  String get allDistricts;

  /// No description provided for @noHealthPostsFound.
  ///
  /// In en, this message translates to:
  /// **'No health post found'**
  String get noHealthPostsFound;

  /// No description provided for @noHealthPostsFoundDesc.
  ///
  /// In en, this message translates to:
  /// **'Try another district or search word, or skip and choose later.'**
  String get noHealthPostsFoundDesc;

  /// No description provided for @childAdded.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s vaccine card is ready'**
  String childAdded(String name);

  /// No description provided for @editChild.
  ///
  /// In en, this message translates to:
  /// **'Edit details'**
  String get editChild;

  /// No description provided for @childUpdated.
  ///
  /// In en, this message translates to:
  /// **'Details saved'**
  String get childUpdated;

  /// No description provided for @dobChangeNote.
  ///
  /// In en, this message translates to:
  /// **'A new date of birth moves the due dates of vaccines that are not given yet.'**
  String get dobChangeNote;

  /// No description provided for @markPastDoses.
  ///
  /// In en, this message translates to:
  /// **'Mark vaccines already given'**
  String get markPastDoses;

  /// No description provided for @openSchedule.
  ///
  /// In en, this message translates to:
  /// **'Open schedule'**
  String get openSchedule;

  /// No description provided for @regStepPhoneInCharge.
  ///
  /// In en, this message translates to:
  /// **'In-charge\'s mobile number'**
  String get regStepPhoneInCharge;

  /// No description provided for @regStepPhoneInChargeDesc.
  ///
  /// In en, this message translates to:
  /// **'This number logs in to the health post account and gets the approval SMS.'**
  String get regStepPhoneInChargeDesc;

  /// No description provided for @regStepHpDetails.
  ///
  /// In en, this message translates to:
  /// **'Health post details'**
  String get regStepHpDetails;

  /// No description provided for @regStepInCharge.
  ///
  /// In en, this message translates to:
  /// **'In-charge and password'**
  String get regStepInCharge;

  /// No description provided for @regStepInChargeDesc.
  ///
  /// In en, this message translates to:
  /// **'You will manage this health post and add its workers once the Khop admin approves it.'**
  String get regStepInChargeDesc;

  /// No description provided for @hpType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get hpType;

  /// No description provided for @typeHealthPost.
  ///
  /// In en, this message translates to:
  /// **'Health post'**
  String get typeHealthPost;

  /// No description provided for @typePhc.
  ///
  /// In en, this message translates to:
  /// **'Primary health care centre'**
  String get typePhc;

  /// No description provided for @typeHospital.
  ///
  /// In en, this message translates to:
  /// **'Hospital'**
  String get typeHospital;

  /// No description provided for @typeUrbanClinic.
  ///
  /// In en, this message translates to:
  /// **'Urban health clinic'**
  String get typeUrbanClinic;

  /// No description provided for @province.
  ///
  /// In en, this message translates to:
  /// **'Province'**
  String get province;

  /// No description provided for @address.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get address;

  /// No description provided for @addressHint.
  ///
  /// In en, this message translates to:
  /// **'Street or landmark'**
  String get addressHint;

  /// No description provided for @wardInvalid.
  ///
  /// In en, this message translates to:
  /// **'Ward 1 to 40'**
  String get wardInvalid;

  /// No description provided for @hpPhoneInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a landline (01-4XXXXXX) or mobile number'**
  String get hpPhoneInvalid;

  /// No description provided for @hpDetailsNote.
  ///
  /// In en, this message translates to:
  /// **'The Khop admin checks these details before the health post goes live.'**
  String get hpDetailsNote;

  /// No description provided for @applicationStatus.
  ///
  /// In en, this message translates to:
  /// **'Registration status'**
  String get applicationStatus;

  /// No description provided for @checkStatus.
  ///
  /// In en, this message translates to:
  /// **'Check status'**
  String get checkStatus;

  /// No description provided for @statusUnchanged.
  ///
  /// In en, this message translates to:
  /// **'No change yet. We will send an SMS when the admin decides.'**
  String get statusUnchanged;

  /// No description provided for @hpApprovedWelcome.
  ///
  /// In en, this message translates to:
  /// **'Your health post is approved. Welcome!'**
  String get hpApprovedWelcome;

  /// No description provided for @rejectedIntro.
  ///
  /// In en, this message translates to:
  /// **'The Khop admin could not approve the registration. Read the reason, correct the details and send it again.'**
  String get rejectedIntro;

  /// No description provided for @rejectionReason.
  ///
  /// In en, this message translates to:
  /// **'Reason: {reason}'**
  String rejectionReason(String reason);

  /// No description provided for @editAndResubmit.
  ///
  /// In en, this message translates to:
  /// **'Edit and send again'**
  String get editAndResubmit;

  /// No description provided for @suspendedTitle.
  ///
  /// In en, this message translates to:
  /// **'Health post suspended'**
  String get suspendedTitle;

  /// No description provided for @suspendedIntro.
  ///
  /// In en, this message translates to:
  /// **'The Khop admin has suspended this health post. Staff cannot use Khop until it is reinstated.'**
  String get suspendedIntro;

  /// No description provided for @deactivatedTitle.
  ///
  /// In en, this message translates to:
  /// **'Account deactivated'**
  String get deactivatedTitle;

  /// No description provided for @deactivatedIntro.
  ///
  /// In en, this message translates to:
  /// **'Your in-charge has deactivated your account at this health post.'**
  String get deactivatedIntro;

  /// No description provided for @pullToRefresh.
  ///
  /// In en, this message translates to:
  /// **'Pull down to refresh'**
  String get pullToRefresh;

  /// No description provided for @resubmitSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Correct the details and send them to the Khop admin again'**
  String get resubmitSubtitle;

  /// No description provided for @sendAgain.
  ///
  /// In en, this message translates to:
  /// **'Send for review again'**
  String get sendAgain;

  /// No description provided for @resubmitted.
  ///
  /// In en, this message translates to:
  /// **'Sent for review again'**
  String get resubmitted;

  /// No description provided for @statusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get statusPending;

  /// No description provided for @statusApproved.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get statusApproved;

  /// No description provided for @statusRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get statusRejected;

  /// No description provided for @statusSuspended.
  ///
  /// In en, this message translates to:
  /// **'Suspended'**
  String get statusSuspended;

  /// No description provided for @statusActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get statusActive;

  /// No description provided for @statusDisabled.
  ///
  /// In en, this message translates to:
  /// **'Deactivated'**
  String get statusDisabled;

  /// No description provided for @staff.
  ///
  /// In en, this message translates to:
  /// **'Staff'**
  String get staff;

  /// No description provided for @staffSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Workers at your health post'**
  String get staffSubtitle;

  /// No description provided for @staffCardDesc.
  ///
  /// In en, this message translates to:
  /// **'Add workers, deactivate or reset passwords'**
  String get staffCardDesc;

  /// No description provided for @addWorker.
  ///
  /// In en, this message translates to:
  /// **'Add worker'**
  String get addWorker;

  /// No description provided for @addWorkerIntro.
  ///
  /// In en, this message translates to:
  /// **'Create an account for a health worker or FCHV. Khop makes a temporary password; they choose their own at first login.'**
  String get addWorkerIntro;

  /// No description provided for @fullName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get fullName;

  /// No description provided for @roleTitle.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get roleTitle;

  /// No description provided for @sendPasswordBySms.
  ///
  /// In en, this message translates to:
  /// **'Send the temporary password by SMS'**
  String get sendPasswordBySms;

  /// No description provided for @sendPasswordBySmsDesc.
  ///
  /// In en, this message translates to:
  /// **'Sent from Khop to the worker\'s phone'**
  String get sendPasswordBySmsDesc;

  /// No description provided for @createAccountForWorker.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get createAccountForWorker;

  /// No description provided for @workerAdded.
  ///
  /// In en, this message translates to:
  /// **'{name} added'**
  String workerAdded(String name);

  /// No description provided for @tempPasswordIntro.
  ///
  /// In en, this message translates to:
  /// **'Give this temporary password to the worker. They must set a new one when they first log in.'**
  String get tempPasswordIntro;

  /// No description provided for @tempPasswordSent.
  ///
  /// In en, this message translates to:
  /// **'Also sent by SMS.'**
  String get tempPasswordSent;

  /// No description provided for @tempPasswordSms.
  ///
  /// In en, this message translates to:
  /// **'Khop: log in on Health post login with phone {phone} and temporary password {password}. You will set your own password.'**
  String tempPasswordSms(String phone, String password);

  /// No description provided for @tempPasswordPending.
  ///
  /// In en, this message translates to:
  /// **'Temporary password'**
  String get tempPasswordPending;

  /// No description provided for @newTempPassword.
  ///
  /// In en, this message translates to:
  /// **'New temporary password'**
  String get newTempPassword;

  /// No description provided for @noWorkersYet.
  ///
  /// In en, this message translates to:
  /// **'No workers yet'**
  String get noWorkersYet;

  /// No description provided for @noWorkersYetDesc.
  ///
  /// In en, this message translates to:
  /// **'Add your health workers and FCHVs so they can use Khop.'**
  String get noWorkersYetDesc;

  /// No description provided for @workerActions.
  ///
  /// In en, this message translates to:
  /// **'Worker actions'**
  String get workerActions;

  /// No description provided for @deactivate.
  ///
  /// In en, this message translates to:
  /// **'Deactivate'**
  String get deactivate;

  /// No description provided for @reactivate.
  ///
  /// In en, this message translates to:
  /// **'Reactivate'**
  String get reactivate;

  /// No description provided for @resetPassword.
  ///
  /// In en, this message translates to:
  /// **'Reset password'**
  String get resetPassword;

  /// No description provided for @deactivateQ.
  ///
  /// In en, this message translates to:
  /// **'Deactivate {name}?'**
  String deactivateQ(String name);

  /// No description provided for @deactivateBody.
  ///
  /// In en, this message translates to:
  /// **'They are logged out on every phone and cannot log in until you reactivate them.'**
  String get deactivateBody;

  /// No description provided for @reactivateQ.
  ///
  /// In en, this message translates to:
  /// **'Reactivate {name}?'**
  String reactivateQ(String name);

  /// No description provided for @resetPasswordQ.
  ///
  /// In en, this message translates to:
  /// **'Reset {name}\'s password?'**
  String resetPasswordQ(String name);

  /// No description provided for @resetPasswordBody.
  ///
  /// In en, this message translates to:
  /// **'Khop makes a new temporary password. The old one stops working and they must set a new one at next login.'**
  String get resetPasswordBody;

  /// No description provided for @workerDeactivated.
  ///
  /// In en, this message translates to:
  /// **'Worker deactivated'**
  String get workerDeactivated;

  /// No description provided for @workerReactivated.
  ///
  /// In en, this message translates to:
  /// **'Worker reactivated'**
  String get workerReactivated;

  /// No description provided for @adminHome.
  ///
  /// In en, this message translates to:
  /// **'Health posts'**
  String get adminHome;

  /// No description provided for @noPostsInTab.
  ///
  /// In en, this message translates to:
  /// **'No {tab} health posts'**
  String noPostsInTab(String tab);

  /// No description provided for @approveQ.
  ///
  /// In en, this message translates to:
  /// **'Approve {name}?'**
  String approveQ(String name);

  /// No description provided for @approveBody.
  ///
  /// In en, this message translates to:
  /// **'The in-charge can use the health post dashboard right away and gets a push notification and an SMS.'**
  String get approveBody;

  /// No description provided for @reinstate.
  ///
  /// In en, this message translates to:
  /// **'Reinstate'**
  String get reinstate;

  /// No description provided for @reinstateQ.
  ///
  /// In en, this message translates to:
  /// **'Reinstate {name}?'**
  String reinstateQ(String name);

  /// No description provided for @rejectQ.
  ///
  /// In en, this message translates to:
  /// **'Reject {name}?'**
  String rejectQ(String name);

  /// No description provided for @reject.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get reject;

  /// No description provided for @suspend.
  ///
  /// In en, this message translates to:
  /// **'Suspend'**
  String get suspend;

  /// No description provided for @suspendQ.
  ///
  /// In en, this message translates to:
  /// **'Suspend {name}?'**
  String suspendQ(String name);

  /// No description provided for @suspendBody.
  ///
  /// In en, this message translates to:
  /// **'All staff of this health post are logged out and cannot log in until you reinstate it.'**
  String get suspendBody;

  /// No description provided for @postApproved.
  ///
  /// In en, this message translates to:
  /// **'Health post approved'**
  String get postApproved;

  /// No description provided for @postRejected.
  ///
  /// In en, this message translates to:
  /// **'Health post rejected'**
  String get postRejected;

  /// No description provided for @postSuspended.
  ///
  /// In en, this message translates to:
  /// **'Health post suspended'**
  String get postSuspended;

  /// No description provided for @reason.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get reason;

  /// No description provided for @reasonHint.
  ///
  /// In en, this message translates to:
  /// **'The in-charge sees this reason'**
  String get reasonHint;

  /// No description provided for @reasonRequired.
  ///
  /// In en, this message translates to:
  /// **'Give a reason for the in-charge'**
  String get reasonRequired;

  /// No description provided for @registrationDetails.
  ///
  /// In en, this message translates to:
  /// **'Registration details'**
  String get registrationDetails;

  /// No description provided for @submittedOn.
  ///
  /// In en, this message translates to:
  /// **'Submitted'**
  String get submittedOn;

  /// No description provided for @approvedByAdmin.
  ///
  /// In en, this message translates to:
  /// **'Approved by {name}'**
  String approvedByAdmin(String name);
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
      <String>['en', 'ne'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ne':
      return AppLocalizationsNe();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
