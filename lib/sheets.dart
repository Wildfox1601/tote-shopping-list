import 'package:material_ui/material_ui.dart';

import "catalog.dart";
import "lists.dart";
import 'style.dart';

Future<T?> sheet<T>(BuildContext context, Widget child) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          22,
          0,
          22,
          24 +
              MediaQuery.viewInsetsOf(context).bottom +
              MediaQuery.viewPaddingOf(context).bottom,
        ),
        child: child,
      ),
    );

class ListPicker extends StatelessWidget {
  const ListPicker({super.key, required this.lists});
  final Lists lists;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('My lists', style: font(24, 750)),
      const SizedBox(height: 16),
      for (final (i, list) in lists.all.indexed)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(Icons.list_alt_rounded, color: context.accent),
          title: Text(list.name, style: font(17, 600)),
          subtitle: Text('${list.items.length - list.done} to buy'),
          trailing: lists.active == i
              ? Icon(Icons.check_rounded, color: context.accent)
              : null,
          onTap: () => Navigator.pop(context, i),
        ),
      const SizedBox(height: 16),
      FilledButton.icon(
        onPressed: () => Navigator.pop(context, -1),
        icon: const Icon(Icons.add),
        label: const Text('New list'),
      ),
      const SizedBox(height: 8),
      TextButton.icon(
        onPressed: () => Navigator.pop(context, -2),
        icon: const Icon(Icons.copy_all_rounded),
        label: const Text('Templates'),
      ),
    ],
  );
}

class ListName extends StatefulWidget {
  const ListName({
    super.key,
    required this.lists,
    this.rename = false,
    this.suggestion = '',
  });
  final Lists lists;
  final bool rename;
  final String suggestion;
  @override
  State<ListName> createState() => _ListNameState();
}

class _ListNameState extends State<ListName> {
  late String name = widget.rename
      ? widget.lists.current.name
      : widget.suggestion;
  String? error;
  void submit() {
    if (name.trim().isEmpty) {
      setState(() => error = 'Enter a list name');
    } else if (widget.lists.all.any(
      (l) =>
          keyFor(l.name) == keyFor(name) &&
          (!widget.rename || l != widget.lists.current),
    )) {
      setState(() => error = 'You already have a list with this name');
    } else {
      Navigator.pop(context, name.trim());
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(widget.rename ? 'Rename list' : 'New list', style: font(24, 750)),
      const SizedBox(height: 20),
      TextFormField(
        initialValue: name,
        onChanged: (s) => name = s,
        onFieldSubmitted: (_) => submit(),
        autofocus: true,
        maxLength: 40,
        textCapitalization: TextCapitalization.sentences,
        autocorrect: false,
        enableSuggestions: false,
        enableIMEPersonalizedLearning: false,
        decoration: InputDecoration(labelText: 'List name', errorText: error),
      ),
      const SizedBox(height: 8),
      FilledButton(
        onPressed: submit,
        child: Text(widget.rename ? 'Save' : 'Create list'),
      ),
    ],
  );
}

sealed class ItemEdit {}

class SaveItem extends ItemEdit {
  SaveItem(this.item, {this.addToFront = false});
  final bool addToFront;
  final Item item;
}

class DeleteItem extends ItemEdit {}

typedef Change = void Function(VoidCallback update);

Future<String?> askName(
  BuildContext context,
  String kind,
  List<String> values, {
  String? old,
}) async {
  var input = old ?? '';
  String? error;
  return sheet<String>(
    context,
    StatefulBuilder(
      builder: (context, refresh) {
        void submit() {
          final key = keyFor(input);
          if (key.isEmpty || values.any((x) => x != old && keyFor(x) == key)) {
            refresh(
              () => error = key.isEmpty
                  ? 'Enter a name'
                  : 'Choose a different name',
            );
          } else {
            Navigator.pop(context, input.trim());
          }
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${old == null ? 'New' : 'Rename'} $kind',
              style: font(24, 750),
            ),
            const SizedBox(height: 20),
            TextFormField(
              initialValue: input,
              onChanged: (s) => input = s,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              maxLength: 32,
              onFieldSubmitted: (_) => submit(),
              enableIMEPersonalizedLearning: false,
              enableSuggestions: false,
              autocorrect: false,
              decoration: InputDecoration(
                labelText: kind == 'group' ? 'Group name' : 'Category name',
                errorText: error,
              ),
            ),
            const SizedBox(height: 8),
            FilledButton(onPressed: submit, child: const Text('Save')),
          ],
        );
      },
    ),
  );
}

