import 'package:material_ui/material_ui.dart';

import 'lists.dart';
import 'menus.dart';
import 'sheets.dart';
import 'style.dart';

enum ShortcutAction { create, edit, categories }

class QuickAdd extends StatefulWidget {
  const QuickAdd({
    super.key,
    required this.onAdd,
    this.openSearch = false,
    required this.data,
    required this.change,
  });
  final ValueChanged<Item> onAdd;
  final bool openSearch;
  final Lists data;
  final Change change;
  @override
  State<QuickAdd> createState() => _QuickAddState();
}

class _QuickAddState extends State<QuickAdd> {
  String? filter;
  bool frequent = false;
  late bool searching = widget.openSearch;
  bool editing = false;
  String query = '';
  int limit = 18;
  final input = TextEditingController();
  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  Future<void> edit([Item? item]) async {
    FocusScope.of(context).unfocus();
    final data = widget.data;
    // A repeat purchase may be a custom item without a saved shortcut.
    final suggestion = item != null && !data.shortcuts.contains(item);
    final result = await sheet<ItemEdit>(
      context,
      EditItem(
        item: suggestion ? null : item,
        shortcut: true,
        data: data,
        change: widget.change,
        initialName: suggestion ? item.name : query,
        template: suggestion ? item : null,
        initialCategory: filter,
      ),
    );
    if (!mounted || result == null) return;
    if (result is DeleteItem) {
      if (!await confirmRemoval(
            context,
            item!.name,
            'This only removes the shortcut. Your shopping lists and illustration library stay unchanged.',
          ) ||
          !mounted) {
        return;
      }
      widget.change(() => data.shortcuts.remove(item));
    } else if (result is SaveItem) {
      widget.change(() {
        if (item != null && !suggestion && result.addToFront) {
          data.shortcuts.remove(item);
        }
        if (item != null && !suggestion && !result.addToFront) {
          data.shortcuts[data.shortcuts.indexOf(item)] = result.item;
        } else {
          data.shortcuts.insert(0, result.item);
        }
      });
      setState(() {
        frequent = false;
        if (filter != result.item.category) filter = null;
        if (!result.item.matches(query)) {
          query = '';
          input.clear();
        }
      });
    }
  }

