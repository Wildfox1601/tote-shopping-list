import 'package:material_ui/material_ui.dart';

import 'catalog.dart';
import 'lists.dart';
import 'menus.dart';
import 'rows.dart';
import 'sheets.dart';
import 'style.dart';

String _availableName(String title, List<ShoppingList> existing) {
  final names = existing.map((l) => keyFor(l.name)).toSet();
  var result = title;
  for (int i = 2; names.contains(keyFor(result)); i++) {
    final suffix = ' $i';
    result =
        '${title.characters.take(40 - suffix.length).toString().trimRight()}$suffix';
  }
  return result;
}

class TemplatesPage extends StatefulWidget {
  const TemplatesPage({super.key, required this.data, required this.change});
  final Lists data;
  final Change change;

  @override
  State<TemplatesPage> createState() => _TemplatesPageState();
}

class _TemplatesPageState extends State<TemplatesPage> {
  List<ShoppingList> get templates => widget.data.templates;

  Future<void> edit({ShoppingList? original, bool copyCurrent = false}) async {
    final source = original ?? (copyCurrent ? widget.data.current : null);
    final title =
        original?.name ??
        (source == null ? '' : _availableName(source.name, templates));
    final draft =
        source?.freshCopy(title) ?? (ShoppingList(title)..order = Order.manual);
    // New categories and shortcuts are committed only when the template is saved.
    final working = Lists()
      ..categories = widget.data.categories.toList()
      ..shortcuts = widget.data.shortcuts.toList()
      ..all[0] = draft;
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => _TemplateEditor(
          working: working,
          templates: templates,
          original: original,
        ),
      ),
    );
    if (!mounted || result == null) return;
    widget.change(() {
      if (!result) {
        templates.remove(original);
        return;
      }
      widget.data.categories = working.categories;
      widget.data.shortcuts = working.shortcuts;
      if (original == null) {
        templates.insert(0, draft);
      } else {
        templates[templates.indexOf(original)] = draft;
      }
    });
    setState(() {});
  }

  Future<void> use(ShoppingList template) async {
    final name = await sheet<String>(
      context,
      ListName(
        lists: widget.data,
        suggestion: _availableName(template.name, widget.data.all),
      ),
    );
    if (name != null && mounted) {
      Navigator.pop(context, template.freshCopy(name));
    }
  }

  Widget card(ShoppingList template) {
    final items = template.ordered(widget.data.categories);
    final n = items.length;
    final groups = template.groups.length;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.fromLTRB(16, 10, 10, 12),
      decoration: BoxDecoration(
        color: context.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.line),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(template.name, style: font(19, 730)),
                    const SizedBox(height: 4),
                    Text(
                      [
                        '$n ${n == 1 ? 'item' : 'items'}',
                        if (groups > 0)
                          '$groups ${groups == 1 ? 'group' : 'groups'}',
                      ].join(' · '),
                      style: font(14, 500, context.muted),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => edit(original: template),
                tooltip: 'Edit ${template.name}',
                icon: Icon(
                  Icons.edit_outlined,
                  color: context.accent,
                  size: 21,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      children: [
                        for (final item in items.take(3))
                          Padding(
                            padding: const EdgeInsets.only(right: 4),
                            child: productArt(item.art, 32),
                          ),
                        if (n > 3)
                          Text(
                            '+${n - 3}',
                            style: font(13, 640, context.muted),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              FilledButton(
                onPressed: () => use(template),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                ),
                child: Text('Use template', style: font(15, 650)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('Templates', style: font(23, 750))),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 6, 18, 24),
        children: [
          Text(
            'Start a fresh list for each trip. Every item starts unchecked.',
            style: font(16, 480, context.muted),
          ),
          const SizedBox(height: 18),
          Material(
            color: context.mint,
            borderRadius: BorderRadius.circular(18),
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 4,
              ),
              leading: Icon(Icons.copy_all_rounded, color: context.accent),
              title: Text(
                'Save current list',
                style: font(17, 680, context.accent),
              ),
              subtitle: Text(
                widget.data.current.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: font(14, 500, context.muted),
              ),
              trailing: Icon(
                Icons.chevron_right_rounded,
                color: context.accent,
              ),
              onTap: () => edit(copyCurrent: true),
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: edit,
            icon: const Icon(Icons.add_rounded),
            label: Text('New template', style: font(16, 650)),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 50),
              side: BorderSide(color: context.line),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          const SizedBox(height: 26),
          if (templates.isEmpty) ...[
            const SizedBox(height: 22),
            Image.asset(
              'assets/bag.png',
              height: 126,
              excludeFromSemantics: true,
            ),
            const SizedBox(height: 16),
            Text(
              'Plan your regular shops',
              style: font(20, 720),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Save your weekly groceries or household essentials here to reuse them.',
              textAlign: TextAlign.center,
              style: font(15, 480, context.muted),
            ),
          ] else ...[
            Text('Saved templates', style: font(19, 720)),
            const SizedBox(height: 12),
            for (final template in templates) card(template),
          ],
        ],
      ),
    ),
  );
}

