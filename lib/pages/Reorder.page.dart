import 'package:flutter/material.dart';

import 'Base.page.dart';
import '../utils/Tour.utils.dart';
import '../utils/Glass.utils.dart';
import '../utils/Shared.utils.dart';
import '../utils/Vm.utils.dart';

class ReorderPage extends BaseStatefulPage {
  const ReorderPage({super.key, required super.vm});

  @override
  State<ReorderPage> createState() => _ReorderPageState();
}

class _ReorderPageState extends BasePageState<ReorderPage> {
  @override
  String get pageName => 'account';

  late List<Item> rows = widget.vm.reorderBase;

  void move(int from, int to) {
    setState(() {
      final x = rows.removeAt(from);
      rows.insert(to > from ? to - 1 : to, x);
      final vm = widget.vm;
      rows = [
        ...rows.where(vm.isPinned),
        ...rows.where((i) => !vm.isPinned(i)),
      ];
    });
    widget.vm.saveOrder([for (final i in rows) i.id]);
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.vm;
    final l = vm.l;
    return Tour.scope(
      5,
      (tc) => GPage(
        title: l.t('reorder_t'),
        backLabel: l.t('back'),
        children: [
          hintText(context, l.t('reorder_s')),
          const SizedBox(height: 12),
          Tour.step(
            Tour.reorderList,
            l.page('tour'),
            'tour_reorder',
            ReorderableListView(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              onReorder: move,
              children: [
                for (final i in rows)
                  ListTile(
                    key: ValueKey(i.id),
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      vm.isPinned(i) ? Icons.star : Icons.drag_handle,
                      color: vm.isPinned(i) ? Colors.amber : null,
                    ),
                    title: Text(
                      i.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: i.subtitle.isEmpty
                        ? null
                        : Text(
                            i.subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
