import 'dart:convert';
import 'dart:io';

import 'catalog.dart';

const units = [
  'pcs',
  'kg',
  'g',
  'L',
  'ml',
  'pack',
  'box',
  'bottle',
  'bunch',
  'dozen',
  'bag',
  'pair',
];
const _aliases = {
  'kgs': 'kg',
  'kilogram': 'kg',
  'kilograms': 'kg',
  'grams': 'g',
  'gm': 'g',
  'gms': 'g',
  'gram': 'g',
  'l': 'L',
  'lt': 'L',
  'ltr': 'L',
  'ltrs': 'L',
  'litres': 'L',
  'liters': 'L',
  'liter': 'L',
  'litre': 'L',
  'mls': 'ml',
  'pc': 'pcs',
  'piece': 'pcs',
  'pieces': 'pcs',
  'boxes': 'box',
  'bunches': 'bunch',
  'packets': 'pack',
  'packet': 'pack',
  'packs': 'pack',
  'bottles': 'bottle',
  'pairs': 'pair',
  'bags': 'bag',
};
String amountText(num q) =>
    q.toStringAsFixed(3).replaceFirst(RegExp(r'\.?0+$'), '');
num? readAmount(String value) {
  final input = value.trim().replaceAll(',', '.');
  if (!RegExp(r'^(?:\d+\.?\d{0,3}|\.\d{1,3})$').hasMatch(input)) return null;
  final n = num.tryParse(input);
  return n != null && n > 0 && n <= 999999999 ? n : null;
}

final _measure = RegExp(
  r'^(\d*[.,]?\d+)\s*([a-z]+)\s+(.+)$|^(.+?)\s+(\d*[.,]?\d+)\s*([a-z]+)$',
  caseSensitive: false,
);
const _legacy = {
  'produce': produce,
  'pantry': pantry,
  'dairy': dairy,
  'home': home,
  'other': other,
};

class Item {
  Item(
    this.name, {
    this.quantity = 1,
    this.unit = 'pcs',
    String? category,
    this.bought = false,
    this.note = '',
    String? art,
    this.group = '',
  }) : category = category ?? lookup(name)?.category ?? other,
       art = art ?? lookup(name)?.id ?? '';
  String name, unit, category, note, art, group;
  num quantity;
  bool bought;
  int? purchaseId;
  int? position;
  String get amount {
    const plurals = {
      'box': 'boxes',
      'bunch': 'bunches',
      'bottle': 'bottles',
      'pack': 'packs',
      'pair': 'pairs',
      'bag': 'bags',
    };
    final label = quantity == 1
        ? (unit == 'pcs' ? 'pc' : unit)
        : (plurals[unit] ?? unit);
    return '${amountText(quantity)} $label';
  }

  Item.fromJson(Map<String, dynamic> data)
    : name = data['name'],
      quantity = data['quantity'],
      unit = data['unit'] ?? 'pcs',
      bought = data['bought'],
      purchaseId = data['purchaseId'],
      position = data['position'],
      note = data['note'],
      category = data.containsKey('unit')
          ? data['category']
          : _legacy[data['category']] ?? other,
      art = data['art'] ?? lookup(data['name'])?.id ?? '',
      group = data['group'] ?? '';
  Item copy() => Item.fromJson(toJson());
  Map<String, dynamic> toJson() => {
    'name': name,
    'quantity': quantity,
    'unit': unit,
    'category': category,
    'art': art,
    'group': group,
    'bought': bought,
    if (purchaseId != null) 'purchaseId': purchaseId,
    if (position != null) 'position': position,
    'note': note,
  };

  bool matches(String query) {
    final q = keyFor(query);
    return q.isEmpty ||
        keyFor('$name $category').contains(q) ||
        (lookup(name)?.matches(q) ?? false) ||
        (productsById[art]?.matches(q) ?? false);
  }

  // Combine compatible units using the finer unit to preserve precision.
  bool compatible(Item other) {
    if (keyFor(other.name) != keyFor(name) || other.group != group) {
      return false;
    }
    return unit == other.unit ||
        const [
          {'kg', 'g'},
          {'L', 'ml'},
        ].any((pair) => pair.contains(unit) && pair.contains(other.unit));
  }