class _TemplateEditor extends StatefulWidget {
  const _TemplateEditor({
    required this.working,
    required this.templates,
    required this.original,
  });
  final Lists working;
  final List<ShoppingList> templates;
  final ShoppingList? original;
  @override
  State<_TemplateEditor> createState() => _TemplateEditorState();
}

class _TemplateEditorState extends State<_TemplateEditor> {
  Lists get working => widget.working;
  ShoppingList get draft => working.current;
  final form = GlobalKey<FormState>();

  Future<void> edit([Item? item]) async {
    FocusScope.of(context).unfocus();
    final result = await sheet<ItemEdit>(
      context,
      EditItem(item: item, data: working, change: setState),
    );
    if (!mounted || result == null) return;
    setState(() {
      if (result is DeleteItem) {
        draft.items.remove(item);
      } else if (result is SaveItem) {
        working.saveItem(
          result.item,
          replacing: item,
          saveShortcut: result.addToFront,
        );
      }
    });
  }

  void save() {
    if (!form.currentState!.validate()) return;
    draft.name = draft.name.trim();
    Navigator.pop(context, true);
  }

  Future<void> remove() async {
    if (await confirmDestructiveAction(
          context,
          'Delete template',
          'Remove “${widget.original!.name}” from your templates? Lists already created from it will stay.',
        ) &&
        mounted) {
      Navigator.pop(context, false);
    }
  }

  Widget row(Item item, int? index) => Material(
    color: context.card,
    borderRadius: BorderRadius.circular(16),
    clipBehavior: Clip.antiAlias,
    child: Row(
      children: [
        Expanded(
          child: ListTile(
            onTap: () => edit(item),
            leading: productArt(item.art, 36),
            title: Text(item.name, style: font(16, 650)),
            subtitle: Text(
              [
                item.amount,
                if (!draft.grouped && item.group.isNotEmpty) item.group,
                if (item.note.isNotEmpty) item.note,
              ].join(' · '),
              style: font(14, 480, context.muted),
            ),
          ),
        ),
        DragHandle(index: index!, name: item.name),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    resizeToAvoidBottomInset: false,
    appBar: AppBar(
      title: Text(
        widget.original == null ? 'New template' : 'Edit template',
        style: font(22, 740),
      ),
      actions: [
        if (widget.original != null)
          IconButton(
            tooltip: 'Delete template',
            onPressed: remove,
            icon: Icon(Icons.delete_outline_rounded, color: context.danger),
          ),
      ],
    ),
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 12),
            Form(
              key: form,
              child: TextFormField(
                initialValue: draft.name,
                onChanged: (v) => draft.name = v,
                maxLength: 40,
                textCapitalization: TextCapitalization.sentences,
                autocorrect: false,
                enableIMEPersonalizedLearning: false,
                enableSuggestions: false,
                onTapOutside: (_) => FocusScope.of(context).unfocus(),
                decoration: const InputDecoration(
                  labelText: 'Template name',
                  counterText: '',
                ),
                validator: (v) {
                  if (draft.name.trim().isEmpty) return 'Enter a template name';
                  if (widget.templates.any(
                    (l) =>
                        l != widget.original &&
                        keyFor(l.name) == keyFor(draft.name),
                  )) {
                    return 'Choose another template name';
                  }
                  return null;
                },
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton.icon(
                  onPressed: () => sheet(
                    context,
                    ManageLabels(data: working, change: setState, groups: true),
                  ),
                  icon: const Icon(Icons.folder_open_rounded, size: 20),
                  label: const Text('Groups'),
                ),
                TextButton.icon(
                  onPressed: edit,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Add item'),
                ),
              ],
            ),
            Expanded(
              child: CustomScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Text(
                        draft.items.isEmpty
                            ? 'Add items to reuse on each trip.'
                            : 'Tap an item to edit it. Drag the handles to reorder.',
                        style: font(14, 480, context.muted),
                      ),
                    ),
                  ),
                  ...itemSlivers(
                    context,
                    draft,
                    draft.ordered(working.categories),
                    row: row,
                    onMove: (items, from, to) => setState(
                      () => draft.arrange(items, from, to, working.categories),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            FilledButton(onPressed: save, child: const Text('Save template')),
          ],
        ),
      ),
    ),
  );
}
