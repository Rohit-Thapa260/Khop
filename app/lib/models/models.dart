import '../core/utils/format.dart';

T? _opt<T>(Object? v, T Function(Map<String, dynamic>) f) => v == null ? null : f(v as Map<String, dynamic>);
List<T> _list<T>(Object? v, T Function(Map<String, dynamic>) f) =>
    ((v as List?) ?? const []).map((e) => f(e as Map<String, dynamic>)).toList();

class HealthPostRef {
  HealthPostRef({
    required this.id,
    required this.name,
    this.nameNe,
    this.type,
    this.status,
    this.rejectionReason,
    this.province,
    this.municipality,
    this.district,
    this.ward,
    this.address,
    this.phone,
    this.facilityCode,
    this.vaccinationDays,
    this.latitude,
    this.longitude,
  });
  final String id;
  final String name;
  final String? nameNe;
  final String? type; // health_post | phc | hospital | urban_clinic
  final String? status; // pending | approved | rejected | suspended
  final String? rejectionReason;
  final String? province;
  final String? municipality;
  final String? district;
  final int? ward;
  final String? address;
  final String? phone;
  final String? facilityCode;
  final String? vaccinationDays;
  final double? latitude;
  final double? longitude;

  String localName(String lang) => lang == 'ne' && nameNe != null ? nameNe! : name;

  factory HealthPostRef.fromJson(Map<String, dynamic> j) => HealthPostRef(
    id: j['id'] as String,
    name: j['name'] as String,
    nameNe: j['nameNe'] as String?,
    type: j['type'] as String?,
    status: j['status'] as String?,
    rejectionReason: j['rejectionReason'] as String?,
    province: j['province'] as String?,
    municipality: j['municipality'] as String?,
    district: j['district'] as String?,
    ward: j['ward'] as int?,
    address: j['address'] as String?,
    phone: j['phone'] as String?,
    facilityCode: j['facilityCode'] as String?,
    vaccinationDays: j['vaccinationDays'] as String?,
    latitude: (j['latitude'] as num?)?.toDouble(),
    longitude: (j['longitude'] as num?)?.toDouble(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'nameNe': nameNe,
    'type': type,
    'status': status,
    'rejectionReason': rejectionReason,
    'province': province,
    'municipality': municipality,
    'district': district,
    'ward': ward,
    'address': address,
    'phone': phone,
    'facilityCode': facilityCode,
    'vaccinationDays': vaccinationDays,
    'latitude': latitude,
    'longitude': longitude,
  };
}

/// The signed-in staff member's link to their health post.
class Membership {
  Membership({required this.role, this.title, required this.status, this.ward, required this.healthPost});
  final String role; // in_charge | worker
  final String? title; // fchv | health_worker (workers)
  final String status; // active | disabled
  final int? ward;
  final HealthPostRef healthPost;

  bool get isActive => status == 'active' && healthPost.status == 'approved';
  bool get isInCharge => role == 'in_charge';

  factory Membership.fromJson(Map<String, dynamic> j) => Membership(
    role: j['role'] as String,
    title: j['title'] as String?,
    status: j['status'] as String,
    ward: j['ward'] as int?,
    healthPost: HealthPostRef.fromJson(j['healthPost'] as Map<String, dynamic>),
  );

  Map<String, dynamic> toJson() => {
    'role': role,
    'title': title,
    'status': status,
    'ward': ward,
    'healthPost': healthPost.toJson(),
  };
}

class Me {
  Me({
    required this.id,
    required this.phone,
    this.email,
    this.name,
    required this.role,
    this.status = 'active',
    required this.language,
    this.relationship,
    this.mustChangePassword = false,
    this.preferredHealthPost,
    required this.childrenCount,
    required this.pendingChildMatches,
    this.membership,
  });
  final String id;
  final String phone;
  final String? email;
  final String? name;
  final String role; // parent | in_charge | worker | admin
  final String status; // active | disabled
  final String language;
  final String? relationship;
  final bool mustChangePassword;
  final HealthPostRef? preferredHealthPost;
  final int childrenCount;
  final int pendingChildMatches;
  final Membership? membership;

  bool get isParent => role == 'parent';
  bool get isStaff => role == 'in_charge' || role == 'worker';
  bool get isAdmin => role == 'admin';
  bool get isInCharge => role == 'in_charge';
  Membership? get activeMembership => membership != null && membership!.isActive ? membership : null;

