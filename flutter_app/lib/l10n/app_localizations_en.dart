// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Wedding Halls';

  @override
  String get language => 'Language';

  @override
  String get arabic => 'العربية';

  @override
  String get english => 'English';

  @override
  String get signIn => 'Sign in';

  @override
  String get signOut => 'Sign out';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get name => 'Name';

  @override
  String get phone => 'Phone';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get retry => 'Retry';

  @override
  String get close => 'Close';

  @override
  String get search => 'Search';

  @override
  String get filters => 'Filters';

  @override
  String get clear => 'Clear';

  @override
  String get all => 'All';

  @override
  String get back => 'Back';

  @override
  String get optional => 'optional';

  @override
  String get loading => 'Loading…';

  @override
  String get authSubtitle => 'One account for every hall you book or manage.';

  @override
  String get authDemoHint => 'Demo: owner@nilegrand.test / Password123!';

  @override
  String get authSignInFailed => 'That email and password do not match.';

  @override
  String get cityCairo => 'Cairo';

  @override
  String get cityGiza => 'Giza';

  @override
  String get cityAlexandria => 'Alexandria';

  @override
  String get cityMansurah => 'El Mansurah';

  @override
  String get authServerUnreachable =>
      'Cannot reach the server. Check your connection and try again.';

  @override
  String get navCatalogue => 'Catalogue';

  @override
  String get navMyBookings => 'My bookings';

  @override
  String get navDashboard => 'Dashboard';

  @override
  String get navAdmin => 'Platform admin';

  @override
  String get navOverview => 'Overview';

  @override
  String get navHalls => 'Halls';

  @override
  String get navBookings => 'Bookings';

  @override
  String get navCustomers => 'Customers';

  @override
  String get navTeam => 'Team';

  @override
  String get catalogueTitle => 'Find a hall';

  @override
  String get catalogueSubtitle =>
      'Approved halls from every business on the platform.';

  @override
  String get filterCity => 'City';

  @override
  String get filterCapacity => 'Minimum capacity';

  @override
  String get filterDate => 'Free on';

  @override
  String get filterSearch => 'Name, city or amenity';

  @override
  String get filterCityHint => 'Cairo, Alexandria…';

  @override
  String get filterCapacityHint => '200';

  @override
  String get filterApply => 'Search halls';

  @override
  String get filterReset => 'Reset';

  @override
  String resultsCount(int count) {
    return '$count halls available';
  }

  @override
  String get catalogueEmpty => 'No halls match these filters';

  @override
  String get catalogueEmptyHint =>
      'Try a wider capacity, another city, or clear the filters.';

  @override
  String capacityGuests(int count) {
    return 'up to $count guests';
  }

  @override
  String get priceFrom => 'from';

  @override
  String get viewHall => 'View hall';

  @override
  String get hallAbout => 'About this hall';

  @override
  String get hallAmenities => 'Amenities';

  @override
  String get hallPackages => 'Packages';

  @override
  String get hallServices => 'Services';

  @override
  String get hallOffers => 'Offers';

  @override
  String get hallBusiness => 'Offered by';

  @override
  String get hallNoPackages => 'No packages listed for this hall.';

  @override
  String get hallBookNow => 'Book this hall';

  @override
  String hallDiscount(int percent) {
    return '$percent% off';
  }

  @override
  String get hallOfferUntil => 'until';

  @override
  String get bookingTitle => 'Book this hall';

  @override
  String get bookingDate => 'Event date';

  @override
  String get bookingGuests => 'Guests';

  @override
  String get bookingNotes => 'Notes for the business';

  @override
  String get bookingNotesHint => 'Anything they should know about your event';

  @override
  String get bookingSummary => 'Summary';

  @override
  String get bookingSubmit => 'Send booking request';

  @override
  String get bookingSent =>
      'Your request was sent. The business will confirm it.';

  @override
  String get bookingFailed => 'Could not send the request.';

  @override
  String get bookingPickDate => 'Pick a date';

  @override
  String get bookingGuestsInvalid =>
      'Guests must be between 1 and the hall capacity.';

  @override
  String get bookingTotal => 'Estimated total';

  @override
  String get bookingPackage => 'Package';

  @override
  String get bookingNoPackage => 'Base hall price';

  @override
  String get myBookingsTitle => 'My bookings';

  @override
  String get myBookingsEmpty => 'No bookings yet';

  @override
  String get myBookingsEmptyHint =>
      'Browse the catalogue and book your first hall.';

  @override
  String get myBookingsBusiness => 'Business';

  @override
  String get dashTitle => 'Dashboard';

  @override
  String get dashOverview => 'Overview';

  @override
  String get dashRevenue => 'Confirmed revenue';

  @override
  String get dashCommission => 'Platform commission';

  @override
  String get dashPlan => 'Plan';

  @override
  String dashHallsUsed(int used, int max) {
    return '$used of $max halls';
  }

  @override
  String dashTeamUsed(int used, int max) {
    return '$used of $max team members';
  }

  @override
  String get dashPublish => 'Publish';

  @override
  String get dashUnpublish => 'Unpublish';

  @override
  String get dashPublished => 'Published';

  @override
  String get dashDraft => 'Draft';

  @override
  String get dashNoHalls => 'No halls yet';

  @override
  String get dashNoHallsHint => 'Add a hall to start taking bookings.';

  @override
  String get dashNoBookings => 'No bookings yet';

  @override
  String get dashNoBookingsHint => 'Bookings from customers will appear here.';

  @override
  String get dashNoCustomers => 'No customers yet';

  @override
  String get dashNoCustomersHint =>
      'Customers are added when they book or when you add them.';

  @override
  String get dashNoTeam => 'No team members yet';

  @override
  String get dashNoTeamHint =>
      'Invite a manager or staff member from the web dashboard.';

  @override
  String get dashReadOnly =>
      'You have staff access: you can see everything here and move bookings along, but not change halls or the business.';

  @override
  String get dashPlanLimitTitle => 'Your plan does not include this';

  @override
  String get dashPlanLimitBody =>
      'Upgrade the plan in the web dashboard to unlock it.';

  @override
  String get dashPermissionDenied => 'Your role does not allow this action.';

  @override
  String get dashPendingBusiness => 'This business is waiting for approval';

  @override
  String get dashPendingBusinessBody =>
      'Its halls are hidden and cannot take bookings until the platform admin approves it.';

  @override
  String get dashSelectBusiness => 'Choose a business';

  @override
  String get dashChangeBusiness => 'Switch business';

  @override
  String get dashStatusChanged => 'Booking updated.';

  @override
  String get dashMarkConfirmed => 'Confirm';

  @override
  String get dashMarkCancelled => 'Cancel booking';

  @override
  String get dashMarkCompleted => 'Complete';

  @override
  String get adminTitle => 'Platform';

  @override
  String get adminOverview => 'Platform overview';

  @override
  String get adminTenants => 'Businesses';

  @override
  String get adminApprove => 'Approve';

  @override
  String get adminReject => 'Reject';

  @override
  String get adminSuspend => 'Suspend';

  @override
  String get adminReactivate => 'Reactivate';

  @override
  String get adminNoTenants => 'No businesses yet';

  @override
  String get adminActionDone => 'Done.';

  @override
  String get adminSubscribers => 'Subscribers';

  @override
  String get adminMonthlyRevenue => 'Monthly revenue';

  @override
  String get adminPlatformCommission => 'Platform commission';

  @override
  String get adminConfirmedRevenue => 'Confirmed revenue';

  @override
  String get adminTenantCounts => 'Halls / bookings';

  @override
  String get statusPending => 'Pending';

  @override
  String get statusConfirmed => 'Confirmed';

  @override
  String get statusCancelled => 'Cancelled';

  @override
  String get statusCompleted => 'Completed';

  @override
  String get statusApproved => 'Approved';

  @override
  String get statusSuspended => 'Suspended';

  @override
  String get statusRejected => 'Rejected';

  @override
  String get statusDraft => 'Draft';

  @override
  String get statusPublished => 'Published';

  @override
  String get statusActive => 'Active';

  @override
  String get statusExpired => 'Expired';

  @override
  String get statusTrial => 'Trial';

  @override
  String get roleOwner => 'Owner';

  @override
  String get roleManager => 'Manager';

  @override
  String get roleStaff => 'Staff';

  @override
  String get unitPerEvent => 'per event';

  @override
  String get unitPerHour => 'per hour';

  @override
  String get unitPerPerson => 'per person';

  @override
  String get unitPerDay => 'per day';

  @override
  String get errorNetwork => 'Could not reach the server.';

  @override
  String get errorUnauthorized => 'Please sign in again.';

  @override
  String get errorForbidden => 'You do not have access to that.';

  @override
  String get errorNotFound => 'That item no longer exists.';

  @override
  String get errorPlanLimit => 'Your plan does not include that.';

  @override
  String get errorGeneric => 'Something went wrong.';

  @override
  String get errorRetry => 'Try again';

  @override
  String get currencyLabel => 'EGP';

  @override
  String get navBrowse => 'Browse halls';

  @override
  String get dashUnpublished => 'Not published';

  @override
  String get planStarter => 'Starter';

  @override
  String get planProfessional => 'Professional';

  @override
  String get planEnterprise => 'Enterprise';
}
