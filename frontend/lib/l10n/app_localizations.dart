import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_bn.dart';
import 'app_localizations_en.dart';
import 'app_localizations_gu.dart';
import 'app_localizations_hi.dart';
import 'app_localizations_mr.dart';
import 'app_localizations_ta.dart';
import 'app_localizations_te.dart';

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

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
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
    Locale('bn'),
    Locale('en'),
    Locale('gu'),
    Locale('hi'),
    Locale('mr'),
    Locale('ta'),
    Locale('te'),
  ];

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'SKIP'**
  String get skip;

  /// No description provided for @onboardingTitle1.
  ///
  /// In en, this message translates to:
  /// **'AI Powered Poultry Farming\n'**
  String get onboardingTitle1;

  /// No description provided for @onboardingTitle2.
  ///
  /// In en, this message translates to:
  /// **'At Your Fingertips'**
  String get onboardingTitle2;

  /// No description provided for @onboardingDesc.
  ///
  /// In en, this message translates to:
  /// **'Track flock health, get AI insights, manage expenses and grow your farm profitably.'**
  String get onboardingDesc;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'NEXT'**
  String get next;

  /// No description provided for @welcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Welcome Back'**
  String get welcomeBack;

  /// No description provided for @loginSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Login to manage your flock'**
  String get loginSubtitle;

  /// No description provided for @mobileNumber.
  ///
  /// In en, this message translates to:
  /// **'Mobile Number'**
  String get mobileNumber;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot Password?'**
  String get forgotPassword;

  /// No description provided for @loginButton.
  ///
  /// In en, this message translates to:
  /// **'LOGIN'**
  String get loginButton;

  /// No description provided for @or.
  ///
  /// In en, this message translates to:
  /// **'OR'**
  String get or;

  /// No description provided for @continueWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get continueWithGoogle;

  /// No description provided for @newToPoultryAI.
  ///
  /// In en, this message translates to:
  /// **'New to Poultry AI? '**
  String get newToPoultryAI;

  /// No description provided for @signUp.
  ///
  /// In en, this message translates to:
  /// **'Sign Up'**
  String get signUp;

  /// No description provided for @otpVerification.
  ///
  /// In en, this message translates to:
  /// **'OTP Verification'**
  String get otpVerification;

  /// No description provided for @enterCodeSent.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code sent to\n'**
  String get enterCodeSent;

  /// No description provided for @verifyOTP.
  ///
  /// In en, this message translates to:
  /// **'VERIFY OTP'**
  String get verifyOTP;

  /// No description provided for @didNotReceiveCode.
  ///
  /// In en, this message translates to:
  /// **'Didn\'t receive code? '**
  String get didNotReceiveCode;

  /// No description provided for @resend.
  ///
  /// In en, this message translates to:
  /// **'Resend'**
  String get resend;

  /// No description provided for @changeEmailAddress.
  ///
  /// In en, this message translates to:
  /// **'Change Email Address'**
  String get changeEmailAddress;

  /// No description provided for @otpVerified.
  ///
  /// In en, this message translates to:
  /// **'OTP Successfully Verified!'**
  String get otpVerified;

  /// No description provided for @selectLanguage.
  ///
  /// In en, this message translates to:
  /// **'Select Language'**
  String get selectLanguage;

  /// No description provided for @createAccount.
  ///
  /// In en, this message translates to:
  /// **'Create Account'**
  String get createAccount;

  /// No description provided for @signupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Start managing your poultry farm today'**
  String get signupSubtitle;

  /// No description provided for @fullName.
  ///
  /// In en, this message translates to:
  /// **'Full Name'**
  String get fullName;

  /// No description provided for @farmName.
  ///
  /// In en, this message translates to:
  /// **'Farm Name'**
  String get farmName;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @alreadyHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account? '**
  String get alreadyHaveAccount;

  /// No description provided for @login.
  ///
  /// In en, this message translates to:
  /// **'Login'**
  String get login;

  /// No description provided for @flockTvTab.
  ///
  /// In en, this message translates to:
  /// **'Flock TV'**
  String get flockTvTab;

  /// No description provided for @businessAiTab.
  ///
  /// In en, this message translates to:
  /// **'Business AI'**
  String get businessAiTab;

  /// No description provided for @medicineAiTab.
  ///
  /// In en, this message translates to:
  /// **'Medicine AI'**
  String get medicineAiTab;

  /// No description provided for @alertsTab.
  ///
  /// In en, this message translates to:
  /// **'Alerts'**
  String get alertsTab;

  /// No description provided for @profileTab.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileTab;

  /// No description provided for @goodMorning.
  ///
  /// In en, this message translates to:
  /// **'Good Morning'**
  String get goodMorning;

  /// No description provided for @dashboardTab.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get dashboardTab;

  /// No description provided for @flockHealthTab.
  ///
  /// In en, this message translates to:
  /// **'Flock Health'**
  String get flockHealthTab;

  /// No description provided for @productionTab.
  ///
  /// In en, this message translates to:
  /// **'Production'**
  String get productionTab;

  /// No description provided for @expensesTab.
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get expensesTab;

  /// No description provided for @marketTab.
  ///
  /// In en, this message translates to:
  /// **'Market'**
  String get marketTab;

  /// No description provided for @accountSettings.
  ///
  /// In en, this message translates to:
  /// **'Account Settings'**
  String get accountSettings;

  /// No description provided for @farmDetails.
  ///
  /// In en, this message translates to:
  /// **'Farm Details'**
  String get farmDetails;

  /// No description provided for @farmDetailsDesc.
  ///
  /// In en, this message translates to:
  /// **'Manage farm locations & sizes'**
  String get farmDetailsDesc;

  /// No description provided for @subscriptionBilling.
  ///
  /// In en, this message translates to:
  /// **'Subscription & Billing'**
  String get subscriptionBilling;

  /// No description provided for @subscriptionBillingDesc.
  ///
  /// In en, this message translates to:
  /// **'Manage your Poultry Management AI Pro plan'**
  String get subscriptionBillingDesc;

  /// No description provided for @dataExport.
  ///
  /// In en, this message translates to:
  /// **'Data Export'**
  String get dataExport;

  /// No description provided for @dataExportDesc.
  ///
  /// In en, this message translates to:
  /// **'Download reports as PDF/Excel'**
  String get dataExportDesc;

  /// No description provided for @languageLabel.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageLabel;

  /// No description provided for @languageDesc.
  ///
  /// In en, this message translates to:
  /// **'7 Languages Available'**
  String get languageDesc;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Logout'**
  String get logout;

  /// No description provided for @logoutDesc.
  ///
  /// In en, this message translates to:
  /// **'Sign out of your account'**
  String get logoutDesc;

  /// No description provided for @liveMarketRatesTitle.
  ///
  /// In en, this message translates to:
  /// **'Live Market Rates'**
  String get liveMarketRatesTitle;

  /// No description provided for @inventoryManagementTitle.
  ///
  /// In en, this message translates to:
  /// **'Inventory Management'**
  String get inventoryManagementTitle;

  /// No description provided for @quickActions.
  ///
  /// In en, this message translates to:
  /// **'Quick Actions'**
  String get quickActions;

  /// No description provided for @addLogs.
  ///
  /// In en, this message translates to:
  /// **'Add Logs'**
  String get addLogs;

  /// No description provided for @viewReports.
  ///
  /// In en, this message translates to:
  /// **'View Reports'**
  String get viewReports;

  /// No description provided for @askAiVet.
  ///
  /// In en, this message translates to:
  /// **'Ask AI Vet'**
  String get askAiVet;

  /// No description provided for @activeBirds.
  ///
  /// In en, this message translates to:
  /// **'Active Birds'**
  String get activeBirds;

  /// No description provided for @mortality.
  ///
  /// In en, this message translates to:
  /// **'Mortality'**
  String get mortality;

  /// No description provided for @avgBodyWeight.
  ///
  /// In en, this message translates to:
  /// **'Avg Body Weight'**
  String get avgBodyWeight;

  /// No description provided for @feedConsumption.
  ///
  /// In en, this message translates to:
  /// **'Feed Consumption'**
  String get feedConsumption;

  /// No description provided for @waterIntake.
  ///
  /// In en, this message translates to:
  /// **'Water Intake'**
  String get waterIntake;

  /// No description provided for @fcrLabel.
  ///
  /// In en, this message translates to:
  /// **'FCR'**
  String get fcrLabel;

  /// No description provided for @eggsCollected.
  ///
  /// In en, this message translates to:
  /// **'Eggs Collected'**
  String get eggsCollected;

  /// No description provided for @eggProductionRate.
  ///
  /// In en, this message translates to:
  /// **'Egg Production Rate'**
  String get eggProductionRate;

  /// No description provided for @expectedCollection.
  ///
  /// In en, this message translates to:
  /// **'Expected Collection'**
  String get expectedCollection;

  /// No description provided for @feedStock.
  ///
  /// In en, this message translates to:
  /// **'Feed Stock'**
  String get feedStock;

  /// No description provided for @medicineStock.
  ///
  /// In en, this message translates to:
  /// **'Medicine Stock'**
  String get medicineStock;

  /// No description provided for @vaccinationDue.
  ///
  /// In en, this message translates to:
  /// **'Vaccination Due'**
  String get vaccinationDue;

  /// No description provided for @aiInsights.
  ///
  /// In en, this message translates to:
  /// **'AI Insights'**
  String get aiInsights;

  /// No description provided for @recentActivities.
  ///
  /// In en, this message translates to:
  /// **'Recent Activities'**
  String get recentActivities;

  /// No description provided for @viewAll.
  ///
  /// In en, this message translates to:
  /// **'View All'**
  String get viewAll;

  /// No description provided for @todayLabel.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get todayLabel;

  /// No description provided for @poultryManagementAi.
  ///
  /// In en, this message translates to:
  /// **'POULTRY MANAGEMENT AI'**
  String get poultryManagementAi;

  /// No description provided for @liveBatchAnalytics.
  ///
  /// In en, this message translates to:
  /// **'LIVE BATCH ANALYTICS'**
  String get liveBatchAnalytics;

  /// No description provided for @dayLabel.
  ///
  /// In en, this message translates to:
  /// **'DAY'**
  String get dayLabel;

  /// No description provided for @activeBatch.
  ///
  /// In en, this message translates to:
  /// **'ACTIVE BATCH: '**
  String get activeBatch;

  /// No description provided for @batchArrival.
  ///
  /// In en, this message translates to:
  /// **'BATCH ARRIVAL'**
  String get batchArrival;

  /// No description provided for @notSet.
  ///
  /// In en, this message translates to:
  /// **'Not Set'**
  String get notSet;

  /// No description provided for @startingBirds.
  ///
  /// In en, this message translates to:
  /// **'STARTING BIRDS'**
  String get startingBirds;

  /// No description provided for @purchasedFrom.
  ///
  /// In en, this message translates to:
  /// **'PURCHASED FROM'**
  String get purchasedFrom;

  /// No description provided for @currentBirds.
  ///
  /// In en, this message translates to:
  /// **'CURRENT BIRDS'**
  String get currentBirds;

  /// No description provided for @birdsLabel.
  ///
  /// In en, this message translates to:
  /// **'BIRDS'**
  String get birdsLabel;

  /// No description provided for @logTodaysData.
  ///
  /// In en, this message translates to:
  /// **'LOG TODAY\'S DATA'**
  String get logTodaysData;

  /// No description provided for @description.
  ///
  /// In en, this message translates to:
  /// **'DESCRIPTION'**
  String get description;

  /// No description provided for @qty.
  ///
  /// In en, this message translates to:
  /// **'QTY'**
  String get qty;

  /// No description provided for @rate.
  ///
  /// In en, this message translates to:
  /// **'RATE'**
  String get rate;

  /// No description provided for @total.
  ///
  /// In en, this message translates to:
  /// **'TOTAL'**
  String get total;

  /// No description provided for @issuedToFarmer.
  ///
  /// In en, this message translates to:
  /// **'ISSUED TO FARMER:'**
  String get issuedToFarmer;

  /// No description provided for @purchasedFromColon.
  ///
  /// In en, this message translates to:
  /// **'PURCHASED FROM:'**
  String get purchasedFromColon;

  /// No description provided for @bagSize.
  ///
  /// In en, this message translates to:
  /// **'Bag Size:'**
  String get bagSize;

  /// No description provided for @emailAddressHint.
  ///
  /// In en, this message translates to:
  /// **'Email Address'**
  String get emailAddressHint;

  /// No description provided for @validEmailError.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid email address'**
  String get validEmailError;

  /// No description provided for @errorSendingOtp.
  ///
  /// In en, this message translates to:
  /// **'Error sending OTP:'**
  String get errorSendingOtp;

  /// No description provided for @sendingOtpBtn.
  ///
  /// In en, this message translates to:
  /// **'SENDING...'**
  String get sendingOtpBtn;

  /// No description provided for @getOtpBtn.
  ///
  /// In en, this message translates to:
  /// **'GET OTP'**
  String get getOtpBtn;

  /// No description provided for @mobileNumberHint.
  ///
  /// In en, this message translates to:
  /// **'Mobile Number'**
  String get mobileNumberHint;

  /// No description provided for @validMobileError.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid 10-digit mobile number'**
  String get validMobileError;

  /// No description provided for @fillAllFieldsError.
  ///
  /// In en, this message translates to:
  /// **'Please fill all fields'**
  String get fillAllFieldsError;

  /// No description provided for @accountCreatedMsg.
  ///
  /// In en, this message translates to:
  /// **'Account Created Successfully!'**
  String get accountCreatedMsg;

  /// No description provided for @otpResentMsg.
  ///
  /// In en, this message translates to:
  /// **'OTP resent successfully!'**
  String get otpResentMsg;

  /// No description provided for @failedResendOtp.
  ///
  /// In en, this message translates to:
  /// **'Failed to resend OTP:'**
  String get failedResendOtp;

  /// No description provided for @verificationFailed.
  ///
  /// In en, this message translates to:
  /// **'Verification Failed:'**
  String get verificationFailed;

  /// No description provided for @fullNameHint.
  ///
  /// In en, this message translates to:
  /// **'Full Name'**
  String get fullNameHint;

  /// No description provided for @farmNameHint.
  ///
  /// In en, this message translates to:
  /// **'Farm Name'**
  String get farmNameHint;

  /// No description provided for @createAccountBtn.
  ///
  /// In en, this message translates to:
  /// **'CREATE ACCOUNT'**
  String get createAccountBtn;

  /// No description provided for @creatingAccountBtn.
  ///
  /// In en, this message translates to:
  /// **'CREATING...'**
  String get creatingAccountBtn;

  /// No description provided for @verifyOtpBtn.
  ///
  /// In en, this message translates to:
  /// **'VERIFY OTP'**
  String get verifyOtpBtn;

  /// No description provided for @verifyingBtn.
  ///
  /// In en, this message translates to:
  /// **'VERIFYING...'**
  String get verifyingBtn;

  /// No description provided for @resendOtpBtn.
  ///
  /// In en, this message translates to:
  /// **'RESEND OTP'**
  String get resendOtpBtn;

  /// No description provided for @didntReceiveOtp.
  ///
  /// In en, this message translates to:
  /// **'Didn\'t receive OTP?'**
  String get didntReceiveOtp;

  /// No description provided for @enterOtpSent.
  ///
  /// In en, this message translates to:
  /// **'Enter the OTP sent to your email'**
  String get enterOtpSent;

  /// No description provided for @enterOtpTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter OTP'**
  String get enterOtpTitle;

  /// No description provided for @enterStartingBirds.
  ///
  /// In en, this message translates to:
  /// **'Enter Starting Birds'**
  String get enterStartingBirds;

  /// No description provided for @enterBirdsCount.
  ///
  /// In en, this message translates to:
  /// **'Enter your birds count'**
  String get enterBirdsCount;

  /// No description provided for @cancelBtn.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancelBtn;

  /// No description provided for @saveBtn.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get saveBtn;

  /// No description provided for @editFarmBatchTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Farm & Batch'**
  String get editFarmBatchTitle;

  /// No description provided for @editSupplierDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Supplier Details'**
  String get editSupplierDetailsTitle;

  /// No description provided for @validPhoneError.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid 10-digit phone number'**
  String get validPhoneError;

  /// No description provided for @addSupplierPhoneFirst.
  ///
  /// In en, this message translates to:
  /// **'Please add a supplier phone number first'**
  String get addSupplierPhoneFirst;

  /// No description provided for @startNewBatchTitle.
  ///
  /// In en, this message translates to:
  /// **'Start New Batch'**
  String get startNewBatchTitle;

  /// No description provided for @egAlpha02.
  ///
  /// In en, this message translates to:
  /// **'e.g., ALPHA-02'**
  String get egAlpha02;

  /// No description provided for @enter10DigitNum.
  ///
  /// In en, this message translates to:
  /// **'Enter 10-digit number'**
  String get enter10DigitNum;

  /// No description provided for @arrivalDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Arrival Date:'**
  String get arrivalDateLabel;

  /// No description provided for @arrivalTimeLabel.
  ///
  /// In en, this message translates to:
  /// **'Arrival Time:'**
  String get arrivalTimeLabel;

  /// No description provided for @farmBatchNameEmpty.
  ///
  /// In en, this message translates to:
  /// **'Farm Name and Batch Name cannot be empty'**
  String get farmBatchNameEmpty;

  /// No description provided for @startBtn.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get startBtn;

  /// No description provided for @newBatchStarted.
  ///
  /// In en, this message translates to:
  /// **'New batch started successfully!'**
  String get newBatchStarted;

  /// No description provided for @errorStartingBatch.
  ///
  /// In en, this message translates to:
  /// **'Error starting batch:'**
  String get errorStartingBatch;

  /// No description provided for @eg2.
  ///
  /// In en, this message translates to:
  /// **'e.g., 2'**
  String get eg2;

  /// No description provided for @eg45_5.
  ///
  /// In en, this message translates to:
  /// **'e.g., 45.5'**
  String get eg45_5;

  /// No description provided for @eg120.
  ///
  /// In en, this message translates to:
  /// **'e.g., 120.0'**
  String get eg120;

  /// No description provided for @eg450.
  ///
  /// In en, this message translates to:
  /// **'e.g., 450.0'**
  String get eg450;

  /// No description provided for @closeBtn.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get closeBtn;

  /// No description provided for @newFeedArrivalTitle.
  ///
  /// In en, this message translates to:
  /// **'New Feed Arrival'**
  String get newFeedArrivalTitle;

  /// No description provided for @egGodrej.
  ///
  /// In en, this message translates to:
  /// **'e.g., Godrej, Suguna'**
  String get egGodrej;

  /// No description provided for @kgLabel.
  ///
  /// In en, this message translates to:
  /// **'Kg'**
  String get kgLabel;

  /// No description provided for @giveFeedToFarmerTitle.
  ///
  /// In en, this message translates to:
  /// **'Give Feed to Farmer'**
  String get giveFeedToFarmerTitle;

  /// No description provided for @enterFarmerName.
  ///
  /// In en, this message translates to:
  /// **'Enter farmer name'**
  String get enterFarmerName;

  /// No description provided for @farmDetailsSaved.
  ///
  /// In en, this message translates to:
  /// **'Farm Details saved successfully!'**
  String get farmDetailsSaved;

  /// No description provided for @subscriptionTitle.
  ///
  /// In en, this message translates to:
  /// **'Subscription'**
  String get subscriptionTitle;

  /// No description provided for @premiumFeaturesActive.
  ///
  /// In en, this message translates to:
  /// **'Premium Features Active:'**
  String get premiumFeaturesActive;

  /// No description provided for @billingHistory.
  ///
  /// In en, this message translates to:
  /// **'Billing History:'**
  String get billingHistory;

  /// No description provided for @managePlanBtn.
  ///
  /// In en, this message translates to:
  /// **'Manage Plan'**
  String get managePlanBtn;

  /// No description provided for @redirectingSubscription.
  ///
  /// In en, this message translates to:
  /// **'Redirecting to subscription manager...'**
  String get redirectingSubscription;

  /// No description provided for @flockAiPremium.
  ///
  /// In en, this message translates to:
  /// **'FLOCK AI PREMIUM'**
  String get flockAiPremium;

  /// No description provided for @proPlanActive.
  ///
  /// In en, this message translates to:
  /// **'PRO PLAN - ACTIVE'**
  String get proPlanActive;

  /// No description provided for @unlimitedVet.
  ///
  /// In en, this message translates to:
  /// **'Unlimited Veterinary Consultations'**
  String get unlimitedVet;

  /// No description provided for @liveBroilerRates.
  ///
  /// In en, this message translates to:
  /// **'Live Regional Broiler/Egg Rates'**
  String get liveBroilerRates;

  /// No description provided for @exportLogsPdf.
  ///
  /// In en, this message translates to:
  /// **'Export batch logs directly as PDF'**
  String get exportLogsPdf;

  /// No description provided for @renewalDate.
  ///
  /// In en, this message translates to:
  /// **'Renewal Date:'**
  String get renewalDate;

  /// No description provided for @paidStatus.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get paidStatus;

  /// No description provided for @notificationsDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notificationsDialogTitle;

  /// No description provided for @mortalityWarningAlerts.
  ///
  /// In en, this message translates to:
  /// **'Mortality Warning Alerts'**
  String get mortalityWarningAlerts;

  /// No description provided for @mortalityWarningDesc.
  ///
  /// In en, this message translates to:
  /// **'Get alert on high mortality rate'**
  String get mortalityWarningDesc;

  /// No description provided for @feedStockReminders.
  ///
  /// In en, this message translates to:
  /// **'Feed Stock Reminders'**
  String get feedStockReminders;

  /// No description provided for @feedStockDesc.
  ///
  /// In en, this message translates to:
  /// **'Remind when feed is below 15 bags'**
  String get feedStockDesc;

  /// No description provided for @vaccineReminders.
  ///
  /// In en, this message translates to:
  /// **'Vaccine Reminders'**
  String get vaccineReminders;

  /// No description provided for @vaccineDesc.
  ///
  /// In en, this message translates to:
  /// **'Notify when vaccination is due'**
  String get vaccineDesc;

  /// No description provided for @dailyPdfReportEmail.
  ///
  /// In en, this message translates to:
  /// **'Daily PDF Report Email'**
  String get dailyPdfReportEmail;

  /// No description provided for @dailyPdfDesc.
  ///
  /// In en, this message translates to:
  /// **'Send daily logs summary automatically'**
  String get dailyPdfDesc;

  /// No description provided for @notificationSettingsSaved.
  ///
  /// In en, this message translates to:
  /// **'Notification settings saved!'**
  String get notificationSettingsSaved;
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
    'bn',
    'en',
    'gu',
    'hi',
    'mr',
    'ta',
    'te',
  ].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'bn':
      return AppLocalizationsBn();
    case 'en':
      return AppLocalizationsEn();
    case 'gu':
      return AppLocalizationsGu();
    case 'hi':
      return AppLocalizationsHi();
    case 'mr':
      return AppLocalizationsMr();
    case 'ta':
      return AppLocalizationsTa();
    case 'te':
      return AppLocalizationsTe();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