  factory Me.fromJson(Map<String, dynamic> j) => Me(
    id: j['id'] as String,
    phone: j['phone'] as String,
    email: j['email'] as String?,
    name: j['name'] as String?,
    role: j['role'] as String,
    status: j['status'] as String? ?? 'active',
    language: j['language'] as String? ?? 'en',
    relationship: j['relationship'] as String?,
    mustChangePassword: j['mustChangePassword'] as bool? ?? false,
    preferredHealthPost: _opt(j['preferredHealthPost'], HealthPostRef.fromJson),
    childrenCount: j['childrenCount'] as int? ?? 0,
    pendingChildMatches: j['pendingChildMatches'] as int? ?? 0,
    membership: _opt(j['membership'], Membership.fromJson),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'phone': phone,
    'email': email,
    'name': name,
    'role': role,
    'status': status,
    'language': language,
    'relationship': relationship,
    'mustChangePassword': mustChangePassword,
    'preferredHealthPost': preferredHealthPost?.toJson(),
    'childrenCount': childrenCount,
    'pendingChildMatches': pendingChildMatches,
    'membership': membership?.toJson(),
  };
}

/// One dose of the 18-dose plan for a birth date (registration step 5 / past doses).
class PlanItem {
  PlanItem({
    required this.vaccineId,
    required this.shortEn,
    required this.shortNe,
    required this.ageLabelEn,
    required this.ageLabelNe,
    required this.visit,
    required this.dueDate,
    required this.isDue,
  });
  final String vaccineId, shortEn, shortNe, ageLabelEn, ageLabelNe;
  final int visit;
  final DateTime dueDate;
  final bool isDue;
  String short(String lang) => lang == 'ne' ? shortNe : shortEn;
  String ageLabel(String lang) => lang == 'ne' ? ageLabelNe : ageLabelEn;
  factory PlanItem.fromJson(Map<String, dynamic> j) => PlanItem(
    vaccineId: j['vaccineId'] as String,
    shortEn: j['shortEn'] as String,
    shortNe: j['shortNe'] as String,
    ageLabelEn: j['ageLabelEn'] as String,
    ageLabelNe: j['ageLabelNe'] as String,
    visit: j['visit'] as int,
    dueDate: parseDate(j['dueDate'] as String),
    isDue: j['isDue'] as bool,
  );
}

/// A worker (or the in-charge) in the in-charge's Staff list.
class StaffMember {
  StaffMember({
    required this.userId,
    this.name,
    required this.phone,
    required this.role,
    this.title,
    required this.status,
    this.ward,
    required this.mustChangePassword,
  });
  final String userId, phone, role, status;
  final String? name, title;
  final int? ward;
  final bool mustChangePassword;
  bool get isActive => status == 'active';
  factory StaffMember.fromJson(Map<String, dynamic> j) => StaffMember(
    userId: j['userId'] as String,
    name: j['name'] as String?,
    phone: j['phone'] as String,
    role: j['role'] as String,
    title: j['title'] as String?,
    status: j['status'] as String,
    ward: j['ward'] as int?,
    mustChangePassword: j['mustChangePassword'] as bool? ?? false,
  );
}

/// Health post as the Khop admin sees it (list and detail).
class AdminPost {
  AdminPost({
    required this.post,
    this.inChargeId,
    this.inChargeName,
    this.inChargePhone,
    required this.createdAt,
    this.approvedBy,
  });
  final HealthPostRef post;
  final String? inChargeId, inChargeName, inChargePhone, approvedBy;
  final DateTime createdAt;
  factory AdminPost.fromJson(Map<String, dynamic> j) {
    final ic = j['inCharge'] as Map<String, dynamic>?;
    return AdminPost(
      post: HealthPostRef.fromJson(j),
      inChargeId: ic?['id'] as String?,
      inChargeName: ic?['name'] as String?,
      inChargePhone: ic?['phone'] as String?,
      approvedBy: j['approvedBy'] as String?,
      createdAt: DateTime.parse(j['createdAt'] as String),
    );
  }
}

class VaccineRef {
  VaccineRef({required this.id, required this.shortEn, required this.shortNe, this.doseId});
  final String id;
  final String shortEn;
  final String shortNe;
  final String? doseId;
  String short(String lang) => lang == 'ne' ? shortNe : shortEn;
  factory VaccineRef.fromJson(Map<String, dynamic> j) => VaccineRef(
    id: j['id'] as String,
    shortEn: j['shortEn'] as String,
    shortNe: j['shortNe'] as String,
    doseId: j['doseId'] as String?,
  );
}

class NextDue {
  NextDue({
    required this.visit,
    required this.ageLabelEn,
    required this.ageLabelNe,
    required this.dueDate,
    required this.daysUntil,
    required this.vaccines,
  });
  final int visit;
  final String ageLabelEn;
  final String ageLabelNe;
  final DateTime dueDate;
  final int daysUntil;
  final List<VaccineRef> vaccines;
  String ageLabel(String lang) => lang == 'ne' ? ageLabelNe : ageLabelEn;
  factory NextDue.fromJson(Map<String, dynamic> j) => NextDue(
    visit: j['visit'] as int,
    ageLabelEn: j['ageLabelEn'] as String,
    ageLabelNe: j['ageLabelNe'] as String,
    dueDate: parseDate(j['dueDate'] as String),
    daysUntil: j['daysUntil'] as int,
    vaccines: _list(j['vaccines'], VaccineRef.fromJson),
  );
}

class Summary {
  Summary({
    required this.total,
    required this.verified,
    required this.givenByParent,
    required this.done,
    required this.overdueCount,
    this.nextDue,
  });
  final int total, verified, givenByParent, done, overdueCount;
  final NextDue? nextDue;
  factory Summary.fromJson(Map<String, dynamic> j) => Summary(
    total: j['total'] as int,
    verified: j['verified'] as int,
    givenByParent: j['givenByParent'] as int,
    done: j['done'] as int,
    overdueCount: j['overdueCount'] as int,
    nextDue: _opt(j['nextDue'], NextDue.fromJson),
  );
}

enum DoseStatus { due, givenByParent, verified, missed }

DoseStatus _status(String s) => switch (s) {
  'given_by_parent' => DoseStatus.givenByParent,
  'verified' => DoseStatus.verified,
  'missed' => DoseStatus.missed,
  _ => DoseStatus.due,
};

class Dose {
  Dose({
    required this.id,
    required this.vaccineId,
    required this.nameEn,
    required this.nameNe,
    required this.shortEn,
    required this.shortNe,
    required this.ageLabelEn,
    required this.ageLabelNe,
    required this.visit,
    required this.sortOrder,
    required this.dueDate,
    required this.status,
    this.givenDate,
    this.givenPlace,
    this.lotNumber,
    this.recordedBy,
    this.verifiedBy,
    this.recordedAt,
    this.pending = false,
  });
  final String id, vaccineId, nameEn, nameNe, shortEn, shortNe, ageLabelEn, ageLabelNe;
  final int visit, sortOrder;
  final DateTime dueDate;
  final DoseStatus status;
  final DateTime? givenDate;
  final String? givenPlace, lotNumber, recordedBy, verifiedBy;
  final DateTime? recordedAt;

