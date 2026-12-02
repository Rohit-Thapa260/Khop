import 'package:khop/core/utils/format.dart';

/// JSON shaped like the API responses, built relative to today (like the API seed).
String _d(DateTime d) => isoDate(d);
DateTime _t() => today();

const _vaccines = [
  ('BCG', 'BCG', 'बीसीजी', 'BCG', 'बीसीजी', 0, 'At birth', 'जन्मने बित्तिकै', 1),
  ('OPV1', 'OPV 1', 'ओपीभी १', 'OPV 1', 'ओपीभी १', 42, '6 weeks', '६ हप्ता', 2),
  ('PENTA1', 'Pentavalent 1', 'पेन्टाभ्यालेन्ट १', 'Penta 1', 'पेन्टा १', 42, '6 weeks', '६ हप्ता', 2),
  ('PCV1', 'PCV 1', 'पीसीभी १', 'PCV 1', 'पीसीभी १', 42, '6 weeks', '६ हप्ता', 2),
  ('ROTA1', 'Rota 1', 'रोटा १', 'Rota 1', 'रोटा १', 42, '6 weeks', '६ हप्ता', 2),
  ('FIPV1', 'fIPV 1', 'एफआईपीभी १', 'fIPV 1', 'एफआईपीभी १', 42, '6 weeks', '६ हप्ता', 2),
  ('OPV2', 'OPV 2', 'ओपीभी २', 'OPV 2', 'ओपीभी २', 70, '10 weeks', '१० हप्ता', 3),
  ('PENTA2', 'Pentavalent 2', 'पेन्टाभ्यालेन्ट २', 'Penta 2', 'पेन्टा २', 70, '10 weeks', '१० हप्ता', 3),
  ('PCV2', 'PCV 2', 'पीसीभी २', 'PCV 2', 'पीसीभी २', 70, '10 weeks', '१० हप्ता', 3),
  ('ROTA2', 'Rota 2', 'रोटा २', 'Rota 2', 'रोटा २', 70, '10 weeks', '१० हप्ता', 3),
  ('OPV3', 'OPV 3', 'ओपीभी ३', 'OPV 3', 'ओपीभी ३', 98, '14 weeks', '१४ हप्ता', 4),
  ('PENTA3', 'Pentavalent 3', 'पेन्टाभ्यालेन्ट ३', 'Penta 3', 'पेन्टा ३', 98, '14 weeks', '१४ हप्ता', 4),
  ('FIPV2', 'fIPV 2', 'एफआईपीभी २', 'fIPV 2', 'एफआईपीभी २', 98, '14 weeks', '१४ हप्ता', 4),
  ('PCV3', 'PCV 3', 'पीसीभी ३', 'PCV 3', 'पीसीभी ३', 274, '9 months', '९ महिना', 5),
  ('MR1', 'MR 1 (measles-rubella)', 'दादुरा-रुबेला १', 'MR 1', 'एमआर १', 274, '9 months', '९ महिना', 5),
  ('JE', 'JE (Japanese encephalitis)', 'जापानी इन्सेफलाइटिस', 'JE', 'जेई', 365, '12 months', '१२ महिना', 6),
  ('MR2', 'MR 2 (measles-rubella)', 'दादुरा-रुबेला २', 'MR 2', 'एमआर २', 456, '15 months', '१५ महिना', 7),
  ('TCV', 'TCV (typhoid)', 'टाइफाइड (टीसीभी)', 'TCV', 'टीसीभी', 456, '15 months', '१५ महिना', 7),
];

Map<String, dynamic> hp() => {
  'id': 'hp1', 'name': 'Ward 5 Health Post', 'nameNe': 'वडा ५ स्वास्थ्य चौकी', 'phone': '014000005',
  'vaccinationDays': 'Sun–Fri, 10 AM – 2 PM', 'latitude': 27.75, 'longitude': 85.33,
};

