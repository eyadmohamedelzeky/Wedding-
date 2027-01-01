import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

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
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    ...GlobalMaterialLocalizations.delegates,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en')
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Wedding Halls'**
  String get appTitle;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @arabic.
  ///
  /// In en, this message translates to:
  /// **'العربية'**
  String get arabic;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get name;

  /// No description provided for @phone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get phone;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @filters.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get filters;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @optional.
  ///
  /// In en, this message translates to:
  /// **'optional'**
  String get optional;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get loading;

  /// No description provided for @authSubtitle.
  ///
  /// In en, this message translates to:
  /// **'One account for every hall you book or manage.'**
  String get authSubtitle;

  /// No description provided for @authDemoHint.
  ///
  /// In en, this message translates to:
  /// **'Demo: owner@nilegrand.test / Password123!'**
  String get authDemoHint;

  /// No description provided for @authSignInFailed.
  ///
  /// In en, this message translates to:
  /// **'That email and password do not match.'**
  String get authSignInFailed;

  /// No description provided for @cityCairo.
  ///
  /// In en, this message translates to:
  /// **'Cairo'**
  String get cityCairo;

  /// No description provided for @cityGiza.
  ///
  /// In en, this message translates to:
  /// **'Giza'**
  String get cityGiza;

  /// No description provided for @cityAlexandria.
  ///
  /// In en, this message translates to:
  /// **'Alexandria'**
  String get cityAlexandria;

  /// No description provided for @cityMansurah.
  ///
  /// In en, this message translates to:
  /// **'El Mansurah'**
  String get cityMansurah;

  /// No description provided for @authServerUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Cannot reach the server. Check your connection and try again.'**
  String get authServerUnreachable;

  /// No description provided for @navCatalogue.
  ///
  /// In en, this message translates to:
  /// **'Catalogue'**
  String get navCatalogue;

  /// No description provided for @navMyBookings.
  ///
  /// In en, this message translates to:
  /// **'My bookings'**
  String get navMyBookings;

  /// No description provided for @navDashboard.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get navDashboard;

  /// No description provided for @navAdmin.
  ///
  /// In en, this message translates to:
  /// **'Platform admin'**
  String get navAdmin;

  /// No description provided for @navOverview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get navOverview;

  /// No description provided for @navHalls.
  ///
  /// In en, this message translates to:
  /// **'Halls'**
  String get navHalls;

  /// No description provided for @navBookings.
  ///
  /// In en, this message translates to:
  /// **'Bookings'**
  String get navBookings;

  /// No description provided for @navCustomers.
  ///
  /// In en, this message translates to:
  /// **'Customers'**
  String get navCustomers;

  /// No description provided for @navTeam.
  ///
  /// In en, this message translates to:
  /// **'Team'**
  String get navTeam;

  /// No description provided for @catalogueTitle.
  ///
  /// In en, this message translates to:
  /// **'Find a hall'**
  String get catalogueTitle;

  /// No description provided for @catalogueSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Approved halls from every business on the platform.'**
  String get catalogueSubtitle;

  /// No description provided for @filterCity.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get filterCity;

  /// No description provided for @filterCapacity.
  ///
  /// In en, this message translates to:
  /// **'Minimum capacity'**
  String get filterCapacity;

  /// No description provided for @filterDate.
  ///
  /// In en, this message translates to:
  /// **'Free on'**
  String get filterDate;

  /// No description provided for @filterSearch.
  ///
  /// In en, this message translates to:
  /// **'Name, city or amenity'**
  String get filterSearch;

  /// No description provided for @filterCityHint.
  ///
  /// In en, this message translates to:
  /// **'Cairo, Alexandria…'**
  String get filterCityHint;

  /// No description provided for @filterCapacityHint.
  ///
  /// In en, this message translates to:
  /// **'200'**
  String get filterCapacityHint;

  /// No description provided for @filterApply.
  ///
  /// In en, this message translates to:
  /// **'Search halls'**
  String get filterApply;

  /// No description provided for @filterReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get filterReset;

  /// resultsCount
  ///
  /// In en, this message translates to:
  /// **'{count} halls available'**
  String resultsCount(int count);

  /// No description provided for @catalogueEmpty.
  ///
  /// In en, this message translates to:
  /// **'No halls match these filters'**
  String get catalogueEmpty;

  /// No description provided for @catalogueEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Try a wider capacity, another city, or clear the filters.'**
  String get catalogueEmptyHint;

  /// capacityGuests
  ///
  /// In en, this message translates to:
  /// **'up to {count} guests'**
  String capacityGuests(int count);

  /// No description provided for @priceFrom.
  ///
  /// In en, this message translates to:
  /// **'from'**
  String get priceFrom;

  /// No description provided for @viewHall.
  ///
  /// In en, this message translates to:
  /// **'View hall'**
  String get viewHall;

  /// No description provided for @hallAbout.
  ///
  /// In en, this message translates to:
  /// **'About this hall'**
  String get hallAbout;

  /// No description provided for @hallAmenities.
  ///
  /// In en, this message translates to:
  /// **'Amenities'**
  String get hallAmenities;

  /// No description provided for @hallPackages.
  ///
  /// In en, this message translates to:
  /// **'Packages'**
  String get hallPackages;

  /// No description provided for @hallServices.
  ///
  /// In en, this message translates to:
  /// **'Services'**
  String get hallServices;

  /// No description provided for @hallOffers.
  ///
  /// In en, this message translates to:
  /// **'Offers'**
  String get hallOffers;

  /// No description provided for @hallBusiness.
  ///
  /// In en, this message translates to:
  /// **'Offered by'**
  String get hallBusiness;

  /// No description provided for @hallNoPackages.
  ///
  /// In en, this message translates to:
  /// **'No packages listed for this hall.'**
  String get hallNoPackages;

  /// No description provided for @hallBookNow.
  ///
  /// In en, this message translates to:
  /// **'Book this hall'**
  String get hallBookNow;

  /// hallDiscount
  ///
  /// In en, this message translates to:
  /// **'{percent}% off'**
  String hallDiscount(int percent);

  /// No description provided for @hallOfferUntil.
  ///
  /// In en, this message translates to:
  /// **'until'**
  String get hallOfferUntil;

  /// No description provided for @bookingTitle.
  ///
  /// In en, this message translates to:
  /// **'Book this hall'**
  String get bookingTitle;

  /// No description provided for @bookingDate.
  ///
  /// In en, this message translates to:
  /// **'Event date'**
  String get bookingDate;

  /// No description provided for @bookingGuests.
  ///
  /// In en, this message translates to:
  /// **'Guests'**
  String get bookingGuests;

  /// No description provided for @bookingNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes for the business'**
  String get bookingNotes;

  /// No description provided for @bookingNotesHint.
  ///
  /// In en, this message translates to:
  /// **'Anything they should know about your event'**
  String get bookingNotesHint;

  /// No description provided for @bookingSummary.
  ///
  /// In en, this message translates to:
  /// **'Summary'**
  String get bookingSummary;

  /// No description provided for @bookingSubmit.
  ///
  /// In en, this message translates to:
  /// **'Send booking request'**
  String get bookingSubmit;

  /// No description provided for @bookingSent.
  ///
  /// In en, this message translates to:
  /// **'Your request was sent. The business will confirm it.'**
  String get bookingSent;

  /// No description provided for @bookingFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not send the request.'**
  String get bookingFailed;

  /// No description provided for @bookingPickDate.
  ///
  /// In en, this message translates to:
  /// **'Pick a date'**
  String get bookingPickDate;

  /// No description provided for @bookingGuestsInvalid.
  ///
  /// In en, this message translates to:
  /// **'Guests must be between 1 and the hall capacity.'**
  String get bookingGuestsInvalid;

  /// No description provided for @bookingTotal.
  ///
  /// In en, this message translates to:
  /// **'Estimated total'**
  String get bookingTotal;

  /// No description provided for @bookingPackage.
  ///
  /// In en, this message translates to:
  /// **'Package'**
  String get bookingPackage;

  /// No description provided for @bookingNoPackage.
  ///
  /// In en, this message translates to:
  /// **'Base hall price'**
  String get bookingNoPackage;

  /// No description provided for @myBookingsTitle.
  ///
  /// In en, this message translates to:
  /// **'My bookings'**
  String get myBookingsTitle;

  /// No description provided for @myBookingsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No bookings yet'**
  String get myBookingsEmpty;

  /// No description provided for @myBookingsEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Browse the catalogue and book your first hall.'**
  String get myBookingsEmptyHint;

  /// No description provided for @myBookingsBusiness.
  ///
  /// In en, this message translates to:
  /// **'Business'**
  String get myBookingsBusiness;

  /// No description provided for @dashTitle.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get dashTitle;

  /// No description provided for @dashOverview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get dashOverview;

  /// No description provided for @dashRevenue.
  ///
  /// In en, this message translates to:
  /// **'Confirmed revenue'**
  String get dashRevenue;

  /// No description provided for @dashCommission.
  ///
  /// In en, this message translates to:
  /// **'Platform commission'**
  String get dashCommission;

  /// No description provided for @dashPlan.
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get dashPlan;

  /// dashHallsUsed
  ///
  /// In en, this message translates to:
  /// **'{used} of {max} halls'**
  String dashHallsUsed(int used, int max);

  /// dashTeamUsed
  ///
  /// In en, this message translates to:
  /// **'{used} of {max} team members'**
  String dashTeamUsed(int used, int max);

  /// No description provided for @dashPublish.
  ///
  /// In en, this message translates to:
  /// **'Publish'**
  String get dashPublish;

  /// No description provided for @dashUnpublish.
  ///
  /// In en, this message translates to:
  /// **'Unpublish'**
  String get dashUnpublish;

  /// No description provided for @dashPublished.
  ///
  /// In en, this message translates to:
  /// **'Published'**
  String get dashPublished;

  /// No description provided for @dashDraft.
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get dashDraft;

  /// No description provided for @dashNoHalls.
  ///
  /// In en, this message translates to:
  /// **'No halls yet'**
  String get dashNoHalls;

  /// No description provided for @dashNoHallsHint.
  ///
  /// In en, this message translates to:
  /// **'Add a hall to start taking bookings.'**
  String get dashNoHallsHint;

  /// No description provided for @dashNoBookings.
  ///
  /// In en, this message translates to:
  /// **'No bookings yet'**
  String get dashNoBookings;

  /// No description provided for @dashNoBookingsHint.
  ///
  /// In en, this message translates to:
  /// **'Bookings from customers will appear here.'**
  String get dashNoBookingsHint;

  /// No description provided for @dashNoCustomers.
  ///
  /// In en, this message translates to:
  /// **'No customers yet'**
  String get dashNoCustomers;

  /// No description provided for @dashNoCustomersHint.
  ///
  /// In en, this message translates to:
  /// **'Customers are added when they book or when you add them.'**
  String get dashNoCustomersHint;

  /// No description provided for @dashNoTeam.
  ///
  /// In en, this message translates to:
  /// **'No team members yet'**
  String get dashNoTeam;

  /// No description provided for @dashNoTeamHint.
  ///
  /// In en, this message translates to:
  /// **'Invite a manager or staff member from the web dashboard.'**
  String get dashNoTeamHint;

  /// No description provided for @dashReadOnly.
  ///
  /// In en, this message translates to:
  /// **'You have staff access: you can see everything here and move bookings along, but not change halls or the business.'**
  String get dashReadOnly;

  /// No description provided for @dashPlanLimitTitle.
  ///
  /// In en, this message translates to:
  /// **'Your plan does not include this'**
  String get dashPlanLimitTitle;

  /// No description provided for @dashPlanLimitBody.
  ///
  /// In en, this message translates to:
  /// **'Upgrade the plan in the web dashboard to unlock it.'**
  String get dashPlanLimitBody;

  /// No description provided for @dashPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Your role does not allow this action.'**
  String get dashPermissionDenied;

  /// No description provided for @dashPendingBusiness.
  ///
  /// In en, this message translates to:
  /// **'This business is waiting for approval'**
  String get dashPendingBusiness;

  /// No description provided for @dashPendingBusinessBody.
  ///
  /// In en, this message translates to:
  /// **'Its halls are hidden and cannot take bookings until the platform admin approves it.'**
  String get dashPendingBusinessBody;

  /// No description provided for @dashSelectBusiness.
  ///
  /// In en, this message translates to:
  /// **'Choose a business'**
  String get dashSelectBusiness;

  /// No description provided for @dashChangeBusiness.
  ///
  /// In en, this message translates to:
  /// **'Switch business'**
  String get dashChangeBusiness;

  /// No description provided for @dashStatusChanged.
  ///
  /// In en, this message translates to:
  /// **'Booking updated.'**
  String get dashStatusChanged;

  /// No description provided for @dashMarkConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get dashMarkConfirmed;

  /// No description provided for @dashMarkCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancel booking'**
  String get dashMarkCancelled;

  /// No description provided for @dashMarkCompleted.
  ///
  /// In en, this message translates to:
  /// **'Complete'**
  String get dashMarkCompleted;

  /// No description provided for @adminTitle.
  ///
  /// In en, this message translates to:
  /// **'Platform'**
  String get adminTitle;

  /// No description provided for @adminOverview.
  ///
  /// In en, this message translates to:
  /// **'Platform overview'**
  String get adminOverview;

  /// No description provided for @adminTenants.
  ///
  /// In en, this message translates to:
  /// **'Businesses'**
  String get adminTenants;

  /// No description provided for @adminApprove.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get adminApprove;

  /// No description provided for @adminReject.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get adminReject;

  /// No description provided for @adminSuspend.
  ///
  /// In en, this message translates to:
  /// **'Suspend'**
  String get adminSuspend;

  /// No description provided for @adminReactivate.
  ///
  /// In en, this message translates to:
  /// **'Reactivate'**
  String get adminReactivate;

  /// No description provided for @adminNoTenants.
  ///
  /// In en, this message translates to:
  /// **'No businesses yet'**
  String get adminNoTenants;

  /// No description provided for @adminActionDone.
  ///
  /// In en, this message translates to:
  /// **'Done.'**
  String get adminActionDone;

  /// No description provided for @adminSubscribers.
  ///
  /// In en, this message translates to:
  /// **'Subscribers'**
  String get adminSubscribers;

  /// No description provided for @adminMonthlyRevenue.
  ///
  /// In en, this message translates to:
  /// **'Monthly revenue'**
  String get adminMonthlyRevenue;

  /// No description provided for @adminPlatformCommission.
  ///
  /// In en, this message translates to:
  /// **'Platform commission'**
  String get adminPlatformCommission;

  /// No description provided for @adminConfirmedRevenue.
  ///
  /// In en, this message translates to:
  /// **'Confirmed revenue'**
  String get adminConfirmedRevenue;

  /// No description provided for @adminTenantCounts.
  ///
  /// In en, this message translates to:
  /// **'Halls / bookings'**
  String get adminTenantCounts;

  /// No description provided for @statusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get statusPending;

  /// No description provided for @statusConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Confirmed'**
  String get statusConfirmed;

  /// No description provided for @statusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get statusCancelled;

  /// No description provided for @statusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get statusCompleted;

  /// No description provided for @statusApproved.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get statusApproved;

  /// No description provided for @statusSuspended.
  ///
  /// In en, this message translates to:
  /// **'Suspended'**
  String get statusSuspended;

  /// No description provided for @statusRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get statusRejected;

  /// No description provided for @statusDraft.
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get statusDraft;

  /// No description provided for @statusPublished.
  ///
  /// In en, this message translates to:
  /// **'Published'**
  String get statusPublished;

  /// No description provided for @statusActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get statusActive;

  /// No description provided for @statusExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get statusExpired;

  /// No description provided for @statusTrial.
  ///
  /// In en, this message translates to:
  /// **'Trial'**
  String get statusTrial;

  /// No description provided for @roleOwner.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get roleOwner;

  /// No description provided for @roleManager.
  ///
  /// In en, this message translates to:
  /// **'Manager'**
  String get roleManager;

  /// No description provided for @roleStaff.
  ///
  /// In en, this message translates to:
  /// **'Staff'**
  String get roleStaff;

  /// No description provided for @unitPerEvent.
  ///
  /// In en, this message translates to:
  /// **'per event'**
  String get unitPerEvent;

  /// No description provided for @unitPerHour.
  ///
  /// In en, this message translates to:
  /// **'per hour'**
  String get unitPerHour;

  /// No description provided for @unitPerPerson.
  ///
  /// In en, this message translates to:
  /// **'per person'**
  String get unitPerPerson;

  /// No description provided for @unitPerDay.
  ///
  /// In en, this message translates to:
  /// **'per day'**
  String get unitPerDay;

  /// No description provided for @errorNetwork.
  ///
  /// In en, this message translates to:
  /// **'Could not reach the server.'**
  String get errorNetwork;

  /// No description provided for @errorUnauthorized.
  ///
  /// In en, this message translates to:
  /// **'Please sign in again.'**
  String get errorUnauthorized;

  /// No description provided for @errorForbidden.
  ///
  /// In en, this message translates to:
  /// **'You do not have access to that.'**
  String get errorForbidden;

  /// No description provided for @errorNotFound.
  ///
  /// In en, this message translates to:
  /// **'That item no longer exists.'**
  String get errorNotFound;

  /// No description provided for @errorPlanLimit.
  ///
  /// In en, this message translates to:
  /// **'Your plan does not include that.'**
  String get errorPlanLimit;

  /// No description provided for @errorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong.'**
  String get errorGeneric;

  /// No description provided for @errorRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get errorRetry;

  /// No description provided for @currencyLabel.
  ///
  /// In en, this message translates to:
  /// **'EGP'**
  String get currencyLabel;

  /// No description provided for @navBrowse.
  ///
  /// In en, this message translates to:
  /// **'Browse halls'**
  String get navBrowse;

  /// Hall status: not published
  ///
  /// In en, this message translates to:
  /// **'Not published'**
  String get dashUnpublished;

  /// Subscription plan name
  ///
  /// In en, this message translates to:
  /// **'Starter'**
  String get planStarter;

  /// Subscription plan name
  ///
  /// In en, this message translates to:
  /// **'Professional'**
  String get planProfessional;

  /// Subscription plan name
  ///
  /// In en, this message translates to:
  /// **'Enterprise'**
  String get planEnterprise;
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
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
