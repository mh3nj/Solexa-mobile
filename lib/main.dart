import 'package:flutter/material.dart';
import 'screens/shell_screen.dart';
import 'state/solexa_store.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = SolexaStore();
  await store.hydratePreferences();
  runApp(SolexaMobileApp(store: store));
}

class SolexaMobileApp extends StatelessWidget {
  const SolexaMobileApp({super.key, required this.store});

  final SolexaStore store;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        return MaterialApp(
          title: 'SOLEXA Mobile',
          debugShowCheckedModeBanner: false,
          theme: store.activeTheme.toMaterialTheme(),
          home: SolexaShellScreen(store: store),
        );
      },
    );
  }
}