Future<bool> confirmRemoval(
  BuildContext context,
  String name,
  String description,
) async {
  return await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Remove $name?'),
          content: Text(description),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text('Remove', style: TextStyle(color: context.danger)),
            ),
          ],
        ),
      ) ??
      false;
}

class ManageLabels extends StatefulWidget {
  const ManageLabels({
    super.key,
    required this.data,
    required this.change,
    this.groups = false,
  });
  final Lists data;
  final Change change;
  final bool groups;
  @override
  State<ManageLabels> createState() => _ManageLabelsState();
}

class _ManageLabelsState extends State<ManageLabels> {
  ShoppingList get list => widget.data.current;
  bool get groups => widget.groups;
  String get kind => groups ? 'group' : 'category';
  List<String> get values => groups ? list.groups : widget.data.categories;
  void update(VoidCallback apply) {
    widget.change(apply);
    setState(() {});
  }

  Future<void> edit({String? old, bool remove = false}) async {
    String? next;
    if (remove) {
      if (!await confirmRemoval(
        context,
        old!,
        groups
            ? 'Items will stay on this list under Ungrouped.'
            : 'Shortcuts and list items will move to Other.',
      )) {
        return;
      }
      next = groups ? '' : other;
    } else {
      next = await askName(context, kind, [
        ...values,
        groups ? 'Ungrouped' : 'All',
      ], old: old);
    }
    if (next == null || !mounted) return;
    update(() {
      if (old == null) {
        if (groups) {
          list.groups.add(next!);
          list.grouped = true;
          list.target = next;
        } else {
          values.insert(values.length - 1, next!);
        }
      } else if (groups) {
        list.updateGroup(old, next!);
      } else {
        widget.data.updateCategory(old, next!);
      }
    });
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        groups ? 'List groups' : 'Quick add categories',
        style: font(23, 750),
      ),
      const SizedBox(height: 8),
      Text(
        groups
            ? 'Group by shop, errand or any name. Tap an item on your list to move it.'
            : 'Categories are shared across all lists and shortcuts.',
        style: font(14, 450, context.muted),
      ),
      const SizedBox(height: 16),
      FilledButton.icon(
        onPressed: edit,
        icon: const Icon(Icons.add),
        label: Text('New $kind'),
      ),
      if (groups && values.isNotEmpty)
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: list.grouped,
          title: const Text('Show group headings'),
          onChanged: (on) => update(() => list.grouped = on),
        ),
      for (final value in values)
        if (groups || value != other)
          Row(
            children: [
              Expanded(child: Text(value, style: font(16, 570))),
              IconButton(
                tooltip: 'Rename $value',
                onPressed: () => edit(old: value),
                icon: const Icon(Icons.edit_outlined, size: 20),
              ),
              IconButton(
                tooltip: 'Remove $value',
                onPressed: () => edit(old: value, remove: true),
                icon: const Icon(Icons.delete_outline_rounded, size: 21),
              ),
            ],
          ),
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Done'),
      ),
    ],
  );
}

class Settings extends StatefulWidget {
  const Settings({
    super.key,
    required this.data,
    required this.change,
    required this.applyTheme,
    required this.openBackup,
  });
  final Lists data;
  final Change change;
  final ValueChanged<String> applyTheme;
  final VoidCallback openBackup;
  @override
  State<Settings> createState() => _SettingsState();
}

