// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'منصة قاعات الأفراح';

  @override
  String get language => 'اللغة';

  @override
  String get arabic => 'العربية';

  @override
  String get english => 'English';

  @override
  String get signIn => 'دخول';

  @override
  String get signOut => 'تسجيل الخروج';

  @override
  String get email => 'البريد الإلكتروني';

  @override
  String get password => 'كلمة المرور';

  @override
  String get name => 'الاسم';

  @override
  String get phone => 'الهاتف';

  @override
  String get cancel => 'إلغاء';

  @override
  String get save => 'حفظ';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get close => 'إغلاق';

  @override
  String get search => 'بحث';

  @override
  String get filters => 'عوامل التصفية';

  @override
  String get clear => 'مسح';

  @override
  String get all => 'الكل';

  @override
  String get back => 'رجوع';

  @override
  String get optional => 'اختياري';

  @override
  String get loading => 'جارٍ التحميل…';

  @override
  String get authSubtitle => 'حساب واحد لكل قاعة تحجزها أو تديرها.';

  @override
  String get authDemoHint => 'تجريبي: owner@nilegrand.test / Password123!';

  @override
  String get authSignInFailed => 'البريد الإلكتروني أو كلمة المرور غير صحيحة.';

  @override
  String get cityCairo => 'القاهرة';

  @override
  String get cityGiza => 'الجيزة';

  @override
  String get cityAlexandria => 'الإسكندرية';

  @override
  String get cityMansurah => 'المنصورة';

  @override
  String get authServerUnreachable =>
      'تعذر الوصول إلى الخادم. تحقق من اتصالك وحاول مرة أخرى.';

  @override
  String get navCatalogue => 'القاعات';

  @override
  String get navMyBookings => 'حجوزاتي';

  @override
  String get navDashboard => 'لوحة التحكم';

  @override
  String get navAdmin => 'إدارة المنصة';

  @override
  String get navOverview => 'نظرة عامة';

  @override
  String get navHalls => 'القاعات';

  @override
  String get navBookings => 'الحجوزات';

  @override
  String get navCustomers => 'العملاء';

  @override
  String get navTeam => 'الفريق';

  @override
  String get catalogueTitle => 'ابحث عن قاعة';

  @override
  String get catalogueSubtitle => 'قاعات معتمدة من كل الأنشطة على المنصة.';

  @override
  String get filterCity => 'المدينة';

  @override
  String get filterCapacity => 'أقل سعة';

  @override
  String get filterDate => 'متاحة في تاريخ';

  @override
  String get filterSearch => 'الاسم أو المدينة أو الميزة';

  @override
  String get filterCityHint => 'القاهرة، الإسكندرية…';

  @override
  String get filterCapacityHint => '٢٠٠';

  @override
  String get filterApply => 'ابحث عن القاعات';

  @override
  String get filterReset => 'إعادة تعيين';

  @override
  String resultsCount(int count) {
    return '$count قاعة متاحة';
  }

  @override
  String get catalogueEmpty => 'لا توجد قاعات مطابقة';

  @override
  String get catalogueEmptyHint =>
      'جرّب سعة أقل، أو مدينة أخرى، أو امسح عوامل التصفية.';

  @override
  String capacityGuests(int count) {
    return 'حتى $count ضيف';
  }

  @override
  String get priceFrom => 'تبدأ من';

  @override
  String get viewHall => 'عرض القاعة';

  @override
  String get hallAbout => 'عن القاعة';

  @override
  String get hallAmenities => 'المزايا';

  @override
  String get hallPackages => 'الباقات';

  @override
  String get hallServices => 'الخدمات';

  @override
  String get hallOffers => 'العروض';

  @override
  String get hallBusiness => 'مقدَّمة من';

  @override
  String get hallNoPackages => 'لا توجد باقات لهذه القاعة.';

  @override
  String get hallBookNow => 'احجز هذه القاعة';

  @override
  String hallDiscount(int percent) {
    return 'خصم $percent٪';
  }

  @override
  String get hallOfferUntil => 'حتى';

  @override
  String get bookingTitle => 'حجز القاعة';

  @override
  String get bookingDate => 'تاريخ المناسبة';

  @override
  String get bookingGuests => 'عدد الضيوف';

  @override
  String get bookingNotes => 'ملاحظات للنشاط';

  @override
  String get bookingNotesHint => 'أي تفاصيل تهمهم عن مناسبتك';

  @override
  String get bookingSummary => 'الملخص';

  @override
  String get bookingSubmit => 'إرسال طلب الحجز';

  @override
  String get bookingSent => 'تم إرسال طلبك، وسيؤكده النشاط.';

  @override
  String get bookingFailed => 'تعذّر إرسال الطلب.';

  @override
  String get bookingPickDate => 'اختر تاريخاً';

  @override
  String get bookingGuestsInvalid =>
      'عدد الضيوف يجب أن يكون بين ١ وسعة القاعة.';

  @override
  String get bookingTotal => 'الإجمالي التقديري';

  @override
  String get bookingPackage => 'الباقة';

  @override
  String get bookingNoPackage => 'سعر القاعة الأساسي';

  @override
  String get myBookingsTitle => 'حجوزاتي';

  @override
  String get myBookingsEmpty => 'لا توجد حجوزات بعد';

  @override
  String get myBookingsEmptyHint => 'تصفّح القاعات واحجز أول قاعة لك.';

  @override
  String get myBookingsBusiness => 'النشاط';

  @override
  String get dashTitle => 'لوحة التحكم';

  @override
  String get dashOverview => 'نظرة عامة';

  @override
  String get dashRevenue => 'الإيرادات المؤكدة';

  @override
  String get dashCommission => 'عمولة المنصة';

  @override
  String get dashPlan => 'الباقة';

  @override
  String dashHallsUsed(int used, int max) {
    return '$used من $max قاعات';
  }

  @override
  String dashTeamUsed(int used, int max) {
    return '$used من $max أعضاء';
  }

  @override
  String get dashPublish => 'نشر';

  @override
  String get dashUnpublish => 'إلغاء النشر';

  @override
  String get dashPublished => 'منشورة';

  @override
  String get dashDraft => 'مسودة';

  @override
  String get dashNoHalls => 'لا توجد قاعات بعد';

  @override
  String get dashNoHallsHint => 'أضف قاعة لتبدأ استقبال الحجوزات.';

  @override
  String get dashNoBookings => 'لا توجد حجوزات بعد';

  @override
  String get dashNoBookingsHint => 'ستظهر هنا حجوزات العملاء.';

  @override
  String get dashNoCustomers => 'لا يوجد عملاء بعد';

  @override
  String get dashNoCustomersHint =>
      'يُضاف العملاء عند الحجز أو عند إضافتهم يدوياً.';

  @override
  String get dashNoTeam => 'لا يوجد أعضاء بعد';

  @override
  String get dashNoTeamHint => 'ادعُ مديراً أو موظفاً من لوحة الويب.';

  @override
  String get dashReadOnly =>
      'لديك صلاحية موظف: ترى كل شيء هنا وتحرّك الحجوزات، لكن لا يمكنك تغيير القاعات أو بيانات النشاط.';

  @override
  String get dashPlanLimitTitle => 'غير متاح في باقتك';

  @override
  String get dashPlanLimitBody => 'ارفع الباقة من لوحة الويب لفتح هذه الميزة.';

  @override
  String get dashPermissionDenied => 'صلاحيتك لا تسمح بهذا الإجراء.';

  @override
  String get dashPendingBusiness => 'هذا النشاط في انتظار الاعتماد';

  @override
  String get dashPendingBusinessBody =>
      'قاعاته مخفية ولا تستقبل حجوزات حتى يعتمده مدير المنصة.';

  @override
  String get dashSelectBusiness => 'اختر نشاطاً';

  @override
  String get dashChangeBusiness => 'تبديل النشاط';

  @override
  String get dashStatusChanged => 'تم تحديث الحجز.';

  @override
  String get dashMarkConfirmed => 'تأكيد';

  @override
  String get dashMarkCancelled => 'إلغاء الحجز';

  @override
  String get dashMarkCompleted => 'إنهاء';

  @override
  String get adminTitle => 'المنصة';

  @override
  String get adminOverview => 'نظرة عامة على المنصة';

  @override
  String get adminTenants => 'الأنشطة';

  @override
  String get adminApprove => 'اعتماد';

  @override
  String get adminReject => 'رفض';

  @override
  String get adminSuspend => 'إيقاف';

  @override
  String get adminReactivate => 'إعادة تفعيل';

  @override
  String get adminNoTenants => 'لا توجد أنشطة بعد';

  @override
  String get adminActionDone => 'تم.';

  @override
  String get adminSubscribers => 'المشتركون';

  @override
  String get adminMonthlyRevenue => 'الإيراد الشهري';

  @override
  String get adminPlatformCommission => 'عمولة المنصة';

  @override
  String get adminConfirmedRevenue => 'الإيرادات المؤكدة';

  @override
  String get adminTenantCounts => 'القاعات / الحجوزات';

  @override
  String get statusPending => 'معلق';

  @override
  String get statusConfirmed => 'مؤكد';

  @override
  String get statusCancelled => 'ملغي';

  @override
  String get statusCompleted => 'منتهي';

  @override
  String get statusApproved => 'معتمد';

  @override
  String get statusSuspended => 'موقوف';

  @override
  String get statusRejected => 'مرفوض';

  @override
  String get statusDraft => 'مسودة';

  @override
  String get statusPublished => 'منشور';

  @override
  String get statusActive => 'نشط';

  @override
  String get statusExpired => 'منتهي الصلاحية';

  @override
  String get statusTrial => 'تجريبي';

  @override
  String get roleOwner => 'مالك';

  @override
  String get roleManager => 'مدير';

  @override
  String get roleStaff => 'موظف';

  @override
  String get unitPerEvent => 'للمناسبة';

  @override
  String get unitPerHour => 'للساعة';

  @override
  String get unitPerPerson => 'للفرد';

  @override
  String get unitPerDay => 'لليوم';

  @override
  String get errorNetwork => 'تعذّر الوصول إلى الخادم.';

  @override
  String get errorUnauthorized => 'سجّل الدخول مرة أخرى.';

  @override
  String get errorForbidden => 'لا تملك صلاحية لهذا.';

  @override
  String get errorNotFound => 'لم يعد هذا العنصر موجوداً.';

  @override
  String get errorPlanLimit => 'هذه الميزة غير متاحة في باقتك.';

  @override
  String get errorGeneric => 'حدث خطأ ما.';

  @override
  String get errorRetry => 'حاول مرة أخرى';

  @override
  String get currencyLabel => 'ج.م';

  @override
  String get navBrowse => 'تصفح القاعات';

  @override
  String get dashUnpublished => 'غير منشورة';

  @override
  String get planStarter => 'أساسي';

  @override
  String get planProfessional => 'احترافي';

  @override
  String get planEnterprise => 'متقدم';
}
