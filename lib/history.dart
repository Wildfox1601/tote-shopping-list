import 'package:material_ui/material_ui.dart';

import 'lists.dart';
import 'style.dart';

class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key, required this.data, required this.onClear});
  final Lists data;
  final VoidCallback onClear;

  Future<void> clear(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear purchase history?'),
        content: const Text(
          'This will erase all recorded purchases and reset Frequent in Quick add. Your shopping lists and saved shortcuts will stay the same.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Clear history', style: TextStyle(color: ctx.danger)),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      onClear();
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final history = List<Purchase>.of(data.history);
    final local = MaterialLocalizations.of(context);
    final now = DateTime.now();
    final yesterday = DateTime(now.year, now.month, now.day - 1);
    String dayLabel(DateTime? day) {
      if (day == null) return 'Before this update';
      final date = local.formatMediumDate(day);
      if (DateUtils.isSameDay(now, day)) return 'Today · $date';
      if (DateUtils.isSameDay(yesterday, day)) return 'Yesterday · $date';
      return day.year == now.year ? date : '$date, ${day.year}';
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Purchase history', style: font(21, 730)),
        actions: [
          if (history.isNotEmpty)
            IconButton(
              tooltip: 'Clear history',
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: () => clear(context),
            ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 580),
            child: history.isEmpty
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.history_rounded,
                        size: 50,
                        color: context.accent,
                      ),
                      const SizedBox(height: 16),
                      Text('No purchases yet', style: font(22, 720)),
                      Padding(
                        padding: const EdgeInsets.all(14),
                        child: Text(
                          'Check off items while you shop to record them here.',
                          textAlign: TextAlign.center,
                          style: font(15, 480, context.muted),
                        ),
                      ),
                    ],
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
                    itemCount: history.length,
                    itemBuilder: (context, i) {
                      final p = history[i], item = p.item;
                      final first =
                          i == 0 ||
                          !DateUtils.isSameDay(history[i - 1].at, p.at);
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (first)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(2, 21, 0, 12),
                              child: Text(
                                dayLabel(p.at),
                                style: font(17, 700, context.accent),
                              ),
                            ),
                          Container(
                            margin: const EdgeInsets.only(bottom: 7),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 13,
                              vertical: 14,
                            ),
                            decoration: BoxDecoration(
                              color: context.card,
                              border: Border.all(color: context.line),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Row(
                              children: [
                                productArt(item.art, 41),
                                const SizedBox(width: 12),
                                Expanded(
                                  flex: 2,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(item.name, style: font(16, 660)),
                                      const SizedBox(height: 3),
                                      Text(
                                        [
                                          p.listName,
                                          if (item.group.isNotEmpty) item.group,
                                        ].join(' · '),
                                        style: font(13, 460, context.muted),
                                      ),
                                      if (item.note.isNotEmpty)
                                        Text(
                                          item.note,
                                          style: font(13, 460, context.muted),
                                        ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Align(
                                    alignment: Alignment.centerRight,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          item.amount,
                                          style: font(15, 670, context.accent),
                                          textAlign: TextAlign.right,
                                        ),
                                        if (p.at != null) ...[
                                          const SizedBox(height: 3),
                                          Text(
                                            local.formatTimeOfDay(
                                              TimeOfDay.fromDateTime(p.at!),
                                              alwaysUse24HourFormat:
                                                  MediaQuery.alwaysUse24HourFormatOf(
                                                    context,
                                                  ),
                                            ),
                                            style: font(13, 480, context.muted),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
          ),
        ),
      ),
    );
  }
}