  void menu(ShortcutAction action) {
    switch (action) {
      case ShortcutAction.create:
        edit();
      case ShortcutAction.edit:
        setState(() => editing = true);
      case ShortcutAction.categories:
        sheet(context, ManageLabels(data: widget.data, change: widget.change));
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = widget.data.categories;
    if (!categories.contains(filter)) filter = null;
    final repeats = frequent ? widget.data.frequent() : const <RepeatBuy>[];
    final counts = {for (final record in repeats) record.item: record.count};
    final items = (frequent ? counts.keys : widget.data.shortcuts)
        .where(
          (item) =>
              (filter == null || item.category == filter) &&
              item.matches(query),
        )
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text('Quick add', style: font(21, 740))),
            if (editing)
              TextButton(
                onPressed: () => setState(() => editing = false),
                child: const Text('Done'),
              ),
            IconButton(
              tooltip: searching ? 'Close search' : 'Search Quick add',
              onPressed: () => setState(() {
                searching = !searching;
                frequent = false;
                query = '';
                input.clear();
                filter = null;
                limit = 18;
              }),
              icon: Icon(searching ? Icons.close : Icons.search_rounded),
            ),
            if (!editing)
              ToteMenu<ShortcutAction>(
                tooltip: 'Customize Quick add',
                onSelected: menu,
                icon: Icons.tune_rounded,
                choices: const [
                  MenuChoice(
                    ShortcutAction.create,
                    Icons.add_circle_outline_rounded,
                    'New shortcut',
                  ),
                  MenuChoice(
                    ShortcutAction.edit,
                    Icons.edit_outlined,
                    'Edit shortcuts',
                  ),
                  MenuChoice(
                    ShortcutAction.categories,
                    Icons.category_outlined,
                    'Manage categories',
                    divider: true,
                  ),
                ],
              ),
          ],
        ),
        if (searching) ...[
          TextField(
            controller: input,
            autofocus: true,
            enableIMEPersonalizedLearning: false,
            enableSuggestions: false,
            autocorrect: false,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: 'Search Quick add',
              suffixIcon: query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      icon: const Icon(Icons.clear),
                      onPressed: () => setState(() {
                        input.clear();
                        query = '';
                      }),
                    ),
            ),
            onChanged: (s) => setState(() {
              query = s.trim();
              limit = 18;
            }),
          ),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 3),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              chip(
                context,
                'All',
                !frequent && filter == null,
                () => setState(() {
                  frequent = false;
                  filter = null;
                  limit = 18;
                }),
              ),
              chip(
                context,
                'Frequent',
                frequent,
                () => setState(() {
                  frequent = true;
                  filter = null;
                  limit = 18;
                }),
              ),
              for (final c in categories)
                chip(
                  context,
                  c,
                  !frequent && filter == c,
                  () => setState(() {
                    frequent = false;
                    filter = c;
                    limit = 18;
                  }),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (items.isEmpty)
          Center(
            child: Column(
              children: [
                Text(
                  frequent && query.isEmpty
                      ? 'Items appear here after two purchases.'
                      : query.isEmpty
                      ? 'No shortcuts here yet'
                      : 'No matching shortcuts',
                  style: font(15, 550, context.muted),
                ),
                if (!frequent)
                  TextButton.icon(
                    onPressed: edit,
                    icon: const Icon(Icons.add),
                    label: const Text('New shortcut'),
                  ),
              ],
            ),
          ),
        LayoutBuilder(
          builder: (context, bounds) {
            final columns = bounds.maxWidth >= 450
                ? 4
                : bounds.maxWidth < 300 ||
                      MediaQuery.textScalerOf(context).scale(14) > 18
                ? 2
                : 3;
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final item in items.take(limit))
                  SizedBox(
                    width: (bounds.maxWidth - 10 * (columns - 1)) / columns,
                    child: tile(item, counts[item]),
                  ),
              ],
            );
          },
        ),
        if (items.length > limit)
          Center(
            child: Padding(
              padding: const EdgeInsets.only(top: 10),
              child: TextButton.icon(
                onPressed: () => setState(() => limit += 24),
                icon: const Icon(Icons.expand_more),
                label: Text('Show more (${items.length - limit})'),
              ),
            ),
          ),
      ],
    );
  }

  Widget tile(Item shortcut, int? count) {
    final list = widget.data.current;
    final item = list.matching(shortcut.copy()..group = list.target);
    final selected = item != null && !item.bought;
    return Material(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(19),
        side: BorderSide(color: selected ? context.accent : context.line),
      ),
      color: selected ? context.mint : context.card,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => editing ? edit(shortcut) : widget.onAdd(shortcut),
        onLongPress: () => edit(shortcut),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 17, 4, 13),
              child: Column(
                children: [
                  productArt(shortcut.art, 59),
                  const SizedBox(height: 6),
                  SizedBox(
                    height: MediaQuery.textScalerOf(context).scale(14) * 2.5,
                    child: Center(
                      child: Text(
                        shortcut.name,
                        style: font(14, 620),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                  if (count != null)
                    Text(
                      '$count purchases',
                      style: font(12, 530, context.muted),
                      textAlign: TextAlign.center,
                    ),
                ],
              ),
            ),
            Positioned(
              top: 7,
              right: 7,
              child: Container(
                constraints: BoxConstraints(
                  minHeight: 23,
                  minWidth: 23,
                  maxWidth: selected && !editing ? 86 : 23,
                ),
                padding: const EdgeInsets.symmetric(horizontal: 3),
                decoration: BoxDecoration(
                  color: selected || editing ? context.accent : context.mint,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: editing
                    ? Icon(Icons.edit_rounded, color: context.card, size: 14)
                    : selected
                    ? FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          item.unit == 'pcs'
                              ? amountText(item.quantity)
                              : item.amount,
                          style: font(12, 650, context.card),
                        ),
                      )
                    : Icon(Icons.add_rounded, color: context.accent, size: 17),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