/// A child [ageDays] old; [status] decides each dose's status.
Map<String, dynamic> child({
  required String id,
  required String name,
  required String sex,
  required int ageDays,
  required String Function(String vaccineId, int dueInDays) status,
}) {
  final dob = _t().subtract(Duration(days: ageDays));
  final doses = <Map<String, dynamic>>[];
  var i = 0;
  for (final v in _vaccines) {
    i++;
    final due = dob.add(Duration(days: v.$6));
    final dueIn = due.difference(_t()).inDays;
    final st = status(v.$1, dueIn);
    final given = st == 'verified' || st == 'given_by_parent';
    doses.add({
      'id': '$id-${v.$1}', 'vaccineId': v.$1, 'nameEn': v.$2, 'nameNe': v.$3, 'shortEn': v.$4, 'shortNe': v.$5,
      'ageLabelEn': v.$7, 'ageLabelNe': v.$8, 'visit': v.$9, 'sortOrder': i, 'dueDate': _d(due), 'status': st,
      'givenDate': given ? _d(due.isAfter(_t()) ? _t() : due.add(const Duration(days: 1))) : null,
      'givenPlace': given ? 'Ward 5 Health Post' : null, 'lotNumber': st == 'verified' ? 'LOT-24' : null,
      'recordedBy': st == 'given_by_parent' ? 'Sita Shrestha' : (st == 'verified' ? 'Kamala Tamang' : null),
      'verifiedBy': st == 'verified' ? 'Kamala Tamang' : null,
    });
  }
  final open = doses.where((d) => d['status'] == 'due' || d['status'] == 'missed').toList();
  Map<String, dynamic>? next;
  if (open.isNotEmpty) {
    final visit = open.first['visit'];
    next = {
      'visit': visit, 'ageLabelEn': open.first['ageLabelEn'], 'ageLabelNe': open.first['ageLabelNe'],
      'dueDate': open.first['dueDate'], 'daysUntil': parseDate(open.first['dueDate'] as String).difference(_t()).inDays,
      'vaccines': [for (final d in open.where((d) => d['visit'] == visit)) {'id': d['vaccineId'], 'shortEn': d['shortEn'], 'shortNe': d['shortNe']}],
    };
  }
  return {
    'id': id, 'name': name, 'sex': sex, 'dobAd': _d(dob), 'ageDays': ageDays,
    'guardianName': 'Sita Shrestha', 'guardianRelation': 'mother', 'guardianPhone': '9800000001', 'ward': 5,
    'healthPost': hp(),
    'summary': {
      'total': 18,
      'verified': doses.where((d) => d['status'] == 'verified').length,
      'givenByParent': doses.where((d) => d['status'] == 'given_by_parent').length,
      'done': doses.where((d) => d['status'] == 'verified' || d['status'] == 'given_by_parent').length,
      'overdueCount': open.where((d) => parseDate(d['dueDate'] as String).isBefore(_t())).length,
      'nextDue': next,
    },
    'doses': doses,
  };
}

Map<String, dynamic> aarav() => child(
  id: 'c1', name: 'Aarav Shrestha', sex: 'boy', ageDays: 66,
  status: (v, dueIn) => v == 'BCG' ? 'verified' : (dueIn < 0 ? 'given_by_parent' : 'due'),
);

Map<String, dynamic> anu() => child(id: 'c2', name: 'Anu Shrestha', sex: 'girl', ageDays: 669, status: (_, _) => 'verified');

Map<String, dynamic> prakriti() => child(
  id: 'c3', name: 'Prakriti Magar', sex: 'girl', ageDays: 110,
  status: (v, dueIn) => dueIn < -30 ? 'verified' : (dueIn < 0 ? 'missed' : 'due'),
);

Map<String, dynamic> parentMe() => {
  'id': 'u1', 'phone': '9800000001', 'name': 'Sita Shrestha', 'role': 'parent', 'status': 'active', 'language': 'en',
  'relationship': 'mother', 'mustChangePassword': false, 'childrenCount': 2, 'pendingChildMatches': 0, 'membership': null,
};