class _SettingsState extends State<Settings> {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('Settings', style: font(24, 750)),
      const SizedBox(height: 22),
      Text('Appearance', style: font(16, 650)),
      const SizedBox(height: 12),
      SegmentedButton<String>(
        showSelectedIcon: false,
        segments: const [
          ButtonSegment(value: 'light', label: Text('Light')),
          ButtonSegment(value: 'dark', label: Text('Dark')),
          ButtonSegment(value: 'system', label: Text('System')),
        ],
        selected: {widget.data.theme},
        onSelectionChanged: (choice) {
          widget.change(() => widget.data.theme = choice.first);
          widget.applyTheme(choice.first);
          setState(() {});
        },
      ),
      const SizedBox(height: 18),
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.category_outlined),
        title: const Text('Quick add categories'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => sheet(
          context,
          ManageLabels(data: widget.data, change: widget.change),
        ),
      ),
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.save_alt_rounded),
        title: const Text('Backup and restore'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () {
          Navigator.pop(context);
          widget.openBackup();
        },
      ),
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.lock_outline),
        title: const Text('Offline storage'),
        subtitle: const Text('Lists and shortcuts stay on this device.'),
      ),
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Done'),
      ),
    ],
  );
}

class ArtPicker extends StatefulWidget {
  const ArtPicker({super.key, required this.selected});
  final String selected;
  @override
  State<ArtPicker> createState() => _ArtPickerState();
}