  /// True while an offline mark is waiting to sync.
  final bool pending;

  bool get isDone => status == DoseStatus.verified || status == DoseStatus.givenByParent;
  bool get isOpen => !isDone;
  String short(String lang) => lang == 'ne' ? shortNe : shortEn;
  String name(String lang) => lang == 'ne' ? nameNe : nameEn;
  String ageLabel(String lang) => lang == 'ne' ? ageLabelNe : ageLabelEn;

  Dose copyWith({DoseStatus? status, DateTime? givenDate, bool clearGiven = false, bool? pending}) => Dose(
    id: id,
    vaccineId: vaccineId,
    nameEn: nameEn,
    nameNe: nameNe,
    shortEn: shortEn,
    shortNe: shortNe,
    ageLabelEn: ageLabelEn,
    ageLabelNe: ageLabelNe,
    visit: visit,
    sortOrder: sortOrder,
    dueDate: dueDate,
    status: status ?? this.status,
    givenDate: clearGiven ? null : (givenDate ?? this.givenDate),
    givenPlace: clearGiven ? null : givenPlace,
    lotNumber: lotNumber,
    recordedBy: recordedBy,
    verifiedBy: verifiedBy,
    recordedAt: recordedAt,
    pending: pending ?? this.pending,
  );

  factory Dose.fromJson(Map<String, dynamic> j) => Dose(
    id: j['id'] as String,
    vaccineId: j['vaccineId'] as String,
    nameEn: j['nameEn'] as String,
    nameNe: j['nameNe'] as String,
    shortEn: j['shortEn'] as String,
    shortNe: j['shortNe'] as String,
    ageLabelEn: j['ageLabelEn'] as String,
    ageLabelNe: j['ageLabelNe'] as String,
    visit: j['visit'] as int,
    sortOrder: j['sortOrder'] as int,
    dueDate: parseDate(j['dueDate'] as String),
    status: _status(j['status'] as String),
    givenDate: j['givenDate'] == null ? null : parseDate(j['givenDate'] as String),
    givenPlace: j['givenPlace'] as String?,
    lotNumber: j['lotNumber'] as String?,
    recordedBy: j['recordedBy'] as String?,
    verifiedBy: j['verifiedBy'] as String?,
    recordedAt: j['recordedAt'] == null ? null : DateTime.parse(j['recordedAt'] as String),
  );
}

/// One visit (age milestone) in the schedule, e.g. "10 weeks" with 4 doses.
enum VisitState { verified, selfReported, due, overdue, upcoming }

class Visit {
  Visit(this.number, this.doses);
  final int number;
  final List<Dose> doses;

