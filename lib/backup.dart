import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'catalog.dart';
import 'lists.dart';
import 'style.dart';

/// Portable, user-selected local documents. No file access outside the picker.
class Backup {
  static const channel = MethodChannel('tote/storage');
  static const maxBytes = 32 * 1024 * 1024;

  static Uint8List encode(Lists data, DateTime created) {
    final bytes = utf8.encode(
      jsonEncode({
        'format': 'tote-backup',
        'version': 2,
        'created': created.toUtc().toIso8601String(),
        'data': data,
      }),
    );
    if (bytes.length > maxBytes) throw PlatformException(code: 'size');
    return bytes;
  }

  static ({Lists data, DateTime created}) decode(Uint8List bytes) {
    if (bytes.length > maxBytes) throw PlatformException(code: 'size');
    try {
      final file = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
      if (file['format'] != 'tote-backup' ||
          !const {1, 2}.contains(file['version'])) {
        throw const FormatException();
      }
      final created = DateTime.parse(file['created']).toLocal();
      final payload = file['data'] as Map<String, dynamic>;
      for (final field in [
        'history',
        'lists',
        'categories',
        'shortcuts',
        if (file['version'] == 2) 'templates',
      ]) {
        if (payload[field] is! List) throw const FormatException();
      }
      if (payload['theme'] is! String) throw const FormatException();
      // Restore only complete snapshots. Local pre-1.2 migration defaults
      // should never silently fill in missing sections of an exported file.
      void checkItem(Map<String, dynamic> item) {
        for (final key in ['unit', 'art', 'group', 'category']) {
          if (item[key] is! String) throw const FormatException();
        }
      }

      for (final list in [...payload['lists'], ...?payload['templates']]) {
        if (file['version'] == 2 && list['order'] is! String) {
          throw const FormatException();
        }
        if (list['groups'] is! List ||
            list['grouped'] is! bool ||
            list['target'] is! String ||
            (list['target'] != '' &&
                !list['groups'].contains(list['target']))) {
          throw const FormatException();
        }
        for (final item in list['items']) {
          checkItem(item);
        }
      }
      for (final entry in payload['history']) {
        if (!entry.containsKey('at')) throw const FormatException();
        checkItem(entry['item']);
      }
      for (final shortcut in payload['shortcuts']) {
        checkItem(shortcut);
      }
      final data = Lists.fromJson(payload);
      _validate(data);
      return (data: data, created: created);
    } catch (_) {
      throw const FormatException('Invalid or unsupported Tote backup');
    }
  }

  static void _validate(Lists data) {
    void require(bool condition) {
      if (!condition) throw const FormatException();
    }

    void names(Iterable<String> names) {
      final keys = <String>{};
      for (final name in names) {
        require(
          name.trim().isNotEmpty &&
              !name.contains('\u0000') &&
              keys.add(keyFor(name)),
        );
      }
    }

    void item(Item value) {
      require(
        value.name.trim().isNotEmpty &&
            value.quantity.isFinite &&
            value.quantity > 0 &&
            units.contains(value.unit),
      );
      require(
        value.art.isEmpty ||
            productsById.containsKey(value.art) ||
            (value.art.startsWith('symbol:') &&
                value.art.substring(7).characters.length == 1),
      );
    }

    require(ThemeMode.values.any((t) => t.name == data.theme));
    names(data.categories);
    require(data.categories.contains(other));
    names(data.all.map((l) => l.name));
    names(data.templates.map((l) => l.name));
    for (final template in data.templates) {
      require(template.done == 0);
    }
    names(data.shortcuts.map((s) => s.name));
    for (final shortcut in data.shortcuts) {
      item(shortcut);
      require(
        !shortcut.bought &&
            shortcut.purchaseId == null &&
            shortcut.group.isEmpty &&
            data.categories.contains(shortcut.category),
      );
    }
    final ids = <int>{};
    for (final purchase in data.history) {
      require(
        purchase.id > 0 &&
            purchase.id < 0x7fffffffffffffff &&
            ids.add(purchase.id),
      );
      require(purchase.listName.trim().isNotEmpty && purchase.item.bought);
      item(purchase.item);
    }
    for (final list in data.all.followedBy(data.templates)) {
      names(list.groups);
      for (final entry in list.items) {
        item(entry);
        require(data.categories.contains(entry.category));
        require(entry.group.isEmpty || list.groups.contains(entry.group));
        require(
          entry.purchaseId == null ||
              (entry.bought && ids.remove(entry.purchaseId)),
        );
      }
    }
  }
}