class _ArtPickerState extends State<ArtPicker> {
  String query = '';
  String? category;
  final scroll = ScrollController();
  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  void filter(VoidCallback fn) {
    setState(fn);
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  Future<void> custom() async {
    var text = '';
    final id = await sheet<String>(
      context,
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Use an emoji', style: font(23, 740)),
          const SizedBox(height: 14),
          TextField(
            autofocus: true,
            maxLength: 1,
            enableIMEPersonalizedLearning: false,
            autocorrect: false,
            onChanged: (s) => text = s,
            decoration: const InputDecoration(
              hintText: 'Enter an emoji or letter',
            ),
          ),
          FilledButton(
            onPressed: () {
              if (text.trim().isNotEmpty) {
                Navigator.pop(context, 'symbol:$text');
              }
            },
            child: const Text('Use symbol'),
          ),
        ],
      ),
    );
    if (id != null && mounted) Navigator.pop(context, id);
  }

  @override
  Widget build(BuildContext context) {
    final results = catalog
        .where(
          (p) =>
              (category == null || p.category == category) && p.matches(query),
        )
        .toList();
    return Scaffold(
      appBar: AppBar(
        title: Text('Illustrations', style: font(22, 730)),
        actions: [
          IconButton(
            onPressed: custom,
            tooltip: 'Use an emoji',
            icon: const Icon(Icons.add_reaction_outlined),
          ),
          IconButton(
            onPressed: () => Navigator.pop(context, ''),
            tooltip: 'Use default icon',
            icon: const Icon(Icons.shopping_bag_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              TextField(
                onChanged: (s) => filter(() {
                  query = s;
                  category = null;
                }),
                autocorrect: false,
                enableIMEPersonalizedLearning: false,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Search illustrations',
                ),
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final c in <String?>{
                      null,
                      ...catalog.map((p) => p.category),
                    })
                      chip(
                        context,
                        c ?? 'All',
                        category == c,
                        () => filter(() => category = c),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: results.isEmpty
                    ? Center(
                        child: TextButton.icon(
                          onPressed: custom,
                          icon: const Icon(Icons.add_reaction_outlined),
                          label: const Text('No matches. Use an emoji'),
                        ),
                      )
                    : GridView.builder(
                        controller: scroll,
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount:
                              MediaQuery.sizeOf(context).width < 360 ||
                                  MediaQuery.textScalerOf(context).scale(14) >
                                      18
                              ? 2
                              : 3,
                          mainAxisExtent:
                              86 +
                              MediaQuery.textScalerOf(context).scale(14) * 2.6,
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                        ),
                        itemCount: results.length,
                        itemBuilder: (context, i) {
                          final p = results[i];
                          return Material(
                            color: widget.selected == p.id
                                ? context.mint
                                : context.card,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                              side: BorderSide(
                                color: widget.selected == p.id
                                    ? context.accent
                                    : context.line,
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: () => Navigator.pop(context, p.id),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  productArt(p.id, 57),
                                  const SizedBox(height: 6),
                                  Text(
                                    p.name,
                                    style: font(14, 600),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class EditItem extends StatefulWidget {
  const EditItem({
    super.key,
    this.item,
    required this.data,
    required this.change,
    this.shortcut = false,
    this.initialName = '',
    this.template,
    this.initialCategory,
  });
  final Item? item;
  final Lists data;
  final Change change;
  final bool shortcut;
  final String initialName;
  final Item? template;
  final String? initialCategory;
  @override
  State<EditItem> createState() => _EditItemState();
}

class _EditItemState extends State<EditItem> {
  late final draft =
      widget.item?.copy() ??
      widget.template?.copy() ??
      (shortcut
          ? Item(widget.initialName, category: widget.initialCategory)
          : list
                .parse(
                  widget.initialName,
                  shortcuts: widget.data.shortcuts,
                  categories: widget.data.categories,
                )
                .item);
  bool addToFront = false;
  bool get canSaveShortcut =>
      !shortcut &&
      draft.name.trim().isNotEmpty &&
      !widget.data.shortcuts.any((s) => keyFor(s.name) == keyFor(draft.name));
  late String quantity = amountText(draft.quantity);
  String? error, amountError;
  bool picked = false;
  late bool categorized = widget.initialCategory != null;
  ShoppingList get list => widget.data.current;
  bool get shortcut => widget.shortcut;
  bool get creating => widget.item == null;
  @override
  void initState() {
    super.initState();
    if (!widget.data.categories.contains(draft.category)) {
      draft.category = other;
    }
    if (creating && !shortcut) draft.group = list.target;
  }

  void submit() {
    final amount = readAmount(quantity);
    final duplicate = (shortcut ? widget.data.shortcuts : list.items).any(
      (it) =>
          it != widget.item &&
          (shortcut
              ? keyFor(it.name) == keyFor(draft.name)
              : it.compatible(draft) &&
                    !(widget.item?.compatible(draft) ?? false)),
    );
    setState(() {
      error = draft.name.trim().isEmpty
          ? 'Enter an item name'
          : duplicate
          ? 'Already in ${shortcut ? 'Quick add' : 'this group'}'
          : null;
      amountError = amount == null
          ? 'Use a positive number with up to 3 decimal places'
          : null;
    });
    if (error != null || amount == null) return;
    draft.name = draft.name.trim();
    draft.note = draft.note.trim();
    draft.quantity = amount;
    Navigator.pop(
      context,
      SaveItem(draft, addToFront: addToFront && (shortcut || canSaveShortcut)),
    );
  }

  Future<void> pick() async {
    FocusScope.of(context).unfocus();
    final id = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => ArtPicker(selected: draft.art)),
    );
    if (!mounted || id == null) return;
    setState(() {
      picked = true;
      draft.art = id;
      final product = productsById[id];
      if (product != null && draft.name.trim().isEmpty) {
        draft.name = product.name;
        nameController.text = product.name;
        suggest(product);
      }
    });
  }

  void suggest(Product product) {
    if (!picked) draft.art = product.id;
    if (!categorized && widget.data.categories.contains(product.category)) {
      draft.category = product.category;
    }
  }

  late final nameController = TextEditingController(text: draft.name);
  @override
  void dispose() {
    nameController.dispose();
    super.dispose();
  }

  Widget selectLabel(bool groups) {
    final values = groups ? list.groups : widget.data.categories;
    final value = groups ? draft.group : draft.category;
    final kind = groups ? 'group' : 'category';
    return DropdownButtonFormField<String>(
      key: ValueKey((kind, value, values.length, labelRevision)),
      isExpanded: true,
      initialValue: value,
      decoration: InputDecoration(labelText: groups ? 'Group' : 'Category'),
      items: [
        if (groups) const DropdownMenuItem(value: '', child: Text('Ungrouped')),
        for (final name in values)
          DropdownMenuItem(
            value: name,
            child: Text(name, overflow: TextOverflow.ellipsis),
          ),
        DropdownMenuItem(value: '\u0000', child: Text('+ New $kind')),
      ],
      onChanged: (s) async {
        if (s == null) return;
        if (s == '\u0000') {
          s = await askName(context, kind, [
            ...values,
            groups ? 'Ungrouped' : 'All',
          ]);
          if (!mounted) return;
          if (s == null) {
            setState(() => labelRevision++);
            return;
          }
          widget.change(() {
            if (groups) {
              values.add(s!);
              list.grouped = true;
            } else {
              values.insert(values.length - 1, s!);
            }
          });
        }
        setState(() {
          if (groups) {
            draft.group = s!;
          } else {
            draft.category = s!;
            categorized = true;
          }
        });
      },
    );
  }

  int labelRevision = 0;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Expanded(
            child: Text(
              shortcut
                  ? (creating ? 'New shortcut' : 'Edit shortcut')
                  : (creating ? 'Add item' : 'Edit item'),
              style: font(24, 750),
            ),
          ),
          if (!creating)
            IconButton(
              tooltip: shortcut ? 'Delete shortcut' : 'Delete item',
              onPressed: () => Navigator.pop(context, DeleteItem()),
              icon: Icon(Icons.delete_outline_rounded, color: context.danger),
            ),
          IconButton(
            tooltip: 'Close',
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close),
          ),
        ],
      ),
      const SizedBox(height: 14),
      Row(
        children: [
          Material(
            color: context.mint,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              onTap: pick,
              borderRadius: BorderRadius.circular(16),
              child: Tooltip(
                message: 'Choose illustration',
                child: SizedBox.square(
                  dimension: 62,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      productArt(draft.art, 43),
                      Positioned(
                        bottom: 1,
                        right: 1,
                        child: CircleAvatar(
                          backgroundColor: context.accent,
                          radius: 10,
                          child: Icon(
                            Icons.edit,
                            size: 12,
                            color: context.card,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextFormField(
              controller: nameController,
              onChanged: (s) => setState(() {
                draft.name = s;
                final p = lookup(s);
                if (creating && p != null) suggest(p);
              }),
              maxLength: 100,
              textCapitalization: TextCapitalization.sentences,
              enableIMEPersonalizedLearning: false,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(
                labelText: 'Item name',
                errorText: error,
                counterText: '',
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 16),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: TextFormField(
              initialValue: quantity,
              onChanged: (s) => quantity = s,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: 'Quantity',
                errorText: amountError,
                errorMaxLines: 3,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: DropdownButtonFormField<String>(
              initialValue: draft.unit,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Unit'),
              items: [
                for (final u in units)
                  DropdownMenuItem(value: u, child: Text(u)),
              ],
              onChanged: (u) => draft.unit = u!,
            ),
          ),
        ],
      ),
      const SizedBox(height: 16),
      selectLabel(false),
      if (!shortcut) ...[const SizedBox(height: 16), selectLabel(true)],
      const SizedBox(height: 16),
      TextFormField(
        initialValue: draft.note,
        onChanged: (s) => draft.note = s,
        maxLength: 120,
        enableIMEPersonalizedLearning: false,
        autocorrect: false,
        enableSuggestions: false,
        decoration: const InputDecoration(
          labelText: 'Note (optional)',
          hintText: 'e.g. unsalted',
          counterText: '',
        ),
      ),
      if (canSaveShortcut || (shortcut && !creating))
        CheckboxListTile(
          value: addToFront,
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          title: Text(
            shortcut ? 'Move to top of Quick add' : 'Save to Quick add',
            style: font(15, 550),
          ),
          onChanged: (value) => setState(() => addToFront = value!),
        ),
      const SizedBox(height: 16),
      FilledButton(
        onPressed: submit,
        child: Text(
          creating ? (shortcut ? 'Save shortcut' : 'Add item') : 'Save changes',
        ),
      ),
    ],
  );
}