  DateTime get dueDate => doses.first.dueDate;
  String ageLabel(String lang) => doses.first.ageLabel(lang);
  String vaccines(String lang) => doses.map((d) => d.short(lang)).join(' · ');
  DateTime? get givenDate => doses
      .map((d) => d.givenDate)
      .whereType<DateTime>()
      .fold<DateTime?>(null, (a, b) => a == null || b.isAfter(a) ? b : a);

  VisitState state(DateTime today, {bool isNext = false}) {
    if (doses.every((d) => d.status == DoseStatus.verified)) return VisitState.verified;
    if (doses.every((d) => d.isDone)) return VisitState.selfReported;
    if (doses.any((d) => d.isOpen && d.dueDate.isBefore(today))) return VisitState.overdue;
    if (isNext) return VisitState.due;
    return VisitState.upcoming;
  }

  static List<Visit> group(List<Dose> doses) {
    final map = <int, List<Dose>>{};
    for (final d in doses) {
      map.putIfAbsent(d.visit, () => []).add(d);
    }
    final keys = map.keys.toList()..sort();
    return [for (final k in keys) Visit(k, map[k]!..sort((a, b) => a.sortOrder.compareTo(b.sortOrder)))];
  }
}

class ChildModel {
  ChildModel({
    required this.id,
    required this.name,
    required this.sex,
    required this.dobAd,
    required this.ageDays,
    this.guardianName,
    this.guardianRelation,
    required this.guardianPhone,
    this.ward,
    this.healthPost,
    required this.summary,
    required this.doses,
    this.guardianUsesApp,
  });
  final String id, name, sex, guardianPhone;
  final DateTime dobAd;
  final int ageDays;
  final String? guardianName, guardianRelation;
  final int? ward;
  final HealthPostRef? healthPost;
  final Summary summary;
  final List<Dose> doses;

  /// Staff only: whether the guardian has linked the child in the app.
  final bool? guardianUsesApp;

  String get firstName => name.split(' ').first;
  List<Visit> get visits => Visit.group(doses);

