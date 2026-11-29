import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../core/storage/db.dart';
import '../../core/utils/format.dart';
import '../../models/models.dart';

/// Applies writes still waiting in the offline queue, so the screen shows what the parent did.
ChildModel applyPending(ChildModel c, List<PendingMutation> pending) {
  final mine = pending.where((m) => m.childId == c.id).toList();
  if (mine.isEmpty) return c;
  final doses = [...c.doses];
  for (final m in mine) {
    final body = jsonDecode(m.body) as Map<String, dynamic>;
    final ids = (body['vaccineIds'] as List).cast<String>().toSet();
    final given = body['givenDate'] == null ? today() : parseDate(body['givenDate'] as String);
    for (var i = 0; i < doses.length; i++) {
      final d = doses[i];
      if (!ids.contains(d.vaccineId)) continue;
      if (m.path == '/doses/mark' && d.isOpen) {
        doses[i] = d.copyWith(status: DoseStatus.givenByParent, givenDate: given, pending: true);
      } else if (m.path == '/doses/unmark' && d.status == DoseStatus.givenByParent) {
        doses[i] = d.copyWith(
          status: d.dueDate.isBefore(today()) ? DoseStatus.missed : DoseStatus.due,
          clearGiven: true,
          pending: true,
        );
      }
    }
  }
  return ChildModel(
    id: c.id,
    name: c.name,
    sex: c.sex,
    dobAd: c.dobAd,
    ageDays: c.ageDays,
    guardianName: c.guardianName,
    guardianRelation: c.guardianRelation,
    guardianPhone: c.guardianPhone,
    ward: c.ward,
    healthPost: c.healthPost,
    summary: _summarize(doses),
    doses: doses,
  );
}

/// Same rules as the API's summary, used when the offline overlay changed doses.
Summary _summarize(List<Dose> doses) {
  final t = today();
  final sorted = [...doses]..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
  final open = sorted.where((d) => d.isOpen).toList();
  final next = open.isEmpty ? null : open.first;
  return Summary(
    total: doses.length,
    verified: doses.where((d) => d.status == DoseStatus.verified).length,
    givenByParent: doses.where((d) => d.status == DoseStatus.givenByParent).length,
    done: doses.where((d) => d.isDone).length,
    overdueCount: open.where((d) => d.dueDate.isBefore(t)).length,
    nextDue: next == null
        ? null
        : NextDue(
            visit: next.visit,
            ageLabelEn: next.ageLabelEn,
            ageLabelNe: next.ageLabelNe,
            dueDate: next.dueDate,
            daysUntil: next.dueDate.difference(t).inDays,
            vaccines: [
              for (final d in open.where((d) => d.visit == next.visit))
                VaccineRef(id: d.vaccineId, shortEn: d.shortEn, shortNe: d.shortNe),
            ],
          ),
  );
}

/// The parent's children (P6, P7, P11), from the API or the offline cache.
final childrenProvider = FutureProvider<Cached<List<ChildModel>>>((ref) async {
  ref.watch(dataVersionProvider);
  final pending = ref.watch(syncProvider.select((s) => s.pending));
  final r = await cachedGet(
    ref,
    'children',
    '/children',
    (j) => ((j as Map)['items'] as List).map((e) => ChildModel.fromJson(e as Map<String, dynamic>)).toList(),
  );
  return Cached(r.data.map((c) => applyPending(c, pending)).toList(), stale: r.stale, savedAt: r.savedAt);
});

/// Which child the Home and Schedule tabs show.
class SelectedChild extends Notifier<String?> {
  @override
  String? build() => null;
  void select(String id) => state = id;
}

final selectedChildIdProvider = NotifierProvider<SelectedChild, String?>(SelectedChild.new);

ChildModel? pickChild(List<ChildModel> kids, String? id) {
  if (kids.isEmpty) return null;
  return kids.where((c) => c.id == id).firstOrNull ?? kids.first;
}

/// Marks doses as given (P8). Returns true when saved on the server, false when queued offline.
Future<bool> markDoses(
  WidgetRef ref, {
  required String childId,
  required List<String> vaccineIds,
  required DateTime givenDate,
  String? place,
}) async {
  final res = await ref
      .read(syncProvider.notifier)
      .submit(
        path: '/doses/mark',
        childId: childId,
        body: {'childId': childId, 'vaccineIds': vaccineIds, 'givenDate': isoDate(givenDate), 'place': ?place},
      );
  ref.invalidate(childrenProvider);
  return res != null;
}

Future<bool> unmarkDoses(WidgetRef ref, {required String childId, required List<String> vaccineIds}) async {
  final res = await ref
      .read(syncProvider.notifier)
      .submit(path: '/doses/unmark', childId: childId, body: {'childId': childId, 'vaccineIds': vaccineIds});
  ref.invalidate(childrenProvider);
  return res != null;
}

/// Approved health posts for pickers (P5, P8, P12).
final healthPostsProvider = FutureProvider<Cached<List<HealthPostItem>>>((ref) async {
  return cachedGet(
    ref,
    'health-posts',
    '/health-posts',
    (j) => ((j as Map)['items'] as List).map((e) => HealthPostItem.fromJson(e as Map<String, dynamic>)).toList(),
  );
});
