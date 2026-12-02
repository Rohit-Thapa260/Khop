import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n_ext.dart';
import '../../core/providers.dart';
import '../../core/theme/colors.dart';
import '../../core/theme/typography.dart';
import '../../models/models.dart';
import '../../widgets/form.dart';
import '../../widgets/k_icon.dart';
import '../../widgets/layout.dart';
import '../../widgets/states.dart';

typedef PostQuery = ({String? district, String municipality, String q});

/// Approved health posts only (public list), filtered on the server.
final approvedPostsProvider = FutureProvider.autoDispose
    .family<({List<HealthPostRef> items, List<String> districts}), PostQuery>((ref, q) async {
      final r = await ref
          .read(apiProvider)
          .get<Map<String, dynamic>>(
            '/health-posts',
            query: {
              'status': 'approved',
              if (q.district != null) 'district': q.district,
              if (q.municipality.trim().isNotEmpty) 'municipality': q.municipality.trim(),
              if (q.q.trim().isNotEmpty) 'q': q.q.trim(),
            },
          );
      return (
        items: (r['items'] as List).map((e) => HealthPostRef.fromJson(e as Map<String, dynamic>)).toList(),
        districts: ((r['districts'] as List?) ?? const []).cast<String>(),
      );
    });

/// Searchable list of approved health posts with district and municipality filters (registration step 3).
class HealthPostPicker extends ConsumerStatefulWidget {
  const HealthPostPicker({super.key, required this.selected, required this.onSelected});
  final HealthPostRef? selected;
  final ValueChanged<HealthPostRef> onSelected;

  @override
  ConsumerState<HealthPostPicker> createState() => _HealthPostPickerState();
}

class _HealthPostPickerState extends ConsumerState<HealthPostPicker> {
  final _search = TextEditingController();
  final _municipality = TextEditingController();
  String? _district;
  PostQuery _query = (district: null, municipality: '', q: '');
  List<String> _districts = const [];
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    _municipality.dispose();
    super.dispose();
  }

  void _changed() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) setState(() => _query = (district: _district, municipality: _municipality.text, q: _search.text));
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final async = ref.watch(approvedPostsProvider(_query));
    final data = async.value;
    if (data != null && _query.district == null && data.districts.isNotEmpty) _districts = data.districts;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KTextField(
          label: l.searchHealthPosts,
          controller: _search,
          hint: l.searchHealthPostsHint,
          prefix: const Padding(
            padding: EdgeInsets.all(12),
            child: KIcon(KIcons.search, size: 20, color: KColors.textMuted),
          ),
          onChanged: (_) => _changed(),
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: KDropdown<String?>(
                label: l.district,
                value: _district,
                hint: l.allDistricts,
                items: [(null, l.allDistricts), for (final d in _districts) (d, d)],
                onChanged: (v) {
                  _district = v;
                  setState(() => _query = (district: v, municipality: _municipality.text, q: _search.text));
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: KTextField(
                label: l.municipality,
                controller: _municipality,
                hint: l.municipalityHint,
                onChanged: (_) => _changed(),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...async.when(
          loading: () => [const SkeletonList(count: 3, height: 64)],
          error: (e, _) => [ErrorView(error: e, onRetry: () => ref.invalidate(approvedPostsProvider(_query)))],
          data: (d) => d.items.isEmpty
              ? [EmptyView(icon: KIcons.mapPin, title: l.noHealthPostsFound, message: l.noHealthPostsFoundDesc)]
              : [
                  for (final p in d.items) ...[
                    _PostTile(post: p, selected: widget.selected?.id == p.id, onTap: () => widget.onSelected(p)),
                    const SizedBox(height: 8),
                  ],
                ],
        ),
      ],
    );
  }
}

class _PostTile extends StatelessWidget {
  const _PostTile({required this.post, required this.selected, required this.onTap});
  final HealthPostRef post;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final place = [
      if (post.ward != null) l.ward(context.fmt.n(post.ward!)),
      ?post.municipality,
      ?post.district,
    ].join(', ');
    return Semantics(
      selected: selected,
      button: true,
      child: KCard(
        onTap: onTap,
        borderColor: selected ? KColors.green700 : KColors.border,
        borderWidth: selected ? 2 : 1,
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(post.localName(context.lang), style: KText.bodyLargeBold),
                  Text(place, style: KText.caption),
                ],
              ),
            ),
            if (selected) const KIcon(KIcons.check, size: 22, color: KColors.green700),
          ],
        ),
      ),
    );
  }
}
