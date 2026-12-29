import 'package:material_ui/material_ui.dart';

import 'backup.dart';
import 'catalog.dart';
import 'history.dart';
import 'lists.dart';
import 'menus.dart';
import 'rows.dart';
import 'sheets.dart';
import 'shortcuts.dart';
import 'style.dart';
import 'templates.dart';

enum Action {
  templates,
  rename,
  reset,
  clear,
  delete,
  settings,
  groups,
  search,
  history,
}

class ShoppingScreen extends StatefulWidget {
  const ShoppingScreen({
    super.key,
    required this.lists,
    required this.store,
    required this.applyTheme,
  });
  final ValueChanged<String> applyTheme;
  final Lists lists;
  final ListStore store;
  @override
  State<ShoppingScreen> createState() => _ShoppingScreenState();
}

class _ShoppingScreenState extends State<ShoppingScreen> {
  final entry = TextEditingController();
  final focus = FocusNode();
  GlobalKey shortcuts = GlobalKey();
  final scroll = ScrollController();
  bool showBought = true;
  bool failed = false;
  Lists get lists => widget.lists;
  ShoppingList get list => lists.current;
  bool get empty => list.items.isEmpty;

  @override
  void dispose() {
    entry.dispose();
    focus.dispose();
    scroll.dispose();
    super.dispose();
  }

  Future<void> save() async {
    try {
      await widget.store.save(lists);
      if (mounted && failed) setState(() => failed = false);
    } catch (_) {
      if (mounted) setState(() => failed = true);
    }
  }

  void change(VoidCallback update) {
    setState(update);
    save();
  }

