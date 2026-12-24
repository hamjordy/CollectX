// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../theme/collectx_colors.dart';

class CollectXAuthGate extends StatelessWidget {
  const CollectXAuthGate({super.key, required this.homeBuilder, required this.offlineBuilder});
  final WidgetBuilder homeBuilder;
  final WidgetBuilder offlineBuilder;

  @override
  Widget build(BuildContext context) {
    final client = Supabase.instance.client;
    return StreamBuilder<AuthState>(
      stream: client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        if (client.auth.currentSession != null) {
          return homeBuilder(context);
        }
        return CollectXSignInPage(homeBuilder: homeBuilder, offlineBuilder: offlineBuilder);
      },
    );
  }
}

class CollectXSignInPage extends StatefulWidget {
  const CollectXSignInPage({super.key, required this.homeBuilder, required this.offlineBuilder});
  final WidgetBuilder homeBuilder;
  final WidgetBuilder offlineBuilder;

  @override
  State<CollectXSignInPage> createState() => _CollectXSignInPageState();
}

class _CollectXSignInPageState extends State<CollectXSignInPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _register = false;
  bool _busy = false;
  String? _message;
  bool _isError = false;

  Future<void> _submit() async {
    final email = _email.text.trim();
    final password = _password.text;
    if (email.isEmpty || !email.contains('@') || password.length < 8) {
      setState(() {
        _isError = true;
        _message = 'Enter a valid email address and a password of at least 8 characters.';
      });
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final auth = Supabase.instance.client.auth;
      if (_register) {
        final response = await auth.signUp(email: email, password: password);
        if (response.session == null && mounted) {
          setState(() {
            _isError = false;
            _message = 'Account created. Check your email to confirm your address, then sign in.';
            _register = false;
          });
        }
      } else {
        await auth.signInWithPassword(email: email, password: password);
      }
    } on AuthException catch (error) {
      if (mounted) {
        setState(() {
          _isError = true;
          _message = error.message;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isError = true;
          _message = 'Could not connect to CollectX. Check your connection and try again.';
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _continueOffline() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: widget.offlineBuilder),
    );
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: CollectXColors.midnight,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(Icons.close_rounded, size: 64, color: CollectXColors.cyan),
                    const SizedBox(height: 12),
                    const Text('WELCOME TO COLLECTX', textAlign: TextAlign.center,
                        style: TextStyle(color: CollectXColors.white, fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: 1.4)),
                    const SizedBox(height: 8),
                    const Text('Sign in to unlock catalogue access and keep your account ready for cloud sync.',
                        textAlign: TextAlign.center, style: TextStyle(color: CollectXColors.muted, height: 1.45)),
                    const SizedBox(height: 28),
                    TextField(controller: _email, keyboardType: TextInputType.emailAddress, autofillHints: const [AutofillHints.email],
                        decoration: const InputDecoration(labelText: 'Email address', filled: true)),
                    const SizedBox(height: 12),
                    TextField(controller: _password, obscureText: true, autofillHints: const [AutofillHints.password],
                        decoration: const InputDecoration(labelText: 'Password (min. 8 characters)', filled: true),
                        onSubmitted: (_) => _busy ? null : _submit()),
                    const SizedBox(height: 18),
                    FilledButton(
                      onPressed: _busy ? null : _submit,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        child: _busy ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : Text(_register ? 'Create account' : 'Sign in'),
                      ),
                    ),
                    TextButton(
                      onPressed: _busy ? null : () => setState(() { _register = !_register; _message = null; }),
                      child: Text(_register ? 'Already have an account? Sign in' : 'New to CollectX? Create an account'),
                    ),
                    if (_message != null) ...[
                      const SizedBox(height: 8),
                      Text(_message!, textAlign: TextAlign.center,
                          style: TextStyle(color: _isError ? const Color(0xFFFF8A80) : CollectXColors.cyan)),
                    ],
                    const SizedBox(height: 18),
                    OutlinedButton.icon(
                      onPressed: _busy ? null : _continueOffline,
                      icon: const Icon(Icons.offline_bolt_outlined),
                      label: const Text('Continue offline'),
                    ),
                    const SizedBox(height: 8),
                    const Text('Offline mode keeps your saved collection on this device. Catalogue search requires a signed-in account.',
                        textAlign: TextAlign.center, style: TextStyle(color: CollectXColors.muted, fontSize: 11)),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}
