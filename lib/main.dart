import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'src/state/store.dart';
import 'src/ui/shell.dart';
import 'src/ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Edge to edge: the app draws behind the status and navigation bars.
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  final store = await AppStore.load();
  runApp(StoreScope(store: store, child: const MnemonicaApp()));
}

class MnemonicaApp extends StatelessWidget {
  const MnemonicaApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Mnemonica',
    debugShowCheckedModeBanner: false,
    theme: buildTheme(Brightness.light),
    darkTheme: buildTheme(Brightness.dark),
    home: const Shell(),
  );
}
