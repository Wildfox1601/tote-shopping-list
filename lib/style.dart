import 'package:material_ui/material_ui.dart';

const green = Color(0xff14634a);
const ink = Color(0xff19372e);
const paper = Color(0xfffaf9f4);
const darkPaper = Color(0xff101c19);
const bright = Color(0xff90dfb5);

extension Palette on BuildContext {
  bool get dark => Theme.of(this).brightness == Brightness.dark;
  Color get card => dark ? const Color(0xff1d2e29) : Colors.white;
  Color get accent => dark ? bright : green;
  Color get muted => dark ? const Color(0xffb2c4bc) : const Color(0xff63716b);
  Color get line => dark ? const Color(0xff34473f) : const Color(0xffe7e6dc);
  Color get mint => dark ? const Color(0xff294939) : const Color(0xffe8f3e9);
  Color get danger => dark ? const Color(0xffffaaa3) : const Color(0xffb4382e);
  Color get text => dark ? const Color(0xffedf8f2) : ink;
}

TextStyle font(double size, int weight, [Color? color]) => TextStyle(
  fontFamily: 'Adwaita',
  fontSize: size,
  fontVariations: [FontVariation('wght', weight.toDouble())],
  color: color,
  letterSpacing: size >= 20 ? -0.8 : -0.25,
  height: 1.24,
);

ThemeData toteTheme(bool dark) {
  final bg = dark ? darkPaper : paper;
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: BorderSide(
      color: dark ? const Color(0xff40554c) : const Color(0xffdeded6),
    ),
  );
  final scheme = ColorScheme.fromSeed(
    seedColor: green,
    brightness: dark ? Brightness.dark : Brightness.light,
    primary: dark ? bright : green,
    onPrimary: dark ? ink : Colors.white,
    surface: bg,
    onSurface: dark ? const Color(0xffedf8f2) : ink,
  );
  return ThemeData(
    fontFamily: 'Adwaita',
    colorScheme: scheme,
    scaffoldBackgroundColor: bg,
    iconTheme: IconThemeData(color: scheme.onSurface),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark ? const Color(0xff1d2e29) : Colors.white,
      border: border,
      enabledBorder: border,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 52),
        textStyle: font(16, 700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: dark ? const Color(0xff354a40) : ink,
      contentTextStyle: font(14, 500, Colors.white),
      actionTextColor: const Color(0xffb6edc3),
    ),
  );
}

Widget productArt(String id, double size) {
  if (id.isEmpty) {
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: const Color(0xffe8f3e9),
      child: Icon(Icons.shopping_bag_outlined, size: size * .6, color: green),
    );
  }
  if (id.startsWith('symbol:')) {
    return SizedBox.square(
      dimension: size,
      child: FittedBox(child: Text(id.substring(7))),
    );
  }
  return Image.asset(
    'assets/$id.png',
    width: size,
    height: size,
    excludeFromSemantics: true,
  );
}

class StepperButtons extends StatelessWidget {
  const StepperButtons({
    super.key,
    required this.value,
    required this.onChange,
  });
  final num value;
  final ValueChanged<num> onChange;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      IconButton(
        tooltip: 'Decrease quantity',
        onPressed: value > 1 ? () => onChange(value - 1) : null,
        icon: const Icon(Icons.remove_rounded, size: 19),
      ),
      Text('${value.toInt()}', style: font(16, 650)),
      IconButton(
        tooltip: 'Increase quantity',
        onPressed: () => onChange(value + 1),
        icon: const Icon(Icons.add_rounded, size: 19),
      ),
    ],
  );
}

Widget chip(
  BuildContext context,
  String label,
  bool selected,
  VoidCallback press,
) => Padding(
  padding: const EdgeInsets.only(right: 7),
  child: TextButton(
    onPressed: press,
    style: TextButton.styleFrom(
      backgroundColor: selected ? context.accent : context.card,
      side: BorderSide(color: selected ? context.accent : context.line),
      padding: const EdgeInsets.symmetric(horizontal: 15),
      minimumSize: const Size(50, 38),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    ),
    child: Text(
      label,
      style: font(
        14,
        600,
        selected ? (context.dark ? ink : Colors.white) : context.muted,
      ),
    ),
  ),
);