  void merge(Item other) {
    num add = other.quantity;
    if (unit != other.unit) {
      if (unit == 'kg' || unit == 'L') {
        quantity *= 1000;
        unit = other.unit;
      } else {
        add *= 1000;
      }
    }
    quantity = num.parse(amountText(quantity + add));
  }
}

enum Order { added, manual, name, category }

class ShoppingList {
  ShoppingList(this.name);
  String name;
  final List<Item> items = [];
  final List<String> groups = [];
  String target = '';
  bool grouped = true;
  Order order = Order.added;

  ShoppingList freshCopy(String title) => ShoppingList(title)
    ..groups.addAll(groups)
    ..grouped = grouped
    ..target = target
    ..order = order
    ..items.addAll(
      items.map(
        (i) => i.copy()
          ..bought = false
          ..purchaseId = null,
      ),
    );

  // The underlying list stays newest first, even after dragging.
  List<Item> ordered(List<String> categories) {
    if (order == Order.added) return items.toList();
    if (order == Order.manual) {
      final placed = items.where((i) => i.position != null).toList()
        ..sort((a, b) => a.position!.compareTo(b.position!));
      return [...items.where((i) => i.position == null), ...placed];
    }
    return items.toList()..sort((a, b) {
      if (order == Order.category && a.category != b.category) {
        return categories
            .indexOf(a.category)
            .compareTo(categories.indexOf(b.category));
      }
      return keyFor(a.name).compareTo(keyFor(b.name));
    });
  }

  // Replace only this group's visible slots. Checked items keep their places.
  void arrange(List<Item> visible, int from, int to, List<String> categories) {
    final sequence = ordered(categories);
    final moved = visible.toList();
    moved.insert(to, moved.removeAt(from));
    final members = visible.toSet();
    var index = 0;
    for (final (slot, item) in sequence.indexed) {
      (members.contains(item) ? moved[index++] : item).position = slot;
    }
    order = Order.manual;
  }

  int get done => items.where((item) => item.bought).length;
  Item? find(String name) {
    final key = keyFor(name);
    for (final item in items) {
      if (keyFor(item.name) == key) return item;
    }
    return null;
  }

  Item? matching(Item item) =>
      items.where((e) => e.compatible(item)).firstOrNull;
  void addItem(Item item, {bool repeat = false}) {
    final existing = matching(item);
    if (existing == null) {
      items.insert(0, item);
      return;
    }
    items.remove(existing);
    if (existing.bought) {
      if (!repeat) {
        existing.quantity = item.quantity;
        existing.unit = item.unit;
      }
      existing.bought = false;
      existing.purchaseId = null;
    } else {
      existing.merge(item);
    }
    items.insert(0, existing);
  }

  void add(
    String input, {
    List<Item> shortcuts = const [],
    List<String>? categories,
  }) {
    if (input.trim().isEmpty) return;
    final parsed = parse(input, shortcuts: shortcuts, categories: categories);
    addItem(parsed.item, repeat: !parsed.measured);
  }

  ({Item item, bool measured}) parse(
    String input, {
    List<Item> shortcuts = const [],
    List<String>? categories,
  }) {
    var name = input.trim();

    final match = _measure.firstMatch(name);
    final raw = (match?[2] ?? match?[6] ?? '').toLowerCase();
    final unit = _aliases[raw] ?? raw;
    final count = readAmount(match?[1] ?? match?[5] ?? '');
    final measured = units.contains(unit) && count != null;
    if (measured) name = (match![3] ?? match[4]!).trim();
    final key = keyFor(name);
    final preset = shortcuts.where((s) => keyFor(s.name) == key).firstOrNull;
    final previous = items
        .where((i) => keyFor(i.name) == key && i.group == target)
        .firstOrNull;
    final item = preset?.copy() ?? Item(name);
    if (categories != null && !categories.contains(item.category)) {
      item.category = other;
    }
    item.group = target;
    if (measured) {
      item.quantity = count;
      item.unit = unit;
    } else if (previous != null && preset == null) {
      item.unit = previous.unit;
    }
    return (item: item, measured: measured);
  }

