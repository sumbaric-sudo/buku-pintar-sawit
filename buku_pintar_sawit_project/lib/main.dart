import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'data/local_db.dart';
import 'theme/field_theme.dart';
import 'ui/home_shell.dart';
import 'ui/onboarding_screen.dart';

const String kSupabaseUrl = String.fromEnvironment('SUPABASE_URL');
const String kSupabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (kSupabaseUrl.isNotEmpty && kSupabaseAnonKey.isNotEmpty) {
    try {
      await Supabase.initialize(
        url: kSupabaseUrl,
        anonKey: kSupabaseAnonKey,
      );
    } catch (_) {
      // Tetap lanjut berjalan dalam mode offline lokal penuh
    }
  }

  runApp(const BukuPintarSawitApp());
}

class BukuPintarSawitApp extends StatelessWidget {
  const BukuPintarSawitApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Buku Pintar Sawit',
      debugShowCheckedModeBanner: false,
      theme: FieldTheme.build(),
      home: const _RootGate(),
    );
  }
}

class _RootGate extends StatefulWidget {
  const _RootGate();

  @override
  State<_RootGate> createState() => _RootGateState();
}

class _RootGateState extends State<_RootGate> {
  FarmBlockModel? _block;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadBlock();
  }

  Future<void> _loadBlock() async {
    final b = await LocalDatabase.instance.getFirstBlock();
    if (!mounted) return;
    setState(() {
      _block = b;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (_block == null) {
      return BlockOnboardingScreen(onSaved: _loadBlock);
    }
    return HomeShell(
      block: _block!,
      onBlockUpdated: _loadBlock,
    );
  }
}
