import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../core/utils/format.dart';
import '../../models/models.dart';

/// H6 dashboard (cached for offline use in the field).
final dashboardProvider = FutureProvider<Cached<Dashboard>>((ref) async {
  ref.watch(dataVersionProvider);
  return cachedGet(ref, 'hp-dashboard', '/hp/dashboard', (j) => Dashboard.fromJson(j as Map<String, dynamic>));
});

class HpChildrenQuery {
  const HpChildrenQuery(this.filter, this.q);
  final String filter;
  final String q;
  @override
  bool operator ==(Object other) => other is HpChildrenQuery && other.filter == filter && other.q == q;
  @override
  int get hashCode => Object.hash(filter, q);
}

/// H14 children list with search + filter.
final hpChildrenProvider = FutureProvider.family<Cached<List<ChildListItem>>, HpChildrenQuery>((ref, query) async {
  ref.watch(dataVersionProvider);
  return cachedGet(
    ref,
    'hp-children:${query.filter}:${query.q}',
    '/hp/children',
    (j) => ((j as Map)['items'] as List).map((e) => ChildListItem.fromJson(e as Map<String, dynamic>)).toList(),
    query: {'filter': query.filter, if (query.q.isNotEmpty) 'q': query.q},
  );
});

/// One child with the full schedule (H8, H9, H15).
final hpChildProvider = FutureProvider.family<Cached<ChildModel>, String>((ref, id) async {
  ref.watch(dataVersionProvider);
  return cachedGet(ref, 'child:$id', '/children/$id', (j) => ChildModel.fromJson(j as Map<String, dynamic>));
});

class ContactInfo {
  ContactInfo(this.json);
  final Map<String, dynamic> json;
  String get childName => json['childName'] as String;
  String? get guardianName => json['guardianName'] as String?;
  String? get guardianRelation => json['guardianRelation'] as String?;
  String get phone => json['guardianPhone'] as String;
  Summary get summary => Summary.fromJson(json['summary'] as Map<String, dynamic>);
  String template(String kind, String lang) => ((json['templates'] as Map)[kind] as Map)[lang] as String;
  DateTime? get lastSmsAt => json['lastSmsAt'] == null ? null : DateTime.parse(json['lastSmsAt'] as String);
}

/// H7 contact details and SMS templates.
final contactProvider = FutureProvider.autoDispose.family<ContactInfo, String>((ref, childId) async {
  final r = await ref.read(apiProvider).get<Map<String, dynamic>>('/hp/children/$childId/contact');
  return ContactInfo(r);
});

/// Records doses as verified (H9 / "Mark given" on H6).
Future<void> recordDoses(
  WidgetRef ref, {
  required String childId,
  required List<String> vaccineIds,
  String? lot,
  DateTime? givenDate,
}) async {
  await ref.read(apiProvider).post('/doses/record', {
    'childId': childId,
    'vaccineIds': vaccineIds,
    if (lot != null && lot.trim().isNotEmpty) 'lotNumber': lot.trim(),
    if (givenDate != null) 'givenDate': isoDate(givenDate),
  });
  ref.read(dataVersionProvider.notifier).bump();
}