  factory ChildModel.fromJson(Map<String, dynamic> j) => ChildModel(
    id: j['id'] as String,
    name: j['name'] as String,
    sex: j['sex'] as String,
    dobAd: parseDate(j['dobAd'] as String),
    ageDays: j['ageDays'] as int,
    guardianName: j['guardianName'] as String?,
    guardianRelation: j['guardianRelation'] as String?,
    guardianPhone: j['guardianPhone'] as String,
    ward: j['ward'] as int?,
    healthPost: _opt(j['healthPost'], HealthPostRef.fromJson),
    summary: Summary.fromJson(j['summary'] as Map<String, dynamic>),
    doses: _list(j['doses'], Dose.fromJson),
    guardianUsesApp: j['guardianUsesApp'] as bool?,
  );
}

class ChildMatch {
  ChildMatch({
    required this.id,
    required this.name,
    required this.sex,
    required this.dobAd,
    this.healthPost,
    this.registeredBy,
    required this.recordedDoses,
  });
  final String id, name, sex;
  final DateTime dobAd;
  final HealthPostRef? healthPost;
  final String? registeredBy;
  final int recordedDoses;
  factory ChildMatch.fromJson(Map<String, dynamic> j) => ChildMatch(
    id: j['id'] as String,
    name: j['name'] as String,
    sex: j['sex'] as String,
    dobAd: parseDate(j['dobAd'] as String),
    healthPost: _opt(j['healthPost'], HealthPostRef.fromJson),
    registeredBy: j['registeredBy'] as String?,
    recordedDoses: j['recordedDoses'] as int? ?? 0,
  );
}

class NotificationItem {
  NotificationItem({
    required this.id,
    required this.type,
    required this.titleEn,
    required this.titleNe,
    required this.bodyEn,
    required this.bodyNe,
    required this.data,
    this.readAt,
    required this.createdAt,
  });
  final String id, type, titleEn, titleNe, bodyEn, bodyNe;
  final Map<String, dynamic> data;
  final DateTime? readAt;
  final DateTime createdAt;
  bool get unread => readAt == null;
  String title(String lang) => lang == 'ne' ? titleNe : titleEn;
  String body(String lang) => lang == 'ne' ? bodyNe : bodyEn;
  String? get route => data['route'] as String?;
  factory NotificationItem.fromJson(Map<String, dynamic> j) => NotificationItem(
    id: j['id'] as String,
    type: j['type'] as String,
    titleEn: j['titleEn'] as String,
    titleNe: j['titleNe'] as String,
    bodyEn: j['bodyEn'] as String,
    bodyNe: j['bodyNe'] as String,
    data: (j['data'] as Map?)?.cast<String, dynamic>() ?? const {},
    readAt: j['readAt'] == null ? null : DateTime.parse(j['readAt'] as String),
    createdAt: DateTime.parse(j['createdAt'] as String),
  );
}

class HealthPostItem extends HealthPostRef {
  HealthPostItem({
    required super.id,
    required super.name,
    super.nameNe,
    super.ward,
    super.municipality,
    super.district,
    super.phone,
    super.vaccinationDays,
    super.latitude,
    super.longitude,
    required this.postType,
    required this.isMine,
    this.distanceKm,
    this.nextSessionDate,
    this.nextSessionTime,
  });
  final String postType;
  final DateTime? nextSessionDate;
  final String? nextSessionTime;
  final bool isMine;
  final double? distanceKm;
  factory HealthPostItem.fromJson(Map<String, dynamic> j) => HealthPostItem(
    id: j['id'] as String,
    name: j['name'] as String,
    nameNe: j['nameNe'] as String?,
    ward: j['ward'] as int?,
    municipality: j['municipality'] as String?,
    district: j['district'] as String?,
    phone: j['phone'] as String?,
    vaccinationDays: j['vaccinationDays'] as String?,
    latitude: (j['latitude'] as num?)?.toDouble(),
    longitude: (j['longitude'] as num?)?.toDouble(),
    postType: j['postType'] as String? ?? 'Health Post',
    isMine: j['isMine'] as bool? ?? false,
    distanceKm: (j['distanceKm'] as num?)?.toDouble(),
    nextSessionDate: j['nextSession'] == null ? null : parseDate((j['nextSession'] as Map)['date'] as String),
    nextSessionTime: j['nextSession'] == null ? null : (j['nextSession'] as Map)['startTime'] as String?,
  );
}

class ReminderSettings {
  ReminderSettings({
    required this.pushOn,
    required this.smsOn,
    required this.daysBefore,
    required this.dayBeforeOn,
    required this.onDayOn,
    required this.smsLanguage,
  });
  final bool pushOn, smsOn, dayBeforeOn, onDayOn;
  final int daysBefore;
  final String smsLanguage;
  factory ReminderSettings.fromJson(Map<String, dynamic> j) => ReminderSettings(
    pushOn: j['pushOn'] as bool,
    smsOn: j['smsOn'] as bool,
    daysBefore: j['daysBefore'] as int,
    dayBeforeOn: j['dayBeforeOn'] as bool,
    onDayOn: j['onDayOn'] as bool,
    smsLanguage: j['smsLanguage'] as String,
  );
  ReminderSettings copyWith({
    bool? pushOn,
    bool? smsOn,
    int? daysBefore,
    bool? dayBeforeOn,
    bool? onDayOn,
    String? smsLanguage,
  }) => ReminderSettings(
    pushOn: pushOn ?? this.pushOn,
    smsOn: smsOn ?? this.smsOn,
    daysBefore: daysBefore ?? this.daysBefore,
    dayBeforeOn: dayBeforeOn ?? this.dayBeforeOn,
    onDayOn: onDayOn ?? this.onDayOn,
    smsLanguage: smsLanguage ?? this.smsLanguage,
  );
  Map<String, dynamic> toJson() => {
    'pushOn': pushOn,
    'smsOn': smsOn,
    'daysBefore': daysBefore,
    'dayBeforeOn': dayBeforeOn,
    'onDayOn': onDayOn,
    'smsLanguage': smsLanguage,
  };
}

// ---------- Health post side ----------

class DashCard {
  DashCard({
    required this.childId,
    required this.childName,
    required this.ageDays,
    this.guardianName,
    required this.guardianPhone,
    this.ward,
    required this.dueDate,
    required this.days,
    required this.vaccines,
    this.givenDate,
  });
  final String childId, childName, guardianPhone;
  final int ageDays, days;
  final String? guardianName;
  final int? ward;
  final DateTime dueDate;
  final DateTime? givenDate;
  final List<VaccineRef> vaccines;
  factory DashCard.fromJson(Map<String, dynamic> j) => DashCard(
    childId: j['childId'] as String,
    childName: j['childName'] as String,
    ageDays: j['ageDays'] as int,
    guardianName: j['guardianName'] as String?,
    guardianPhone: j['guardianPhone'] as String,
    ward: j['ward'] as int?,
    dueDate: parseDate(j['dueDate'] as String),
    days: j['days'] as int,
    vaccines: _list(j['vaccines'], VaccineRef.fromJson),
    givenDate: j['givenDate'] == null ? null : parseDate(j['givenDate'] as String),
  );
}

class Dashboard {
  Dashboard({
    required this.staffName,
    required this.staffRole,
    required this.healthPost,
    required this.counts,
    required this.overdue,
    required this.due,
    required this.verify,
  });
  final String? staffName;
  final String staffRole;
  final HealthPostRef healthPost;
  final Map<String, int> counts;
  final List<DashCard> overdue, due, verify;
  factory Dashboard.fromJson(Map<String, dynamic> j) => Dashboard(
    staffName: (j['staff'] as Map)['name'] as String?,
    staffRole: ((j['staff'] as Map)['title'] ?? (j['staff'] as Map)['role']) as String,
    healthPost: HealthPostRef.fromJson(j['healthPost'] as Map<String, dynamic>),
    counts: (j['counts'] as Map).map((k, v) => MapEntry(k as String, v as int)),
    overdue: _list(j['overdue'], DashCard.fromJson),
    due: _list(j['due'], DashCard.fromJson),
    verify: _list(j['verify'], DashCard.fromJson),
  );
}

class ChildListItem {
  ChildListItem({
    required this.id,
    required this.name,
    required this.sex,
    required this.dobAd,
    required this.ageDays,
    this.guardianName,
    required this.guardianPhone,
    this.ward,
    required this.summary,
    required this.toVerify,
  });
  final String id, name, sex, guardianPhone;
  final DateTime dobAd;
  final int ageDays, toVerify;
  final String? guardianName;
  final int? ward;
  final Summary summary;
  factory ChildListItem.fromJson(Map<String, dynamic> j) => ChildListItem(
    id: j['id'] as String,
    name: j['name'] as String,
    sex: j['sex'] as String,
    dobAd: parseDate(j['dobAd'] as String),
    ageDays: j['ageDays'] as int,
    guardianName: j['guardianName'] as String?,
    guardianPhone: j['guardianPhone'] as String,
    ward: j['ward'] as int?,
    summary: Summary.fromJson(j['summary'] as Map<String, dynamic>),
    toVerify: j['toVerify'] as int? ?? 0,
  );
}
