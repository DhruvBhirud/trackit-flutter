import 'package:flutter/material.dart';

import '../services/api_client.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/server_url_dialog.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _identifierCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _submitting = false;
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _identifierCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final cleanId = _identifierCtrl.text.trim();
    final password = _passwordCtrl.text;

    if (cleanId.isEmpty) {
      setState(() => _error = 'Please enter your username or email.');
      return;
    }
    if (password.trim().isEmpty) {
      setState(() => _error = 'Please enter your password.');
      return;
    }
    if (password != password.trim()) {
      setState(() => _error = 'Password cannot start or end with spaces.');
      return;
    }

    setState(() {
      _error = null;
      _submitting = true;
    });

    final app = AppStateScope.of(context);
    try {
      final res = await app.api.login(cleanId, password);
      await app.setAuthSession(res.accessToken, res.user);
      if (mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).pop(true);
      }
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.paddingOf(context).top;
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: const LiquidGlassAppBar(title: Text('Sign In')),
      body: LiquidGlassBackground(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(20, topPad + kToolbarHeight + 16, 20, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: LiquidGlass(
                borderRadius: 24,
                blur: 24,
                padding: const EdgeInsets.all(22),
                child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Sign in to TrackIT',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Access your shows, watchlist, community feed, and custom TMDB key.',
                  style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.rose.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.rose.withValues(alpha: 0.45)),
                    ),
                    child: Text(_error!, style: const TextStyle(fontSize: 13, color: AppColors.roseLight)),
                  ),
                ],
                const SizedBox(height: 18),
                TextField(
                  controller: _identifierCtrl,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Username or Email',
                    hintText: 'username or you@example.com',
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _passwordCtrl,
                  obscureText: _obscure,
                  onSubmitted: (_) => _submit(),
                  decoration: InputDecoration(
                    labelText: 'Password',
                    suffixIcon: IconButton(
                      onPressed: () => setState(() => _obscure = !_obscure),
                      icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: _submitting ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.indigo,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(_submitting ? 'Signing in...' : 'Sign In'),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () async {
                    final nav = Navigator.of(context);
                    final ok = await nav.push<bool>(
                      MaterialPageRoute(builder: (_) => const RegisterScreen()),
                    );
                    if (ok == true && mounted) nav.pop(true);
                  },
                  child: const Text('New to TrackIT? Create an account'),
                ),
                const SizedBox(height: 6),
                Builder(
                  builder: (ctx) {
                    final app = AppStateScope.of(ctx);
                    return TextButton.icon(
                      onPressed: () => showServerUrlDialog(ctx, app),
                      icon: const Icon(Icons.dns_outlined, size: 15, color: AppColors.textMuted),
                      label: Text(
                        'Server: ${app.apiBaseUrl}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                      ),
                    );
                  },
                ),
              ],
              ),
            ),
            ),
          ),
        ),
      ),
    );
  }
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _usernameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _displayCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _submitting = false;
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _usernameCtrl.dispose();
    _emailCtrl.dispose();
    _displayCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final cleanUsername = _usernameCtrl.text.trim();
    final cleanEmail = _emailCtrl.text.trim();
    final cleanDisplay = _displayCtrl.text.trim();
    final password = _passwordCtrl.text;

    if (cleanUsername.isEmpty) {
      setState(() => _error = 'Username cannot be empty or spaces only.');
      return;
    }
    if (!RegExp(r'^[a-zA-Z0-9_-]{3,64}$').hasMatch(cleanUsername)) {
      setState(() => _error =
          'Username must be 3-64 characters using only letters, numbers, underscores (_), or hyphens (-) with no spaces.');
      return;
    }
    if (cleanEmail.isEmpty || !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(cleanEmail)) {
      setState(() => _error = 'Please enter a valid email address without spaces.');
      return;
    }
    if (password.trim().isEmpty) {
      setState(() => _error = 'Password cannot be empty or spaces only.');
      return;
    }
    if (password != password.trim()) {
      setState(() => _error = 'Password cannot start or end with spaces.');
      return;
    }
    if (password.length < 8) {
      setState(() => _error = 'Password must be at least 8 characters long.');
      return;
    }

    setState(() {
      _error = null;
      _submitting = true;
    });

    final app = AppStateScope.of(context);
    try {
      final res = await app.api.register(
        username: cleanUsername,
        email: cleanEmail,
        password: password,
        displayName: cleanDisplay,
      );
      await app.setAuthSession(res.accessToken, res.user);
      if (mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).pop(true);
      }
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.paddingOf(context).top;
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: const LiquidGlassAppBar(title: Text('Create Account')),
      body: LiquidGlassBackground(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(20, topPad + kToolbarHeight + 16, 20, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: LiquidGlass(
                borderRadius: 24,
                blur: 24,
                padding: const EdgeInsets.all(22),
                child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Create your TrackIT account',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Start tracking episodes, movies, and ratings.',
                  style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.rose.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.rose.withValues(alpha: 0.45)),
                    ),
                    child: Text(_error!, style: const TextStyle(fontSize: 13, color: AppColors.roseLight)),
                  ),
                ],
                const SizedBox(height: 16),
                TextField(
                  controller: _usernameCtrl,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(labelText: 'Username', hintText: 'username'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(labelText: 'Email', hintText: 'you@example.com'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _displayCtrl,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(labelText: 'Display Name (optional)'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _passwordCtrl,
                  obscureText: _obscure,
                  onSubmitted: (_) => _submit(),
                  decoration: InputDecoration(
                    labelText: 'Password (min 8 chars)',
                    suffixIcon: IconButton(
                      onPressed: () => setState(() => _obscure = !_obscure),
                      icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: _submitting ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.indigo,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(_submitting ? 'Creating account...' : 'Create Account'),
                ),
                const SizedBox(height: 10),
                Builder(
                  builder: (ctx) {
                    final app = AppStateScope.of(ctx);
                    return TextButton.icon(
                      onPressed: () => showServerUrlDialog(ctx, app),
                      icon: const Icon(Icons.dns_outlined, size: 15, color: AppColors.textMuted),
                      label: Text(
                        'Server: ${app.apiBaseUrl}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                      ),
                    );
                  },
                ),
              ],
              ),
            ),
            ),
          ),
        ),
      ),
    );
  }
}
