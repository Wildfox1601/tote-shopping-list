import 'package:material_ui/material_ui.dart';

import 'lists.dart';
import 'style.dart';

/// Each visible group has its own drag targets in the page's scroll view.
Iterable<Widget> itemSlivers(
  BuildContext context,
  ShoppingList list,
  List<Item> items, {
  required Widget Function(Item, int?) row,
  void Function(List<Item>, int, int)? onMove,
}) sync* {
  final grouped = list.grouped && list.groups.isNotEmpty;
  final buckets = <String, List<Item>>{
    if (grouped)
      for (final name in list.groups) name: [],
    '': [],
  };
  for (final item in items) {
    (buckets[grouped ? item.group : ''] ?? buckets['']!).add(item);
  }
  for (final MapEntry(key: group, value: members) in buckets.entries) {
    if (members.isEmpty) continue;
    if (grouped) {
      yield SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(2, 7, 0, 10),
          child: Row(
            children: [
              Icon(Icons.folder_open_rounded, size: 18, color: context.accent),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  group.isEmpty ? 'Ungrouped' : group,
                  style: font(15, 680, context.accent),
                ),
              ),
              const SizedBox(width: 8),
              Text('${members.length}', style: font(14, 540, context.muted)),
            ],
          ),
        ),
      );
    }
    Widget buildItem(BuildContext context, int index) => Padding(
      key: ObjectKey(members[index]),
      padding: const EdgeInsets.only(bottom: 6),
      child: row(members[index], onMove == null ? null : index),
    );
    if (onMove == null) {
      yield SliverList.builder(
        itemCount: members.length,
        itemBuilder: buildItem,
      );
    } else {
      yield SliverReorderableList(
        key: ValueKey((list, group)),
        itemCount: members.length,
        itemBuilder: buildItem,
        onReorderItem: (from, to) => onMove(members, from, to),
        proxyDecorator: (child, index, animation) => Material(
          color: Colors.transparent,
          child: DecoratedBox(
            decoration: BoxDecoration(
              boxShadow: const [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 16,
                  offset: Offset(0, 6),
                ),
              ],
              borderRadius: BorderRadius.circular(16),
            ),
            child: child,
          ),
        ),
      );
    }
  }
}

class DragHandle extends StatelessWidget {
  const DragHandle({super.key, required this.index, required this.name});
  final int index;
  final String name;
  @override
  Widget build(BuildContext context) => ReorderableDragStartListener(
    index: index,
    child: Tooltip(
      message: 'Drag to move $name',
      child: SizedBox.square(
        dimension: 48,
        child: Icon(Icons.drag_indicator_rounded, color: context.muted),
      ),
    ),
  );
}
