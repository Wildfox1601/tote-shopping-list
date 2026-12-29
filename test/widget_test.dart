import "package:flutter/services.dart";
import "package:tote/backup.dart";

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tote/lists.dart';
import 'package:tote/catalog.dart';
import 'package:tote/main.dart';

class MemoryStore extends ListStore {
  MemoryStore() : super(Directory.systemTemp);
  String content = jsonEncode(Lists());
  @override
  Future<Lists> read() async => Lists.fromJson(jsonDecode(content));
  @override
  Future<void> save(Lists lists) async {
    content = jsonEncode(lists);
  }
}

Future<MemoryStore> start(WidgetTester t, {double width = 390}) async {
  t.view.physicalSize = Size(width, 830);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  final store = MemoryStore();
  await t.pumpWidget(Tote(store: store));
  await t.pumpAndSettle();
  return store;
}

Future<void> tap(WidgetTester t, Finder target) async {
  await t.tap(target);
  await t.pumpAndSettle();
}

Future<void> enter(WidgetTester t, String value) async {
  await t.enterText(find.byType(TextField).last, value);
  await t.testTextInput.receiveAction(TextInputAction.done);
  await t.pumpAndSettle();
}

void main() {
  testWidgets('Type, edit, check off, restore and delete an item', (t) async {
    final store = await start(t);
    expect(find.text('No items yet'), findsOneWidget);
    await enter(t, '  Soap ');
    await enter(t, 'soap');
    expect((await store.read()).current.items.single.quantity, 2);
    await tap(t, find.byTooltip('Increase quantity'));
    await tap(t, find.text('Soap'));
    await t.enterText(find.byType(TextFormField).first, 'Hand soap');
    await t.enterText(find.byType(TextFormField).last, 'Refill');
    await tap(t, find.text('Save changes'));
    expect(find.text('Refill'), findsOneWidget);
    expect((await store.read()).current.items.single.quantity, 3);
    await tap(t, find.byTooltip('Buy Hand soap'));
    expect(find.text('All done!'), findsOneWidget);
    await tap(t, find.text('Clear bought'));
    expect((await store.read()).current.items, isEmpty);
    await tap(t, find.text('Undo'));
    await tap(t, find.byTooltip('Uncheck Hand soap'));
    await tap(t, find.text('Hand soap'));
    await tap(t, find.byTooltip('Delete item'));
    expect((await store.read()).current.items, isEmpty);
  });

  testWidgets('Filter and add shortcuts, including repeat taps', (t) async {
    final store = await start(t);
    await tap(t, find.text('Produce'));
    expect(find.text('Milk'), findsNothing);
    await tap(t, find.text('Bananas'));
    await tap(t, find.text('Apples'));
    await tap(t, find.text('Apples').last);
    final saved = (await store.read()).current;
    expect(saved.items.length, 2);
    expect(saved.find('apples')!.quantity, 2);
    expect(saved.items.first.category, produce);
    expect(find.text('Cheese'), findsNothing);
  });

  testWidgets('Lists stay separate on a narrow phone', (t) async {
    final store = await start(t, width: 320);
    await enter(t, 'Towels');
    await tap(t, find.text('My lists'));
    await tap(t, find.text('New list'));
    await enter(t, 'Weekend');
    expect(find.text('Towels'), findsNothing);
    await enter(t, 'Tea');
    await tap(t, find.byTooltip('Buy Tea'));
    await tap(t, find.text('My lists'));
    await tap(t, find.text('Shopping list'));
    expect(find.text('Towels'), findsOneWidget);
    final lists = await store.read();
    expect(lists.active, 0);
    expect(lists.all.last.done, 1);
    await tap(t, find.byTooltip('List options'));
    await tap(t, find.text('Delete list'));
    expect(find.text('Delete list?'), findsOneWidget);
    await tap(t, find.text('Cancel'));
    expect((await store.read()).all, hasLength(2));
    await tap(t, find.byTooltip('List options'));
    await tap(t, find.text('Delete list'));
    await tap(t, find.text('Delete list'));
    expect(find.text('Weekend'), findsOneWidget);
    await tap(t, find.text('Undo'));
    expect(find.text('Towels'), findsOneWidget);
  });

  test('Device file survives reload and rapid writes in order', () async {
    final folder = await Directory.systemTemp.createTemp('tote-test');
    try {
      final store = ListStore(folder);
      final state = await store.read();
      state.all.add(ShoppingList('Weekend'));
      state.active = 1;
      final saves = <Future<void>>[];
      for (var i = 0; i < 10; i++) {
        state.current.add('Flour');
        saves.add(store.save(state));
      }
      state.current.items.first
        ..note = 'whole wheat'
        ..bought = true;
      saves.add(store.save(state));
      await Future.wait(saves);
      final restored = await ListStore(folder).read();
      expect(restored.current.name, 'Weekend');
      expect(restored.current.done, 1);
      expect(restored.current.items.single.quantity, 10);
      expect(restored.current.items.single.note, 'whole wheat');
      expect(folder.listSync().length, 1);
      await store.file.writeAsString('incomplete');
      await expectLater(store.read(), throwsFormatException);
      expect(await store.file.readAsString(), 'incomplete');
    } finally {
      await folder.delete(recursive: true);
    }
  });
  test('v1 lists keep their contents and receive the offline catalogue', () {
    final data = Lists.fromJson({
      'active': 0,
      'lists': [
        {
          'name': 'Market',
          'items': [
            {
              'name': 'Milk',
              'category': 'dairy',
              'note': 'blue packet',
              'quantity': 2,
              'bought': true,
            },
          ],
        },
      ],
    });
    final old = data.current.items.single;
    expect(old.category, dairy);
    expect(old.amount, '2 pcs');
    expect(old.art, 'milk');
    expect(old.bought, isTrue);
    expect(old.note, 'blue packet');
    expect(data.shortcuts.length, catalog.length);
    expect(productsById.length, catalog.length);
    for (final p in catalog) {
      expect(File('assets/${p.id}.png').existsSync(), isTrue);
      expect(lookup(p.name), p);
    }
  });

  test('Measure parsing, conversions and independent groups', () {
    final list = ShoppingList('Today')
      ..add('1kg rice')
      ..add('Rice 500g')
      ..add('milk 2ltrs')
      ..add('0,5 L milk');
    expect(list.find('rice')!.amount, '1500 g');
    expect(list.find('Milk')!.amount, '2.5 L');
    list.add('125 ml milk');
    expect(list.find('milk')!.amount, '2625 ml');
    list.add('2 packs rice');
    expect(list.items.length, 3);
    list.groups.add('Second stop');
    list.target = 'Second stop';
    list.add('0.25 kg Rice');
    expect(list.items.length, 4);
    expect(list.items.first.amount, '0.25 kg');
    expect(readAmount('0'), isNull);
    expect(readAmount('0.0001'), isNull);
    expect(readAmount('NaN'), isNull);
  });

  testWidgets('Search by alternate name, add and edit quantity with units', (
    t,
  ) async {
    final store = await start(t);
    await tap(t, find.byTooltip('Search Quick add'));
    await t.enterText(find.byType(TextField).last, 'dahi');
    await t.pumpAndSettle();
    await tap(t, find.text('Curd'));
    await tap(t, find.text('Curd').first);
    await t.enterText(find.byType(TextFormField).at(1), '1.25');
    await tap(t, find.text('pcs').last);
    await tap(t, find.text('kg').last);
    await tap(t, find.text('Save changes'));
    final curd = (await store.read()).current.items.single;
    expect(curd.amount, '1.25 kg');
    expect(curd.art, 'curd');
  });

  testWidgets('Choose artwork and customize a shortcut and its category', (
    t,
  ) async {
    final store = await start(t);
    await tap(t, find.byTooltip('Customize Quick add'));
    await tap(t, find.text('New shortcut'));
    await t.enterText(find.byType(TextFormField).first, 'Breakfast mix');
    await tap(t, find.byTooltip('Choose illustration'));
    await t.enterText(find.byType(TextField).last, 'dosa');
    await t.pumpAndSettle();
    await tap(t, find.text('Dosa batter'));
    await tap(t, find.text('Other').last);
    await t.ensureVisible(find.text('+ New category').last);
    await t.pumpAndSettle();
    await tap(t, find.text('+ New category').last);
    await enter(t, 'Weekend food');
    await tap(t, find.text('Save shortcut'));
    final saved = (await store.read()).shortcuts.first;
    expect(saved.art, 'batter');
    expect(saved.name, 'Breakfast mix');
    expect(saved.category, 'Weekend food');
    await tap(t, find.text('Breakfast mix'));
    expect((await store.read()).current.items.single.art, 'batter');
    await t.longPress(find.text('Breakfast mix').last);
    await t.pumpAndSettle();
    await tap(t, find.byTooltip('Delete shortcut'));
    await tap(t, find.text('Remove'));
    expect(
      (await store.read()).shortcuts.any((i) => i.name == 'Breakfast mix'),
      isFalse,
    );
    expect((await store.read()).current.items.single.name, 'Breakfast mix');
  });

  testWidgets('Group names, target and appearance persist', (t) async {
    final store = await start(t, width: 350);
    await tap(t, find.byTooltip('List options'));
    await tap(t, find.text('Manage groups'));
    await tap(t, find.text('New group'));
    await enter(t, 'Market');
    await tap(t, find.text('Done'));
    await enter(t, '1kg rice');
    expect(find.text('Market'), findsOneWidget);
    expect((await store.read()).current.items.single.group, 'Market');
    await tap(t, find.byTooltip('List options'));
    await tap(t, find.text('Settings'));
    await tap(t, find.text('Dark'));
    await tap(t, find.text('Done'));
    expect((await store.read()).theme, 'dark');
    await t.pumpWidget(const SizedBox.shrink());
    await t.pumpWidget(Tote(store: store));
    await t.pumpAndSettle();
    expect(Theme.of(t.element(find.text('Tote'))).brightness, Brightness.dark);
    expect(find.text('Market'), findsOneWidget);
  });
  testWidgets(
    'Add with details prefills a measure and saves a reusable shortcut',
    (t) async {
      final store = await start(t);
      await t.enterText(find.byType(TextField), '0.75kg Millet flour');
      await tap(t, find.byTooltip('Add with details'));
      expect(find.text('0.75'), findsOneWidget);
      expect(find.text('Millet flour'), findsOneWidget);
      await tap(t, find.text('Save to Quick add'));
      await tap(t, find.text('Add item').last);
      final data = await store.read();
      expect(data.current.items.single.amount, '0.75 kg');
      expect(data.shortcuts.first.name, 'Millet flour');
      expect(data.shortcuts.first.amount, '0.75 kg');
      await tap(t, find.text('Millet flour').last);
      expect((await store.read()).current.items.single.amount, '1.5 kg');
    },
  );
  test('Category and group changes preserve products and custom icons', () {
    final data = Lists();
    data.current.groups.add('Local');
    data.current.target = 'Local';
    data.current.add('Salt', shortcuts: data.shortcuts);
    data.current.items.first.art = 'symbol:🧂';
    data.updateCategory(pantry, 'Staples');
    data.current.updateGroup('Local', 'Market');
    final reloaded = Lists.fromJson(jsonDecode(jsonEncode(data)));
    final item = reloaded.current.items.single;
    expect(item.category, 'Staples');
    expect(item.group, 'Market');
    expect(reloaded.current.target, 'Market');
    expect(item.art, 'symbol:🧂');
    expect(
      reloaded.shortcuts.firstWhere((s) => s.name == 'Salt').category,
      'Staples',
    );
    reloaded.updateCategory('Staples', other);
    reloaded.current.updateGroup('Market', '');
    expect(item.category, other);
    expect(item.group, isEmpty);
    expect(reloaded.current.items.length, 1);
  });

  test('Old list upgrades preserve edits, undated purchases and shortcut deletions', () {
    final old = Lists();
    old.current.add('Eggs');
    old.current.items.single.bought = true;
    old.shortcuts.removeWhere(
      (i) => i.name == 'Milk' || additions.any((p) => p.id == i.art),
    );
    old.shortcuts.insert(0, Item('Custom grocery', art: 'rice'));
    final payload = jsonDecode(jsonEncode(old)) as Map<String, dynamic>;
    payload.remove('history');
    final upgraded = Lists.fromJson(payload);
    expect(upgraded.history.single.at, isNull);
    expect(upgraded.history.single.item.name, 'Eggs');
    expect(upgraded.shortcuts.first.name, 'Custom grocery');
    expect(upgraded.shortcuts.where((i) => i.name == 'Milk'), isEmpty);
    expect(upgraded.shortcuts.where((i) => i.name == 'Mint'), hasLength(1));
    upgraded.shortcuts.removeWhere((i) => i.name == 'Mint');
    final again = Lists.fromJson(jsonDecode(jsonEncode(upgraded)));
    expect(again.history, hasLength(1));
    expect(again.shortcuts.any((i) => i.name == 'Mint'), isFalse);
    again.toggle(again.current.items.single);
    expect(again.history, isEmpty);
  });

  test('History snapshots sort by time and count purchases independently of quantity', () {
    final data = Lists();
    void buy(String name, int hour) {
      data.current.add(name);
      data.toggle(data.current.items.first, now: DateTime(2026, 10, 2, hour));
    }

    buy('2 L Milk', 13);
    buy('3 pcs Eggs', 12);
    buy('Rice', 18);
    buy('Eggs', 16);
    buy('Milk', 15);
    expect(data.history.map((p) => p.at!.hour), [18, 16, 15, 13, 12]);
    expect(data.frequent().map((p) => p.item.name), ['Eggs', 'Milk']);
    buy('Milk', 17);
    expect(data.frequent().first.count, 3);
    data.current.find('Milk')!.name = 'Other drink';
    expect(data.history[1].item.name, 'Milk');
    data.toggle(data.current.items.first);
    expect(data.frequent().first.item.name, 'Eggs');
    data.current.items.clear();
    expect(data.history.length, 5);
    final loaded = Lists.fromJson(jsonDecode(jsonEncode(data)));
    expect(loaded.history.map((p) => p.at!.hour), [18, 16, 15, 13, 12]);
    expect(loaded.frequent().length, 2);
    loaded.clearHistory();
    expect(loaded.frequent(), isEmpty);
  });

  test(
    'Tamil, English and common Tanglish spellings match the offline catalogue',
    () {
      final data = Lists();
      for (final entry in {
        'arisi': 'Rice',
        'paal': 'Milk',
        'muttai': 'Eggs',
        'pazham': 'Bananas',
        'thengai': 'Coconut',
        'poovu': 'Flowers',
        'vengaiyam': 'Onions',
        'thakaali': 'Tomatoes',
        'pundu': 'Garlic',
        'manjal': 'Turmeric',
        'pudina': 'Mint',
        'புதினா': 'Mint',
        'PUdhiNa': 'Mint',
        'முட்டை': 'Eggs',
        'inji poondu paste': 'Ginger garlic paste',
        'banana leaf': 'Banana leaf',
        'cotton threads for lamp': 'Cotton wicks',
        'vilakku ennai': 'Lamp oil',
        'gothumai': 'Wheat',
      }.entries) {
        expect(
          data.shortcuts.where((i) => i.matches(entry.key)).map((i) => i.name),
          contains(entry.value),
          reason: entry.key,
        );
      }
      expect(
        data.shortcuts.where((i) => i.matches('pazham')).length,
        greaterThan(4),
      );
    },
  );

  testWidgets(
    'Tick, clear, inspect history and use Frequent after another trip',
    (t) async {
      final store = await start(t);
      for (var i = 0; i < 2; i++) {
        await enter(t, 'Milk');
        await tap(t, find.byTooltip('Buy Milk'));
        await tap(t, find.text('Clear bought'));
      }
      await tap(t, find.byTooltip('List options'));
      await tap(t, find.text('Purchase history'));
      expect(find.text('Milk'), findsNWidgets(2));
      expect(find.textContaining('Today'), findsOneWidget);
      await t.pageBack();
      await t.pumpAndSettle();
      await tap(t, find.text('Frequent'));
      expect(find.text('2 purchases'), findsOneWidget);
      await tap(t, find.text('Milk'));
      expect((await store.read()).current.items.single.name, 'Milk');
      await tap(t, find.byTooltip('Buy Milk'));
      await tap(t, find.byTooltip('Uncheck Milk'));
      expect((await store.read()).history, hasLength(2));
    },
  );

  test(
    'Backup round trip includes groups, settings, custom shortcuts and history',
    () {
      final data = Lists()..theme = 'dark';
      data.current.groups.add('Main shop');
      data.current.target = 'Main shop';
      data.current.add('1.25 kg Mint');
      data.toggle(data.current.items.single);
      data.shortcuts.insert(0, Item('Fresh rolls', art: 'symbol:🌯'));
      final bytes = Backup.encode(data, DateTime.now());
      final restored = Backup.decode(bytes).data;
      expect(jsonEncode(restored), jsonEncode(data));
      restored.toggle(restored.current.items.single);
      expect(restored.history, isEmpty);
      final invalid = jsonDecode(utf8.decode(bytes));
      invalid['data']['active'] = 999;
      expect(
        () => Backup.decode(utf8.encode(jsonEncode(invalid))),
        throwsFormatException,
      );
      expect(
        () => Backup.decode(utf8.encode('not JSON')),
        throwsFormatException,
      );
      expect(() => Backup.decode(utf8.encode('{}')), throwsFormatException);
    },
  );

  testWidgets('File picker cancellation, validation and confirmed restore', (
    t,
  ) async {
    final store = await start(t);
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    Uint8List? saved;
    Uint8List? pick;
    messenger.setMockMethodCallHandler(Backup.channel, (call) async {
      if (call.method == 'export') {
        saved = call.arguments['bytes'];
        return true;
      }
      return pick;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(Backup.channel, null));
    await enter(t, 'Old shop item');
    await tap(t, find.byTooltip('List options'));
    await tap(t, find.text('Settings'));
    await tap(t, find.text('Backup and restore'));
    await tap(t, find.text('Save backup'));
    expect(
      Backup.decode(saved!).data.current.items.single.name,
      'Old shop item',
    );
    await tap(t, find.text('Choose backup'));
    expect(find.text('Replace current data?'), findsNothing);
    pick = utf8.encode('bad');
    await tap(t, find.text('Choose backup'));
    expect(find.textContaining('unchanged'), findsOneWidget);
    final newData = Lists()..theme = 'dark';
    newData.current.name = 'After restore';
    pick = Backup.encode(newData, DateTime.now());
    await tap(t, find.text('Choose backup'));
    await tap(t, find.text('Cancel'));
    expect((await store.read()).current.items.single.name, 'Old shop item');
    await tap(t, find.text('Choose backup'));
    await tap(t, find.text('Replace and restore'));
    expect(find.text('After restore'), findsOneWidget);
    expect((await store.read()).theme, 'dark');
    expect(find.text('Old shop item'), findsNothing);
  });

  testWidgets(
    'History groups by local date, newest first, and clears independently',
    (t) async {
      final store = MemoryStore();
      final data = Lists();
      final now = DateTime.now();
      for (final (name, days, hour) in [
        ('Yesterday item', 1, 10),
        ('Late', 0, 17),
        ('Early', 0, 8),
      ]) {
        data.current.add(name);
        data.toggle(
          data.current.items.first,
          now: DateTime(now.year, now.month, now.day - days, hour),
        );
      }
      await store.save(data);
      await t.pumpWidget(Tote(store: store));
      await t.pumpAndSettle();
      await tap(t, find.byTooltip('List options'));
      await tap(t, find.text('Purchase history'));
      expect(find.textContaining('Today ·'), findsOneWidget);
      expect(find.textContaining('Yesterday ·'), findsOneWidget);
      expect(
        t.getTopLeft(find.text('Late')).dy,
        lessThan(t.getTopLeft(find.text('Early')).dy),
      );
      expect(
        t.getTopLeft(find.text('Early')).dy,
        lessThan(t.getTopLeft(find.text('Yesterday item')).dy),
      );
      await tap(t, find.byTooltip('Clear history'));
      await tap(t, find.text('Clear history'));
      final after = await store.read();
      expect(after.history, isEmpty);
      expect(after.current.done, 3);
      expect(after.current.items.every((i) => i.purchaseId == null), isTrue);
    },
  );
  testWidgets('Clear list needs confirmation and keeps purchases', (t) async {
    final store = await start(t);
    await enter(t, 'Biscuits');
    await tap(t, find.byTooltip('Buy Biscuits'));
    await tap(t, find.byTooltip('List options'));
    await tap(t, find.text('Clear list'));
    expect(
      find.textContaining('Remove 1 item from “Shopping list”'),
      findsOneWidget,
    );
    await tap(t, find.text('Cancel'));
    expect((await store.read()).current.done, 1);
    await tap(t, find.byTooltip('List options'));
    await tap(t, find.text('Clear list'));
    await tap(t, find.text('Clear list'));
    expect((await store.read()).current.items, isEmpty);
    expect((await store.read()).history, hasLength(1));
    await tap(t, find.text('Undo'));
    expect((await store.read()).current.done, 1);
  });

  testWidgets('Drag from the handle, switch sorts and reopen the list', (
    t,
  ) async {
    final store = await start(t);
    for (final name in ['Pens', 'Napkins', 'Tape']) {
      await enter(t, name);
    }
    Future<void> sort(String label) async {
      await tap(t, find.byTooltip('Sort items'));
      await tap(t, find.text(label));
    }

    await sort('Manual order');
    final handle = find.byTooltip('Drag to move Tape');
    final drag = await t.startGesture(t.getCenter(handle));
    await t.pump();
    for (var i = 0; i < 14; i++) {
      await drag.moveBy(const Offset(0, 10));
      await t.pump(const Duration(milliseconds: 16));
    }
    await drag.up();
    await t.pumpAndSettle();
    expect(
      t.getTopLeft(find.text('Tape')).dy,
      greaterThan(t.getTopLeft(find.text('Pens')).dy),
    );
    await sort('Newest first');
    expect(
      t.getTopLeft(find.text('Tape')).dy,
      lessThan(t.getTopLeft(find.text('Pens')).dy),
    );
    await sort('Manual order');
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(Tote(store: store));
    await t.pumpAndSettle();
    expect(handle, findsOneWidget);
    expect(
      t.getTopLeft(find.text('Tape')).dy,
      greaterThan(t.getTopLeft(find.text('Pens')).dy),
    );
  });

  testWidgets(
    'Save, customize and reuse a template without changing the original trip',
    (t) async {
      final store = await start(t);
      await enter(t, '2kg Ragi');
      await tap(t, find.byTooltip('Buy Ragi'));
      await tap(t, find.byTooltip('List options'));
      await tap(t, find.text('Templates'));
      await tap(t, find.text('Save current list'));
      await t.enterText(find.byType(TextFormField), 'Weekly');
      await tap(t, find.text('Save template'));
      expect((await store.read()).templates.single.done, 0);
      await tap(t, find.byTooltip('Edit Weekly'));
      await tap(t, find.text('Ragi'));
      await t.enterText(find.byType(TextFormField).at(2), '3');
      await tap(t, find.text('Save changes'));
      await tap(t, find.text('Save template'));
      await tap(t, find.text('Use template'));
      await tap(t, find.text('Create list'));
      final saved = await store.read();
      expect(saved.current.name, 'Weekly');
      expect(saved.current.items.single.amount, '3 kg');
      expect(saved.all.first.items.single.amount, '2 kg');
      expect(saved.all.first.done, 1);
      expect(saved.history, hasLength(1));
      await tap(t, find.byTooltip('Buy Ragi'));
      expect((await store.read()).templates.single.done, 0);
      await tap(t, find.text('My lists'));
      await tap(t, find.text('Templates'));
      await tap(t, find.byTooltip('Edit Weekly'));
      await tap(t, find.byTooltip('Delete template'));
      await tap(t, find.text('Delete template'));
      expect((await store.read()).templates, isEmpty);
      expect((await store.read()).all, hasLength(2));
    },
  );

  test('Ordering a group leaves other groups and bought items in place', () {
    final data = Lists();
    final list = data.current..groups.addAll(['Bakery', 'Market']);
    list.items.addAll([
      Item('Bread', group: 'Bakery'),
      Item('Peas', group: 'Market'),
      Item('Cake', group: 'Bakery'),
      Item('Rolls', group: 'Bakery'),
    ]);
    data.toggle(list.items[2]);
    list.arrange([list.items.first, list.items.last], 0, 1, data.categories);
    expect(list.ordered(data.categories).map((i) => i.name), [
      'Rolls',
      'Peas',
      'Cake',
      'Bread',
    ]);
    data.templates.add(list.freshCopy('Breakfast'));
    data.updateCategory(list.items.first.category, 'Food');
    final restored = Backup.decode(Backup.encode(data, DateTime.now())).data;
    final template = restored.templates.single;
    expect(template.items.first.category, 'Food');
    expect(template.items[2].purchaseId, isNull);
    expect(template.groups, list.groups);
    expect(template.ordered(restored.categories).first.name, 'Rolls');
    expect(restored.current.order, Order.manual);
    expect(restored.current.items.first.name, 'Bread');
    expect(restored.history, hasLength(1));
  });

  test('Old backups load with newest first while incomplete new backups are rejected', () {
    final file = jsonDecode(
      utf8.decode(Backup.encode(Lists(), DateTime.now())),
    );
    file['data'].remove('templates');
    expect(
      () => Backup.decode(utf8.encode(jsonEncode(file))),
      throwsFormatException,
    );
    file['version'] = 1;
    file['data']['lists'].first.remove('order');
    final restored = Backup.decode(utf8.encode(jsonEncode(file))).data;
    expect(restored.templates, isEmpty);
    expect(restored.current.order, Order.added);
  });

  testWidgets(
    'Blank templates keep draft groups private and support repeated use',
    (t) async {
      final store = await start(t, width: 320);
      await tap(t, find.text('My lists'));
      await tap(t, find.text('Templates'));
      await tap(t, find.text('New template'));
      await t.enterText(find.byType(TextFormField), 'Breakfast');
      await tap(t, find.text('Groups'));
      await tap(t, find.text('New group'));
      await enter(t, 'Bakery');
      await tap(t, find.text('Done'));
      await tap(t, find.text('Add item'));
      await t.enterText(find.byType(TextFormField).at(1), 'Bread');
      await tap(t, find.text('Add item').last);
      await tap(t, find.text('Save template'));
      expect((await store.read()).current.groups, isEmpty);
      expect(
        (await store.read()).templates.single.items.single.group,
        'Bakery',
      );
      await tap(t, find.byTooltip('Edit Breakfast'));
      await t.enterText(find.byType(TextFormField), 'Draft');
      await t.pageBack();
      await t.pumpAndSettle();
      expect(find.text('Breakfast'), findsOneWidget);
      await tap(t, find.text('Use template'));
      await tap(t, find.text('Create list'));
      await tap(t, find.byTooltip('Buy Bread'));
      await tap(t, find.byTooltip('List options'));
      await tap(t, find.text('Templates'));
      await tap(t, find.text('Use template'));
      await tap(t, find.text('Create list'));
      final saved = await store.read();
      expect(saved.current.name, 'Breakfast 2');
      expect(saved.current.done, 0);
      expect(saved.all[1].done, 1);
      expect(saved.history, hasLength(1));
    },
  );
}