  void updateGroup(String old, String next) {
    if (next.isEmpty) {
      groups.remove(old);
    } else {
      groups[groups.indexOf(old)] = next;
    }
    if (target == old) target = next;
    for (final item in items) {
      if (item.group == old) item.group = next;
    }
  }

  ShoppingList.fromJson(Map<String, dynamic> data) : name = data['name'] {
    order = Order.values.byName(data['order'] ?? 'added');
    groups.addAll(List<String>.from(data['groups'] ?? []));
    grouped = data['grouped'] ?? true;
    if (groups.contains(data['target'])) target = data['target'];
    for (final item in data['items']) {
      items.add(Item.fromJson(item));
    }
  }
  Map<String, dynamic> toJson() => {
    'name': name,
    'items': items,
    'order': order.name,
    'groups': groups,
    'grouped': grouped,
    'target': target,
  };
}

/// A snapshot independent of list changes, including edits and deletions.
class Purchase {
  Purchase(this.id, this.item, this.listName, this.at);
  final int id;
  final Item item;
  final String listName;
  // Null is reserved for purchases migrated from versions without a clock.
  final DateTime? at;
  Purchase.fromJson(Map<String, dynamic> data)
    : id = data['id'],
      item = Item.fromJson(data['item']),
      listName = data['listName'],
      at = data['at'] == null
          ? null
          : DateTime.fromMicrosecondsSinceEpoch(data['at']);
  Map<String, dynamic> toJson() => {
    'id': id,
    'item': item,
    'listName': listName,
    'at': at?.microsecondsSinceEpoch,
  };

  static int newestFirst(Purchase a, Purchase b) {
    final byDate = (b.at?.microsecondsSinceEpoch ?? -1).compareTo(
      a.at?.microsecondsSinceEpoch ?? -1,
    );
    return byDate != 0 ? byDate : b.id.compareTo(a.id);
  }
}

typedef RepeatBuy = ({Item item, int count});

class Lists {
  final history = <Purchase>[];
  int _lastId = 0;

  void saveItem(Item item, {Item? replacing, bool saveShortcut = false}) {
    if (saveShortcut) {
      shortcuts.insert(
        0,
        item.copy()
          ..purchaseId = null
          ..position = null
          ..bought = false
          ..group = '',
      );
    }
    if (replacing == null) {
      current.addItem(item);
    } else {
      current.items[current.items.indexOf(replacing)] = item;
    }
  }

  void toggle(Item item, {DateTime? now}) {
    if (item.bought) {
      history.removeWhere((purchase) => purchase.id == item.purchaseId);
      item.purchaseId = null;
      item.bought = false;
    } else {
      item.bought = true;
      _record(current, item, now ?? DateTime.now());
    }
  }

  void _record(ShoppingList list, Item item, DateTime? at) {
    final snapshot = item.copy()
      ..purchaseId = null
      ..position = null;
    item.purchaseId = ++_lastId;
    final purchase = Purchase(_lastId, snapshot, list.name, at);
    // Keep the ordering even if the clock has been changed manually.
    final index = history.indexWhere(
      (p) => Purchase.newestFirst(purchase, p) < 0,
    );
    if (index < 0) {
      history.add(purchase);
    } else {
      history.insert(index, purchase);
    }
  }

  void clearHistory() {
    history.clear();
    for (final list in all) {
      for (final item in list.items) {
        item.purchaseId = null;
      }
    }
  }

  // One check-off counts as one purchase regardless of quantity.
  // Preserve user shortcut order in All. Resolve ties by the newest purchase.
  List<RepeatBuy> frequent() {
    final presets = {for (final s in shortcuts) keyFor(s.name): s};
    final counts = <String, int>{};
    final latest = <String, Purchase>{};
    for (final p in history) {
      final key = keyFor(p.item.name);
      counts[key] = (counts[key] ?? 0) + 1;
      latest.putIfAbsent(key, () => p);
    }
    final keys = counts.keys.where((k) => counts[k]! >= 2).toList()
      ..sort((a, b) {
        final count = counts[b]!.compareTo(counts[a]!);
        return count != 0
            ? count
            : Purchase.newestFirst(latest[a]!, latest[b]!);
      });
    return [
      for (final k in keys)
        (item: presets[k] ?? suggestion(latest[k]!), count: counts[k]!),
    ];
  }