  void notify(String text, VoidCallback undo) {
    ScaffoldMessenger.of(context)
      ..removeCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          persist: false,
          duration: const Duration(seconds: 6),
          action: SnackBarAction(label: 'Undo', onPressed: () => change(undo)),
        ),
      );
  }

  void submit() {
    if (entry.text.trim().isEmpty) {
      focus.requestFocus();
      return;
    }
    change(
      () => list.add(
        entry.text,
        shortcuts: lists.shortcuts,
        categories: lists.categories,
      ),
    );
    entry.clear();
    if (scroll.position.viewportDimension > 260) scroll.jumpTo(0);
  }

  // Keep the shortcuts under the shopper’s finger when a new row appears.
  void quickAdd(Item shortcut) {
    double? top() {
      final box = shortcuts.currentContext?.findRenderObject() as RenderBox?;
      return box?.localToGlobal(Offset.zero).dy;
    }

    final before = top();
    change(() => list.addItem(shortcut.copy()..group = list.target));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || before == null || !scroll.hasClients) return;
      final delta = (top() ?? before) - before;
      if (delta > 0) {
        scroll.jumpTo(
          (scroll.offset + delta).clamp(0, scroll.position.maxScrollExtent),
        );
      }
    });
  }

  void removeItems({Item? item, bool boughtOnly = false}) {
    final owner = list;
    final removed = <int, Item>{};
    for (final (i, it) in owner.items.indexed) {
      if (item != null ? it == item : !boughtOnly || it.bought) removed[i] = it;
    }
    change(() => owner.items.removeWhere(removed.containsValue));
    notify(item == null ? 'Items cleared' : 'Item removed', () {
      for (final pair in removed.entries) {
        if (!owner.groups.contains(pair.value.group)) pair.value.group = '';
        if (!lists.categories.contains(pair.value.category)) {
          pair.value.category = other;
        }
        final existing = owner.matching(pair.value);
        if (existing == null) {
          owner.items.insert(pair.key.clamp(0, owner.items.length), pair.value);
        } else {
          existing.merge(pair.value);
        }
      }
    });
  }

  Future<void> edit([Item? item]) async {
    focus.unfocus();
    final result = await sheet<ItemEdit>(
      context,
      EditItem(
        item: item,
        data: lists,
        change: change,
        initialName: entry.text,
      ),
    );
    if (result == null || !mounted) return;
    if (result is DeleteItem && item != null) {
      removeItems(item: item);
      return;
    }
    if (result is SaveItem) {
      change(() {
        lists.saveItem(
          result.item,
          replacing: item,
          saveShortcut: result.addToFront,
        );
        if (item == null) entry.clear();
      });
    }
  }

  void switchList(int index) {
    focus.unfocus();
    entry.clear();
    scroll.jumpTo(0);
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    change(() {
      lists.active = index;
      showBought = true;
    });
  }

  Future<void> chooseList() async {
    focus.unfocus();
    final index = await sheet<int>(context, ListPicker(lists: lists));
    if (index == null || !mounted) return;
    if (index == -2) return action(Action.templates);
    if (index >= 0) {
      if (index != lists.active) switchList(index);
      return;
    }
    final name = await sheet<String>(context, ListName(lists: lists));
    if (name != null && mounted) {
      lists.all.add(ShoppingList(name));
      switchList(lists.all.length - 1);
    }
  }

  Future<void> openBackup() async {
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    final restored = await Navigator.push<Lists>(
      context,
      MaterialPageRoute(
        builder: (_) => BackupPage(data: lists, store: widget.store),
      ),
    );
    if (!mounted || restored == null) return;
    setState(() {
      lists.replaceWith(restored);
      entry.clear();
      scroll.jumpTo(0);
      shortcuts = GlobalKey();
      showBought = true;
      failed = false;
    });
    widget.applyTheme(lists.theme);
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Backup restored')));
  }

  Future<void> action(Action action) async {
    focus.unfocus();
    final count = list.items.length;
    final contents = '$count ${count == 1 ? 'item' : 'items'}';
    switch (action) {
      case Action.templates:
        ScaffoldMessenger.of(context).removeCurrentSnackBar();
        final created = await Navigator.push<ShoppingList>(
          context,
          MaterialPageRoute(
            builder: (_) => TemplatesPage(data: lists, change: change),
          ),
        );
        if (created != null && mounted) {
          lists.all.add(created);
          switchList(lists.all.length - 1);
        }
      case Action.history:
        ScaffoldMessenger.of(context).removeCurrentSnackBar();
        await Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => HistoryPage(
              data: lists,
              onClear: () => change(lists.clearHistory),
            ),
          ),
        );
      case Action.groups:
        await sheet(
          context,
          ManageLabels(data: lists, change: change, groups: true),
        );
      case Action.settings:
        await sheet(
          context,
          Settings(
            data: lists,
            change: change,
            applyTheme: widget.applyTheme,
            openBackup: openBackup,
          ),
        );
      case Action.search:
        await Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (ctx) => StatefulBuilder(
              builder: (ctx, refresh) {
                void update(VoidCallback apply) {
                  change(apply);
                  refresh(() {});
                }

                return Scaffold(
                  appBar: AppBar(title: Text(list.name, style: font(21, 730))),
                  body: SafeArea(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(18, 0, 18, 32),
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      child: QuickAdd(
                        data: lists,
                        change: update,
                        openSearch: true,
                        onAdd: (s) => update(
                          () => list.addItem(s.copy()..group = list.target),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        );
      case Action.rename:
        final name = await sheet<String>(
          context,
          ListName(lists: lists, rename: true),
        );
        if (name != null && mounted) change(() => list.name = name);
      case Action.reset:
        final checked = list.items.where((i) => i.bought).toList();
        // Reset starts a new trip. Only an individual uncheck retracts a purchase.
        final links = {for (final item in checked) item: item.purchaseId};
        void check(bool value) {
          for (final item in checked) {
            if (value && item.purchaseId != null) continue;
            item.bought = value;
            item.purchaseId = value ? links[item] : null;
          }
        }
        change(() => check(false));
        notify('All items unchecked', () => check(true));
      case Action.clear:
        if (await confirmDestructiveAction(
              context,
              'Clear list',
              'Remove $contents from “${list.name}”? The list, groups, templates and purchase history will stay.',
            ) &&
            mounted) {
          removeItems();
        }
      case Action.delete:
        if (!await confirmDestructiveAction(
              context,
              'Delete list',
              'Delete “${list.name}” with its $contents and groups? Templates and purchase history will stay.',
            ) ||
            !mounted) {
          return;
        }
        final old = list;
        final index = lists.active;
        lists.all.removeAt(index);
        switchList(0);
        notify('List deleted', () {
          lists.all.insert(index, old);
          lists.active = index;
          entry.clear();
          scroll.jumpTo(0);
        });
    }
  }

  Widget header() => Padding(
    padding: const EdgeInsets.fromLTRB(20, 8, 8, 10),
    child: Row(
      children: [
        Image.asset('assets/logo.png', width: 35, excludeFromSemantics: true),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            'Tote',
            style: font(27, 820, context.accent),
            maxLines: 1,
            overflow: TextOverflow.fade,
          ),
        ),
        OutlinedButton(
          onPressed: chooseList,
          style: OutlinedButton.styleFrom(
            foregroundColor: context.text,
            backgroundColor: context.card,
            side: BorderSide(color: context.line),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            minimumSize: const Size(0, 39),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.list_alt_rounded, size: 18),
              const SizedBox(width: 7),
              Text('My lists', style: font(14, 640)),
              const SizedBox(width: 5),
              const Icon(Icons.keyboard_arrow_down_rounded, size: 18),
            ],
          ),
        ),
        ToteMenu<Action>(
          tooltip: 'List options',
          icon: Icons.more_horiz_rounded,
          onSelected: action,
          choices: [
            const MenuChoice(
              Action.search,
              Icons.search_rounded,
              'Search Quick add',
            ),
            const MenuChoice(
              Action.templates,
              Icons.copy_all_rounded,
              'Templates',
            ),
            const MenuChoice(
              Action.history,
              Icons.history_rounded,
              'Purchase history',
            ),
            const MenuChoice(
              Action.groups,
              Icons.folder_open_rounded,
              'Manage groups',
              divider: true,
            ),
            const MenuChoice(Action.rename, Icons.edit_outlined, 'Rename list'),
            if (list.done > 0)
              const MenuChoice(
                Action.reset,
                Icons.restart_alt_rounded,
                'Uncheck all',
              ),
            const MenuChoice(
              Action.settings,
              Icons.settings_outlined,
              'Settings',
            ),
            if (!empty)
              const MenuChoice(
                Action.clear,
                Icons.delete_sweep_outlined,
                'Clear list',
                danger: true,
                divider: true,
              ),
            if (lists.all.length > 1)
              MenuChoice(
                Action.delete,
                Icons.delete_outline_rounded,
                'Delete list',
                danger: true,
                divider: empty,
              ),
          ],
        ),
      ],
    ),
  );

  Widget banner() => DecoratedBox(
    decoration: BoxDecoration(
      color: context.dark ? const Color(0xff493f28) : const Color(0xffffedbb),
      borderRadius: BorderRadius.circular(24),
    ),
    child: Stack(
      alignment: Alignment.centerLeft,
      children: [
        Positioned.fill(
          child: Align(
            alignment: Alignment.centerRight,
            child: FractionallySizedBox(
              widthFactor: .465,
              child: Padding(
                padding: const EdgeInsets.only(right: 6, top: 6, bottom: 6),
                child: Image.asset(
                  'assets/bag.png',
                  excludeFromSemantics: true,
                ),
              ),
            ),
          ),
        ),
        FractionallySizedBox(
          widthFactor: .57,
          child: Container(
            alignment: Alignment.centerLeft,
            constraints: const BoxConstraints(minHeight: 154),
            padding: const EdgeInsets.fromLTRB(20, 17, 0, 17),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    list.name,
                    style: font(
                      31,
                      770,
                    ).copyWith(height: 1.04, letterSpacing: -1.15),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  empty
                      ? 'No items yet'
                      : list.done == list.items.length
                      ? 'All done!'
                      : '${list.done} of ${list.items.length} bought',
                  style: font(
                    14,
                    550,
                    context.dark
                        ? const Color(0xffffe7aa)
                        : const Color(0xff5d583c),
                  ),
                ),
                if (!empty) ...[
                  const SizedBox(height: 9),
                  FractionallySizedBox(
                    widthFactor: .87,
                    child: LinearProgressIndicator(
                      value: list.done / list.items.length,
                      borderRadius: BorderRadius.circular(8),
                      minHeight: 7,
                      color: context.accent,
                      backgroundColor: context.dark
                          ? const Color(0xff756642)
                          : const Color(0xffebd79d),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    ),
  );

  Widget input() => Container(
    decoration: BoxDecoration(
      color: context.card,
      borderRadius: BorderRadius.circular(19),
      border: Border.all(color: context.line),
      boxShadow: const [
        BoxShadow(
          color: Color(0x090f3925),
          blurRadius: 10,
          offset: Offset(0, 3),
        ),
      ],
    ),
    padding: const EdgeInsets.fromLTRB(15, 6, 6, 6),
    child: Row(
      children: [
        Icon(Icons.shopping_cart_outlined, color: context.muted, size: 22),
        const SizedBox(width: 10),
        Expanded(
          child: TextField(
            focusNode: focus,
            controller: entry,
            onSubmitted: (_) => submit(),
            onEditingComplete: () {},
            textInputAction: TextInputAction.done,
            textCapitalization: TextCapitalization.sentences,
            onTapOutside: (_) => focus.unfocus(),
            maxLength: 100,
            style: font(16, 500),
            autocorrect: false,
            enableSuggestions: false,
            enableIMEPersonalizedLearning: false,
            decoration:
                InputDecoration.collapsed(
                  hintText: 'Add an item…',
                  hintStyle: font(16, 460, context.muted),
                ).copyWith(
                  counterText: '',
                  filled: false,
                  enabledBorder: InputBorder.none,
                ),
          ),
        ),
        IconButton(
          tooltip: 'Add with details',
          onPressed: edit,
          icon: Icon(Icons.edit_note_rounded, color: context.muted, size: 24),
        ),
        TextFieldTapRegion(
          child: IconButton.filled(
            onPressed: submit,
            tooltip: 'Add item',
            style: IconButton.styleFrom(
              backgroundColor: green,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              fixedSize: const Size.square(48),
            ),
            icon: const Icon(Icons.add_rounded, color: Colors.white, size: 28),
          ),
        ),
      ],
    ),
  );

  Widget itemRow(Item item, int? index) => Material(
    color: context.card,
    borderRadius: BorderRadius.circular(16),
    clipBehavior: Clip.antiAlias,
    child: Row(
      children: [
        IconButton(
          onPressed: () => change(() => lists.toggle(item)),
          tooltip: item.bought ? 'Uncheck ${item.name}' : 'Buy ${item.name}',
          icon: Icon(
            item.bought
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            color: item.bought ? context.accent : const Color(0xffaebcb4),
            size: 26,
          ),
        ),
        Expanded(
          child: InkWell(
            onTap: () => edit(item),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 13),
              child: Row(
                children: [
                  productArt(item.art, 36),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          style:
                              font(
                                16,
                                650,
                                item.bought ? context.muted : context.text,
                              ).copyWith(
                                decoration: item.bought
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                        ),
                        if (item.note.isNotEmpty ||
                            item.category != other ||
                            (!list.grouped && item.group.isNotEmpty))
                          Text(
                            [
                              if (!list.grouped && item.group.isNotEmpty)
                                item.group,
                              if (item.note.isNotEmpty)
                                item.note
                              else if (item.category != other)
                                item.category,
                            ].join(' · '),
                            style: font(13, 450, context.muted),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (index == null &&
            !item.bought &&
            item.unit == 'pcs' &&
            item.quantity == item.quantity.toInt() &&
            item.quantity < 100 &&
            MediaQuery.sizeOf(context).width >= 360 &&
            MediaQuery.textScalerOf(context).scale(16) < 21)
          StepperButtons(
            value: item.quantity,
            onChange: (q) => change(() => item.quantity = q),
          )
        else
          TextButton(
            onPressed: () => edit(item),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 83),
              child: Text(
                item.unit == 'pcs'
                    ? '×${amountText(item.quantity)}'
                    : item.amount,
                textAlign: TextAlign.center,
                style: font(14, 670, context.accent),
              ),
            ),
          ),
        if (index != null) DragHandle(index: index, name: item.name),
      ],
    ),
  );

  Widget destination() => Row(
    children: [
      Expanded(
        child: PopupMenuButton<String>(
          tooltip: 'Choose group for new items',
          onSelected: (group) => change(() => list.target = group),
          itemBuilder: (_) => [
            for (final name in ['', ...list.groups])
              PopupMenuItem(
                value: name,
                child: Text(name.isEmpty ? 'Ungrouped' : name),
              ),
          ],
          child: Row(
            children: [
              Icon(Icons.folder_open_outlined, size: 18, color: context.accent),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  'Add to ${list.target.isEmpty ? 'Ungrouped' : list.target}',
                  style: font(14, 600, context.accent),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Icon(Icons.expand_more, color: context.accent, size: 19),
            ],
          ),
        ),
      ),
      TextButton(
        onPressed: () => action(Action.groups),
        child: const Text('Groups'),
      ),
    ],
  );

  Widget section(String title, int count, Widget action) => Row(
    children: [
      Expanded(
        child: Text.rich(
          TextSpan(
            text: title,
            children: [
              TextSpan(text: '  $count', style: font(16, 550, context.muted)),
            ],
          ),
          style: font(20, 720),
        ),
      ),
      action,
    ],
  );

  @override
  Widget build(BuildContext context) {
    final todo = list
        .ordered(lists.categories)
        .where((i) => !i.bought)
        .toList();
    final bought = list.items.where((i) => i.bought).toList();
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 580),
            child: Column(
              children: [
                header(),
                if (failed)
                  Row(
                    children: [
                      const Expanded(child: Text('Changes couldn’t be saved.')),
                      TextButton(onPressed: save, child: const Text('Retry')),
                    ],
                  ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: CustomScrollView(
                      controller: scroll,
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      slivers: [
                        SliverToBoxAdapter(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const SizedBox(height: 2),
                              banner(),
                              const SizedBox(height: 16),
                              input(),
                              if (list.groups.isNotEmpty)
                                destination()
                              else
                                const SizedBox(height: 14),
                              if (todo.isNotEmpty)
                                section(
                                  'To buy',
                                  todo.length,
                                  SortMenu(
                                    order: list.order,
                                    select: (o) => change(() => list.order = o),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        ...itemSlivers(
                          context,
                          list,
                          todo,
                          row: itemRow,
                          onMove: list.order == Order.manual
                              ? (items, from, to) => change(
                                  () => list.arrange(
                                    items,
                                    from,
                                    to,
                                    lists.categories,
                                  ),
                                )
                              : null,
                        ),
                        if (bought.isNotEmpty) ...[
                          SliverToBoxAdapter(
                            child: section(
                              'Bought',
                              bought.length,
                              Row(
                                children: [
                                  if (MediaQuery.textScalerOf(context)
                                              .scale(16) >
                                          20 ||
                                      MediaQuery.sizeOf(context).width < 350)
                                    IconButton(
                                      tooltip: 'Clear bought',
                                      onPressed: () =>
                                          removeItems(boughtOnly: true),
                                      icon: const Icon(
                                        Icons.delete_sweep_outlined,
                                      ),
                                    )
                                  else
                                    TextButton(
                                      onPressed: () =>
                                          removeItems(boughtOnly: true),
                                      child: const Text('Clear bought'),
                                    ),
                                  IconButton(
                                    onPressed: () => setState(
                                      () => showBought = !showBought,
                                    ),
                                    tooltip: showBought
                                        ? 'Hide bought'
                                        : 'Show bought',
                                    icon: Icon(
                                      showBought
                                          ? Icons.expand_less_rounded
                                          : Icons.expand_more_rounded,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (showBought)
                            ...itemSlivers(context, list, bought, row: itemRow),
                        ],
                        SliverToBoxAdapter(
                          child: QuickAdd(
                            key: shortcuts,
                            onAdd: quickAdd,
                            data: lists,
                            change: change,
                          ),
                        ),
                        const SliverToBoxAdapter(child: SizedBox(height: 24)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
