import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'app/theme.dart';
import 'app/theme_state.dart';
import 'core/api/api_client.dart';
import 'core/store/instance_store.dart';
import 'features/auth/auth_screen.dart';
import 'features/home_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  runApp(const ProviderScope(child: OctopApp()));
}

class OctopApp extends ConsumerStatefulWidget {
  const OctopApp({super.key});

  @override
  ConsumerState<OctopApp> createState() => _OctopAppState();
}

class _OctopAppState extends ConsumerState<OctopApp> {
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final instances = await InstanceStore.loadAll();
    if (mounted) {
      ref.read(instanceProvider.notifier).setInstances(instances);
      setState(() => _loaded = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeProvider).themeMode;
    if (!_loaded) {
      return MaterialApp(
        theme: buildLightTheme(),
        darkTheme: buildDarkTheme(),
        themeMode: themeMode,
        home: const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
      );
    }
    final hasInstance = ref.watch(instanceProvider).current != null;
    return MaterialApp(
      title: 'Octop',
      debugShowCheckedModeBanner: false,
      theme: buildLightTheme(),
      darkTheme: buildDarkTheme(),
      themeMode: themeMode,
      home: hasInstance ? const HomeShell() : const AuthScreen(),
    );
  }
}
