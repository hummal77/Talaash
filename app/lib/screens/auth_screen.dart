import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state.dart';
import '../theme.dart';
import '../widgets/common.dart';

class AuthScreen extends StatefulWidget {
  final String role;
  const AuthScreen({super.key, required this.role});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();
  final _academy = TextEditingController();
  bool _signUp = true;
  bool _hide = true;
  String? _error;

  bool get _isAcademy => widget.role == 'academy';

  @override
  void dispose() {
    for (final c in [_email, _password, _name, _academy]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _error = null);
    if (!_form.currentState!.validate()) return;
    final s = context.read<AppState>();
    try {
      if (_signUp) {
        await s.signUp(_email.text, _password.text, _name.text, widget.role, _isAcademy ? _academy.text.trim() : null);
      } else {
        await s.signIn(_email.text, _password.text);
      }
      if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
    } catch (e) {
      setState(() => _error = '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: MaxWidth(
          width: 480,
          child: Form(
            key: _form,
            child: ListView(padding: const EdgeInsets.fromLTRB(24, 0, 24, 24), children: [
              Text(_signUp ? (_isAcademy ? 'Register your academy' : 'Create your player account') : 'Welcome back',
                  style: text.headlineSmall),
              const SizedBox(height: 6),
              Text(
                  _isAcademy
                      ? 'Find scored, verified fast bowlers from every district.'
                      : 'Free forever. Your videos stay private until you are scored.',
                  style: text.bodySmall),
              const SizedBox(height: 20),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: true, label: Text('Create account')),
                  ButtonSegment(value: false, label: Text('Sign in')),
                ],
                selected: {_signUp},
                onSelectionChanged: (v) => setState(() {
                  _signUp = v.first;
                  _error = null;
                }),
                showSelectedIcon: false,
              ),
              const SizedBox(height: 20),
              if (_signUp) ...[
                TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  decoration: field(_isAcademy ? 'Your name (coach)' : 'Full name', icon: Icons.person_rounded),
                  validator: (v) => (v ?? '').trim().length < 3 ? 'Enter your name' : null,
                ),
                const SizedBox(height: 14),
                if (_isAcademy) ...[
                  TextFormField(
                    controller: _academy,
                    textCapitalization: TextCapitalization.words,
                    decoration: field('Academy name', icon: Icons.school_rounded),
                    validator: (v) => (v ?? '').trim().length < 3 ? 'Enter the academy name' : null,
                  ),
                  const SizedBox(height: 14),
                ],
              ],
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                decoration: field('Email', icon: Icons.mail_rounded),
                validator: (v) => RegExp(r'^\S+@\S+\.\S+$').hasMatch((v ?? '').trim()) ? null : 'Enter a valid email',
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _password,
                obscureText: _hide,
                decoration: field('Password', icon: Icons.lock_rounded).copyWith(
                  suffixIcon: IconButton(
                    icon: Icon(_hide ? Icons.visibility_rounded : Icons.visibility_off_rounded),
                    onPressed: () => setState(() => _hide = !_hide),
                  ),
                ),
                validator: (v) => (v ?? '').length < 6 ? 'At least 6 characters' : null,
                onFieldSubmitted: (_) => _submit(),
              ),
              if (_error != null) ...[
                const SizedBox(height: 16),
                Banner2(icon: Icons.info_rounded, text: _error!, color: Brand.work),
              ],
              const SizedBox(height: 24),
              BusyButton(label: _signUp ? 'Create account' : 'Sign in', onPressed: _submit),
            ]),
          ),
        ),
      ),
    );
  }
}
