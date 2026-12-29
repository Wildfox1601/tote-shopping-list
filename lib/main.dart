import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'lists.dart';
import 'shopping.dart';
import 'style.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const Tote());
}

class Tote extends StatefulWidget {
  const Tote({super.key, this.store});
  final ListStore? store;
  @override
  State<Tote> createState() => _ToteState();
}

class _ToteState extends State<Tote> {
  ThemeMode mode = ThemeMode.light;
  void applyTheme(String name) {
    final next = ThemeMode.values.byName(name);
    if (mounted && mode != next) setState(() => mode = next);
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Tote',
    debugShowCheckedModeBanner: false,
    theme: toteTheme(false),
    darkTheme: toteTheme(true),
    themeMode: mode,
    home: _Startup(store: widget.store, applyTheme: applyTheme),
  );
}

class _Startup extends StatefulWidget {
  const _Startup({this.store, required this.applyTheme});
  final ValueChanged<String> applyTheme;
  final ListStore? store;
  @override
  State<_Startup> createState() => _StartupState();
}

class _StartupState extends State<_Startup> {
  late ListStore store;
  late Future<Lists> initial = load();

  Future<Lists> load() async {
    store =
        widget.store ??
        ListStore(
          Directory(
            (await const MethodChannel('tote/storage')
                .invokeMethod<String>('directory'))!,
          ),
        );
    final data = await store.read();
    if (mounted) widget.applyTheme(data.theme);
    return data;
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Lists>(
    future: initial,
    builder: (context, snapshot) {
      if (snapshot.hasData) {
        return ShoppingScreen(
          applyTheme: widget.applyTheme,
          lists: snapshot.requireData,
          store: store,
        );
      }
      return Scaffold(
        body: Center(
          child: snapshot.hasError
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Couldn’t open your lists.'),
                    TextButton(
                      onPressed: () => setState(() => initial = load()),
                      child: const Text('Try again'),
                    ),
                  ],
                )
              : const CircularProgressIndicator(),
        ),
      );
    },
  );
}