  Item suggestion(Purchase p) {
    final item = p.item.copy()
      ..purchaseId = null
      ..bought = false
      ..group = '';
    if (!categories.contains(item.category)) item.category = other;
    return item;
  }

  void replaceWith(Lists restored) {
    templates = restored.templates;
    all
      ..clear()
      ..addAll(restored.all);
    active = restored.active;
    theme = restored.theme;
    categories = restored.categories;
    shortcuts = restored.shortcuts;
    history
      ..clear()
      ..addAll(restored.history);
    _lastId = restored._lastId;
  }

  Lists() : all = [ShoppingList('Shopping list')], active = 0;
  final List<ShoppingList> all;
  List<ShoppingList> templates = [];
  int active;
  ShoppingList get current => all[active];
  String theme = 'light';
  List<String> categories = [
    produce,
    dairy,
    pantry,
    grains,
    fresh,
    spices,
    drinks,
    home,
    health,
    personal,
    other,
  ];
  List<Item> shortcuts = [for (final p in catalog) Item(p.name, unit: p.unit)];
  void updateCategory(String old, String next) {
    if (next == other) {
      categories.remove(old);
    } else {
      categories[categories.indexOf(old)] = next;
    }
    final stored = all.followedBy(templates).expand((l) => l.items);
    for (final item in shortcuts.followedBy(stored)) {
      if (item.category == old) item.category = next;
    }
  }

  Lists.fromJson(Map<String, dynamic> data)
    : all = [for (final list in data['lists']) ShoppingList.fromJson(list)],
      active = data['active'] {
    if (active < 0 || active >= all.length) {
      throw const FormatException('Invalid list');
    }
    theme = data['theme'] ?? 'light';
    for (final template in data['templates'] ?? []) {
      templates.add(ShoppingList.fromJson(template));
    }
    if (data['categories'] != null) {
      categories = List<String>.from(data['categories']);
    }
    if (data['shortcuts'] != null) {
      shortcuts = [for (final s in data['shortcuts']) Item.fromJson(s)];
    }
    if (data['history'] != null) {
      for (final entry in data['history']) {
        final purchase = Purchase.fromJson(entry);
        history.add(purchase);
        if (purchase.id > _lastId) _lastId = purchase.id;
      }
      history.sort(Purchase.newestFirst);
    } else {
      for (final list in all) {
        for (final item in list.items.where((i) => i.bought)) {
          _record(list, item, null);
        }
      }
      if (data['shortcuts'] != null) {
        final names = shortcuts.map((s) => keyFor(s.name)).toSet();
        for (final p in additions) {
          if (!names.contains(keyFor(p.name))) {
            shortcuts.add(
              Item(
                p.name,
                unit: p.unit,
                category: categories.contains(p.category) ? p.category : other,
              ),
            );
          }
        }
      }
    }
  }
  Map<String, dynamic> toJson() => {
    'history': history,
    'lists': all,
    'templates': templates,
    'active': active,
    'theme': theme,
    'categories': categories,
    'shortcuts': shortcuts,
  };
}

class ListStore {
  ListStore(Directory folder) : file = File('${folder.path}/lists.json');
  final File file;
  Future<Lists> read() async {
    if (!await file.exists()) return Lists();
    return Lists.fromJson(jsonDecode(await file.readAsString()));
  }

  // Serialize snapshots in tap order. Rename only after the new file is complete.
  Future<void> _pending = Future.value();
  Future<void> save(Lists lists) {
    final snapshot = jsonEncode(lists);
    final result = _pending.then((_) async {
      final temp = File('${file.path}.tmp');
      await temp.writeAsString(snapshot, flush: true);
      await temp.rename(file.path);
    });
    _pending = result.catchError((Object _) {});
    return result;
  }
}
