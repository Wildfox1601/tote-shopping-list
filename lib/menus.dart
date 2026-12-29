import 'package:material_ui/material_ui.dart';

import 'lists.dart';
import 'style.dart';

class MenuChoice<T> {
  const MenuChoice(
    this.value,
    this.icon,
    this.label, {
    this.danger = false,
    this.divider = false,
  });
  final T value;
  final IconData icon;
  final String label;
  final bool divider, danger;
}

class ToteMenu<T> extends StatelessWidget {
  const ToteMenu({
    super.key,
    required this.tooltip,
    required this.onSelected,
    required this.choices,
    this.icon,
    this.child,
    this.selected,
  });
  final String tooltip;
  final IconData? icon;
  final Widget? child;
  final ValueChanged<T> onSelected;
  final List<MenuChoice<T>> choices;
  final T? selected;

  @override
  Widget build(BuildContext context) => PopupMenuButton<T>(
    tooltip: tooltip,
    icon: icon == null ? null : Icon(icon),
    position: PopupMenuPosition.under,
    offset: const Offset(-4, 2),
    color: context.card,
    elevation: 6,
    shadowColor: const Color(0x40132920),
    surfaceTintColor: Colors.transparent,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      side: BorderSide(color: context.line),
      borderRadius: BorderRadius.circular(22),
    ),
    constraints: BoxConstraints.tightFor(
      width: MediaQuery.sizeOf(context).width.clamp(0, 272),
    ),
    onSelected: onSelected,
    itemBuilder: (ctx) => [
      for (final choice in choices) ...[
        if (choice.divider) const PopupMenuDivider(height: 13),
        PopupMenuItem<T>(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          value: choice.value,
          child: _row(ctx, choice),
        ),
      ],
    ],
    child: child,
  );

  Widget _row(BuildContext context, MenuChoice<T> choice) {
    final active = choice.value == selected;
    final accent = choice.danger ? context.danger : context.accent;
    return Semantics(
      selected: selected == null ? null : active,
      child: Ink(
        decoration: BoxDecoration(
          color: active ? context.mint : null,
          borderRadius: BorderRadius.circular(14),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: choice.danger
                    ? accent.withValues(alpha: .10)
                    : active
                    ? context.card
                    : context.mint,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(choice.icon, size: 19, color: accent),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                choice.label,
                style: font(
                  15,
                  active ? 720 : 570,
                  choice.danger || active ? accent : context.text,
                ),
              ),
            ),
            if (active) Icon(Icons.check_rounded, color: accent, size: 21),
          ],
        ),
      ),
    );
  }
}

class SortMenu extends StatelessWidget {
  const SortMenu({super.key, required this.order, required this.select});
  final Order order;
  final ValueChanged<Order> select;

  @override
  Widget build(BuildContext context) => ToteMenu<Order>(
    tooltip: 'Sort items',
    selected: order,
    onSelected: select,
    choices: const [
      MenuChoice(Order.added, Icons.schedule_rounded, 'Newest first'),
      MenuChoice(Order.manual, Icons.drag_indicator_rounded, 'Manual order'),
      MenuChoice(Order.name, Icons.sort_by_alpha_rounded, 'Name (A–Z)'),
      MenuChoice(Order.category, Icons.category_outlined, 'Category'),
    ],
    child: Container(
      margin: const EdgeInsets.symmetric(vertical: 7),
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: context.mint,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.sort_rounded, size: 18, color: context.accent),
          const SizedBox(width: 5),
          Text(switch (order) {
            Order.added => 'Sort',
            Order.name => 'A–Z',
            Order.category => 'Category',
            Order.manual => 'Manual',
          }, style: font(14, 650, context.accent)),
          const SizedBox(width: 3),
          Icon(Icons.expand_more_rounded, size: 17, color: context.accent),
        ],
      ),
    ),
  );
}

Future<bool> confirmDestructiveAction(
  BuildContext context,
  String action,
  String description,
) async {
  return await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: ctx.card,
          surfaceTintColor: Colors.transparent,
          scrollable: true,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 22,
            vertical: 24,
          ),
          icon: CircleAvatar(
            radius: 26,
            backgroundColor: ctx.danger.withValues(alpha: .11),
            child: Icon(
              Icons.warning_amber_rounded,
              color: ctx.danger,
              size: 28,
            ),
          ),
          title: Text('$action?', style: font(23, 750)),
          content: Text(
            description,
            style: font(16, 480, ctx.muted),
            textAlign: TextAlign.center,
          ),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text('Cancel', style: font(16, 640, ctx.text)),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: ctx.danger,
                foregroundColor: ctx.dark ? ink : Colors.white,
                minimumSize: const Size(100, 46),
                padding: const EdgeInsets.symmetric(horizontal: 16),
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(action),
            ),
          ],
        ),
      ) ??
      false;
}