Map<String, dynamic> staffMe({String role = 'worker', String postStatus = 'approved', bool mustChange = false}) => {
  'id': 'u4', 'phone': '9800000004', 'name': 'Kamala Tamang', 'role': role, 'status': 'active', 'language': 'en',
  'mustChangePassword': mustChange, 'childrenCount': 0, 'pendingChildMatches': 0,
  'membership': {
    'role': role, 'title': role == 'worker' ? 'fchv' : null, 'status': 'active', 'ward': 5,
    'healthPost': {...hp(), 'status': postStatus, 'type': 'health_post', 'province': 'Bagmati', 'address': 'Dhapasi',
      if (postStatus == 'rejected') 'rejectionReason': 'Ward number does not match'},
  },
};

Map<String, dynamic> adminMe() => {
  'id': 'u6', 'phone': '9800000006', 'email': 'admin@khop.test', 'name': 'Khop Admin', 'role': 'admin',
  'status': 'active', 'language': 'en', 'childrenCount': 0, 'pendingChildMatches': 0, 'membership': null,
};

Map<String, dynamic> dashboard() {
  final t = _t();
  return {
    'date': _d(t),
    'staff': {'name': 'Kamala Tamang', 'role': 'worker', 'title': 'fchv', 'ward': 5},
    'healthPost': hp(),
    'counts': {'overdue': 2, 'due': 3, 'verify': 1, 'givenToday': 3},
    'overdue': [
      {'childId': 'c3', 'childName': 'Prakriti Magar', 'ageDays': 110, 'guardianName': 'Rita Magar', 'guardianPhone': '9800000002', 'ward': 5, 'dueDate': _d(t.subtract(const Duration(days: 12))), 'days': -12, 'vaccines': [{'id': 'OPV3', 'doseId': 'x', 'shortEn': 'OPV 3', 'shortNe': 'ओपीभी ३'}, {'id': 'PENTA3', 'doseId': 'y', 'shortEn': 'Penta 3', 'shortNe': 'पेन्टा ३'}, {'id': 'FIPV2', 'doseId': 'z', 'shortEn': 'fIPV 2', 'shortNe': 'एफआईपीभी २'}]},
      {'childId': 'c5', 'childName': 'Bibek Thapa', 'ageDays': 300, 'guardianName': 'Ramesh Thapa', 'guardianPhone': '9800000008', 'ward': 5, 'dueDate': _d(t.subtract(const Duration(days: 5))), 'days': -5, 'vaccines': [{'id': 'PCV3', 'doseId': 'a', 'shortEn': 'PCV 3', 'shortNe': 'पीसीभी ३'}, {'id': 'MR1', 'doseId': 'b', 'shortEn': 'MR 1', 'shortNe': 'एमआर १'}]},
    ],
    'due': [],
    'verify': [],
  };
}

List<Map<String, dynamic>> notifications() => [
  {'id': 'n1', 'type': 'reminder_due', 'titleEn': "Aarav's 10-week vaccines are in 4 days", 'titleNe': 'आरवको १० हप्ताको खोप ४ दिनमा छ', 'bodyEn': 'OPV 2, Penta 2, PCV 2, Rota 2 · Ward 5 Health Post', 'bodyNe': 'ओपीभी २, पेन्टा २ · वडा ५ स्वास्थ्य चौकी', 'data': {'route': '/schedule/c1'}, 'readAt': null, 'createdAt': DateTime.now().toUtc().toIso8601String()},
  {'id': 'n2', 'type': 'dose_verified', 'titleEn': "Ward 5 Health Post verified Anu's vaccines", 'titleNe': 'अनुको खोप प्रमाणित', 'bodyEn': 'All 18 doses are on the official record.', 'bodyNe': 'सबै १८ खोप', 'data': {'route': '/card/c2'}, 'readAt': DateTime.now().toUtc().toIso8601String(), 'createdAt': DateTime.now().subtract(const Duration(days: 3)).toUtc().toIso8601String()},
];