class BackupPage extends StatefulWidget {
  const BackupPage({super.key, required this.data, required this.store});
  final Lists data;
  final ListStore store;
  @override
  State<BackupPage> createState() => _BackupPageState();
}

String _summary(Lists data) {
  String count(int n, String noun) => '$n $noun${n == 1 ? '' : 's'}';
  return [
    count(data.all.length, 'list'),
    count(data.templates.length, 'template'),
    count(data.shortcuts.length, 'shortcut'),
    count(data.history.length, 'purchase'),
  ].join(' · ');
}

class _BackupPageState extends State<BackupPage> {
  bool busy = false;
  bool reviewing = false;
  String? message;
  bool failed = false;

  Future<void> run(bool restoring) async {
    if (busy) return;
    setState(() {
      busy = true;
      message = null;
      failed = false;
    });
    try {
      if (!restoring) {
        final now = DateTime.now();
        final timestamp = now
            .toIso8601String()
            .substring(0, 19)
            .replaceAll(':', '-');
        final ok = await Backup.channel.invokeMethod<bool>('export', {
          'name': 'Tote-$timestamp.json',
          'bytes': Backup.encode(widget.data, now),
        });
        if (ok == true) message = 'Backup saved to the selected location.';
        return;
      }
      final bytes = await Backup.channel.invokeMethod<Uint8List>('import');
      if (bytes == null || !mounted) return;
      final backup = Backup.decode(bytes);
      final date = MaterialLocalizations.of(context)
          .formatShortDate(backup.created);
      setState(() => reviewing = true);
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Replace current data?'),
          content: Text(
            'Backup from $date\n\n${_summary(backup.data)}\n\nRestoring replaces all lists, templates, history and settings on this device. This cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(
                'Replace and restore',
                style: TextStyle(color: ctx.danger),
              ),
            ),
          ],
        ),
      );
      if (!mounted) return;
      setState(() => reviewing = false);
      if (confirmed != true) return;
      // Only replace the active in-memory state after the atomic write succeeds.
      await widget.store.save(backup.data);
      if (mounted) Navigator.pop(context, backup.data);
    } on FormatException {
      failed = true;
      message =
          'This file is not a supported Tote backup. Your data is unchanged.';
    } on PlatformException catch (error) {
      failed = true;
      message = error.code == 'size'
          ? 'Backups must be 32 MB or smaller.'
          : 'Couldn’t access the document. Try another local location.';
    } catch (_) {
      failed = true;
      message = restoring
          ? 'Restore failed. Your current data is unchanged.'
          : 'Couldn’t save the backup. Please try again.';
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
          reviewing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: Scaffold(
      appBar: AppBar(title: Text('Backup and restore', style: font(21, 740))),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 580),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: context.mint,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.folder_copy_outlined,
                        color: context.accent,
                        size: 34,
                      ),
                      const SizedBox(height: 18),
                      Text('Your data on this device', style: font(19, 710)),
                      const SizedBox(height: 8),
                      Text(
                        _summary(widget.data),
                        style: font(14, 520, context.muted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 26),
                Text('Create a backup', style: font(19, 690)),
                const SizedBox(height: 9),
                Text(
                  'Save all lists, templates, groups, shortcuts, categories, purchase history and settings in one JSON file. The file is unencrypted. Choose a private local folder.',
                  style: font(15, 450, context.muted),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: busy ? null : () => run(false),
                  icon: const Icon(Icons.save_alt_rounded),
                  label: const Text('Save backup'),
                ),
                const SizedBox(height: 24),
                Text('Restore a backup', style: font(19, 690)),
                const SizedBox(height: 9),
                Text(
                  'Select a Tote backup to review before replacing your data. Save a copy of your current data first if you want to keep it.',
                  style: font(15, 450, context.muted),
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(48, 52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: busy ? null : () => run(true),
                  icon: const Icon(Icons.folder_open_rounded),
                  label: const Text('Choose backup'),
                ),
                const SizedBox(height: 18),
                if (busy && !reviewing) const LinearProgressIndicator(),
                if (message != null)
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      message!,
                      style: font(
                        15,
                        580,
                        failed ? context.danger : context.accent,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
