import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/config.dart';
import '../auth/auth_service.dart';
import '../learning/learn_screen.dart';
import '../writing/writing_start_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.loadHealth});

  /// How to get the server status. Real app: null → asks the backend.
  /// Tests: pass a fake function, so no real network is used.
  final Future<Map<String, dynamic>> Function()? loadHealth;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _status = 'Checking…';
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _checkBackend(); // runs once when the screen opens
  }

  Future<void> _checkBackend() async {
    setState(() => _loading = true);
    try {
      final load = widget.loadHealth ?? () => ApiClient.instance.get('/health');
      final health = await load();
      if (!mounted) return;                      // screen closed (e.g. logged out) meanwhile
      setState(
        () => _status =
            'Server: ${health['status']}\n'
            'Database: ${health['database']}\n'
            'LanguageTool: ${health['languagetool']}',
      );
    } on ApiException catch (error) {
      if (mounted) setState(() => _status = error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _logout() async {
    try {
      await AuthService.instance.signOut();      // AuthGate sees "no session" → shows Login
    } on AuthFailure catch (failure) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(failure.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bolo Fluent'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Log out',
            onPressed: _logout,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Hello! 👋',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 24),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: _loading ? const LinearProgressIndicator() : Text(_status),
              ),
            ),
            const SizedBox(height: 4),
            Text('Server address: $apiBaseUrl', style: const TextStyle(fontSize: 12)),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _loading ? null : _checkBackend,
              icon: const Icon(Icons.refresh),
              label: const Text('Check again'),
            ),
            const SizedBox(height: 24),

            // Writing practice (Step 14B)
            FilledButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const WritingStartScreen()),
              ),
              icon: const Icon(Icons.edit_note),
              label: const Text('Writing practice'),
            ),
            const SizedBox(height: 8),

            // Learn (Step 18A)
            FilledButton.tonalIcon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const LearnScreen()),
              ),
              icon: const Icon(Icons.school),
              label: const Text('Learn'),
            ),
          ],
        ),
      ),
    );
  }
}