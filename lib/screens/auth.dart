import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../auth.dart' show AuthResult;
import '../data.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/layout.dart';
import '../widgets/product_art.dart';

/// Opens the sign-in screen. Resolves to `true` when the shopper signed in
/// (or, from checkout, chose to continue as a guest).
Future<bool?> openAuth(BuildContext context, {bool forCheckout = false}) =>
    Navigator.of(context).push<bool>(
      constrainedRoute<bool>(AuthScreen(forCheckout: forCheckout), maxWidth: 1040),
    );

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, this.forCheckout = false});
  final bool forCheckout;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  static final _emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _signUp = false;
  bool _obscure = true;
  bool _busy = false;
  bool _closing = false;
  String? _error;
  AppState? _app;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_app == null) {
      _app = AppScope.of(context);
      _app!.auth.user.addListener(_onUser);
    }
  }

  // Safety net: if the session becomes signed-in while idle (restored session,
  // or a stalled follow-up call), close the screen instead of leaving it stuck.
  void _onUser() {
    final u = _app?.auth.user.value;
    if (u != null && mounted && !_busy && !_closing) _complete(u.displayName);
  }

  void _complete(String name) {
    _closing = true;
    toast(context, name.isEmpty ? 'Signed in' : 'Welcome, $name', icon: Icons.waving_hand_rounded);
    Navigator.of(context).pop(true);
  }

  @override
  void dispose() {
    _app?.auth.user.removeListener(_onUser);
    _name.dispose();
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  void _setMode(bool signUp) {
    if (signUp == _signUp) return;
    setState(() {
      _signUp = signUp;
      _error = null;
    });
    _form.currentState?.reset();
  }

  void _finish(AuthResult r) {
    if (r.ok) {
      if (!_closing) _complete(AppScope.of(context).auth.user.value?.displayName ?? '');
    } else {
      setState(() => _error = r.error);
    }
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_form.currentState!.validate()) return;
    final auth = AppScope.of(context).auth;
    setState(() {
      _busy = true;
      _error = null;
    });
    final r = _signUp
        ? await auth.signUp(_name.text, _email.text, _pass.text)
        : await auth.signIn(_email.text, _pass.text);
    if (!mounted) return;
    setState(() => _busy = false);
    _finish(r);
  }

  Future<void> _google() async {
    final auth = AppScope.of(context).auth;
    setState(() {
      _busy = true;
      _error = null;
    });
    final r = await auth.signInWithGoogle();
    if (!mounted) return;
    setState(() => _busy = false);
    _finish(r);
  }

  Future<void> _forgot() async {
    final email = _email.text.trim();
    if (!_emailRe.hasMatch(email)) {
      setState(() => _error = 'Enter your email above first, then tap “Forgot password?”.');
      return;
    }
    final auth = AppScope.of(context).auth;
    setState(() {
      _busy = true;
      _error = null;
    });
    final r = await auth.sendPasswordReset(email);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = r.error;
    });
    if (r.ok) toast(context, 'Reset link sent to $email', icon: Icons.mark_email_read_rounded);
  }

  void _guest() {
    AppScope.of(context).guestCheckout = true;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        child: LayoutBuilder(builder: (context, c) {
          final wide = c.maxWidth >= 820;
          final panel = _formPanel(context, wide);
          if (!wide) return panel;
          return Padding(
            padding: const EdgeInsets.all(20),
            child: Row(children: [
              const Expanded(child: _BrandPanel()),
              Expanded(child: panel),
            ]),
          );
        }),
      ),
    );
  }

  Widget _formPanel(BuildContext context, bool wide) {
    final p = context.pal;
    final auth = AppScope.of(context).auth;
    final enabled = auth.available && !_busy;

    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        child: Row(children: [
          RoundIconButton(
              icon: Icons.close_rounded,
              semanticLabel: 'Close',
              onTap: () => Navigator.of(context).pop(false)),
          const Spacer(),
        ]),
      ),
      Expanded(
        child: Center(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: _form,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  if (!wide) ...[
                    Row(children: [
                      Container(
                        width: 44,
                        height: 44,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          gradient: LinearGradient(colors: [p.accent, p.accent2]),
                        ),
                        child: Text('GM',
                            style: TextStyle(
                                color: p.onAccent, fontWeight: FontWeight.w800, fontSize: 17)),
                      ),
                      const SizedBox(width: 12),
                      const Text('Gadget Mobile',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                    ]),
                    const SizedBox(height: 26),
                  ],
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 260),
                    layoutBuilder: (cur, prev) => Stack(
                      alignment: Alignment.topLeft,
                      children: [...prev, if (cur != null) cur],
                    ),
                    transitionBuilder: (child, anim) => FadeTransition(
                      opacity: anim,
                      child: SlideTransition(
                        position: Tween(begin: const Offset(0, 0.12), end: Offset.zero)
                            .animate(anim),
                        child: child,
                      ),
                    ),
                    child: Column(
                      key: ValueKey(_signUp),
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_signUp ? 'Create your account' : 'Welcome back',
                            style: const TextStyle(
                                fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: -0.8)),
                        const SizedBox(height: 6),
                        Text(
                          widget.forCheckout
                              ? 'Sign in to place your order and track it later.'
                              : (_signUp
                                  ? 'Track orders, save your wishlist and check out faster.'
                                  : 'Sign in to see your orders and wishlist.'),
                          style: TextStyle(color: p.muted, height: 1.4),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  if (!auth.available) ...[const _SetupNotice(), const SizedBox(height: 16)],
                  _ModeSwitch(signUp: _signUp, onChanged: _setMode),
                  const SizedBox(height: 18),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    alignment: Alignment.topCenter,
                    child: _signUp
                        ? Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: AppTextField(
                              controller: _name,
                              label: 'Full name',
                              icon: Icons.person_outline_rounded,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.name],
                              validator: (v) =>
                                  (v ?? '').trim().length < 2 ? 'Please enter your name' : null,
                            ),
                          )
                        : const SizedBox(width: double.infinity),
                  ),
                  AppTextField(
                    controller: _email,
                    label: 'Email',
                    icon: Icons.mail_outline_rounded,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.email],
                    validator: (v) =>
                        _emailRe.hasMatch((v ?? '').trim()) ? null : 'Enter a valid email address',
                  ),
                  const SizedBox(height: 14),
                  AppTextField(
                    controller: _pass,
                    label: 'Password',
                    icon: Icons.lock_outline_rounded,
                    obscureText: _obscure,
                    textInputAction: TextInputAction.done,
                    autofillHints: [_signUp ? AutofillHints.newPassword : AutofillHints.password],
                    onSubmitted: (_) => enabled ? _submit() : null,
                    suffix: IconButton(
                      icon: Icon(
                          _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                          color: p.muted,
                          size: 20),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                    validator: (v) {
                      final t = v ?? '';
                      if (t.isEmpty) return 'Enter your password';
                      if (_signUp && t.length < 6) return 'Use at least 6 characters';
                      return null;
                    },
                  ),
                  if (!_signUp)
                    Align(
                      alignment: Alignment.centerRight,
                      child: Pressable(
                        onTap: enabled ? _forgot : null,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Text('Forgot password?',
                              style: TextStyle(
                                  color: p.accent, fontWeight: FontWeight.w700, fontSize: 13.5)),
                        ),
                      ),
                    )
                  else ...[
                    ListenableBuilder(
                      listenable: _pass,
                      builder: (_, __) => _StrengthMeter(password: _pass.text),
                    ),
                    const SizedBox(height: 14),
                  ],
                  AnimatedSize(
                    duration: const Duration(milliseconds: 200),
                    alignment: Alignment.topCenter,
                    child: _error == null
                        ? const SizedBox(width: double.infinity)
                        : Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: _ErrorBanner(message: _error!),
                          ),
                  ),
                  PrimaryButton(
                    label: _signUp ? 'Create account' : 'Sign in',
                    loading: _busy,
                    height: 54,
                    onTap: enabled ? _submit : null,
                  ),
                  const SizedBox(height: 18),
                  Row(children: [
                    Expanded(child: Divider(color: p.border)),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text('or', style: TextStyle(color: p.muted)),
                    ),
                    Expanded(child: Divider(color: p.border)),
                  ]),
                  const SizedBox(height: 18),
                  PrimaryButton(
                    label: 'Continue with Google',
                    leading: const _GoogleG(),
                    filled: false,
                    height: 52,
                    onTap: enabled ? _google : null,
                  ),
                  const SizedBox(height: 14),
                  Center(
                    child: Pressable(
                      onTap: widget.forCheckout
                          ? _guest
                          : () => Navigator.of(context).pop(false),
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Text(
                          widget.forCheckout ? 'Continue as guest' : 'Maybe later',
                          style: TextStyle(color: p.muted, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(Icons.lock_rounded, size: 13, color: p.muted),
                    const SizedBox(width: 6),
                    Text('Secured by Firebase Authentication',
                        style: TextStyle(color: p.muted, fontSize: 12)),
                  ]),
                ]),
              ),
            ),
          ),
        ),
      ),
    ]);
  }
}

class _ModeSwitch extends StatelessWidget {
  const _ModeSwitch({required this.signUp, required this.onChanged});
  final bool signUp;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    Widget tab(String label, bool selected, bool target) => Expanded(
          child: Pressable(
            onTap: () => onChanged(target),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              height: 42,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: selected ? null : Colors.transparent,
                gradient: selected ? LinearGradient(colors: [p.accent, p.accent2]) : null,
              ),
              child: Text(label,
                  style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: selected ? p.onAccent : p.muted)),
            ),
          ),
        );
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.border),
      ),
      child: Row(children: [
        tab('Sign in', !signUp, false),
        tab('Create account', signUp, true),
      ]),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    const red = Color(0xFFEF4444);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: red.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: red.withValues(alpha: 0.5)),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Icon(Icons.error_outline_rounded, color: red, size: 20),
        const SizedBox(width: 10),
        Expanded(child: Text(message, style: const TextStyle(height: 1.35, fontSize: 13.5))),
      ]),
    );
  }
}

class _SetupNotice extends StatelessWidget {
  const _SetupNotice();

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.warning.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.warning.withValues(alpha: 0.5)),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.info_outline_rounded, color: p.warningText, size: 22),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Firebase isn’t connected yet',
                style: TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 3),
            Text(
              'Run `flutterfire configure` and enable Email/Password (and Google) in the '
              'Firebase console. Steps are in the README. You can keep browsing as a guest.',
              style: TextStyle(color: p.muted, fontSize: 12.5, height: 1.4),
            ),
          ]),
        ),
      ]),
    );
  }
}

/// Decorative brand panel shown beside the form on wide screens.
class _BrandPanel extends StatelessWidget {
  const _BrandPanel();

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    const bullets = [
      (Icons.verified_user_rounded, 'Official & shop warranty on every device'),
      (Icons.local_shipping_rounded, 'Free insured delivery, tracked to your door'),
      (Icons.favorite_rounded, 'Your orders and wishlist, kept with your account'),
    ];
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [p.accent2.withValues(alpha: 0.95), const Color(0xFF0B1226)],
          ),
        ),
        child: LayoutBuilder(
          builder: (context, c) => SingleChildScrollView(
            padding: const EdgeInsets.all(36),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: c.maxHeight - 72),
              child: IntrinsicHeight(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Container(
                      width: 46,
                      height: 46,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        color: Colors.white.withValues(alpha: 0.18),
                      ),
                      child: const Text('GM',
                          style: TextStyle(
                              color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18)),
                    ),
                    const SizedBox(width: 12),
                    const Text('Gadget Mobile',
                        style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w800, fontSize: 20)),
                  ]),
                  const Spacer(),
                  const Text('Premium laptops\n& phones, delivered.',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 34,
                          height: 1.1,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1)),
                  const SizedBox(height: 22),
                  for (final b in bullets)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Row(children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: 0.16),
                          ),
                          child: Icon(b.$1, color: Colors.white, size: 18),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(b.$2,
                              style: const TextStyle(color: Colors.white70, height: 1.3)),
                        ),
                      ]),
                    ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 170,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: ProductArt(product: findProduct('iphone-18-pro-max') ?? kSampleProducts.first),
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Four-segment password strength indicator with a short hint.
class _StrengthMeter extends StatelessWidget {
  const _StrengthMeter({required this.password});
  final String password;

  int get _score {
    if (password.isEmpty) return 0;
    var s = 0;
    if (password.length >= 8) s++;
    if (RegExp(r'[a-z]').hasMatch(password) && RegExp(r'[A-Z]').hasMatch(password)) s++;
    if (RegExp(r'\d').hasMatch(password)) s++;
    if (password.length >= 12 || RegExp(r'[^A-Za-z0-9]').hasMatch(password)) s++;
    return s.clamp(1, 4);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    if (password.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Text('Use 8+ characters with a mix of letters and numbers.',
            style: TextStyle(color: p.muted, fontSize: 12)),
      );
    }
    final score = _score;
    const labels = ['', 'Weak', 'Fair', 'Good', 'Strong'];
    const colors = [
      Colors.transparent,
      Color(0xFFEF4444),
      Color(0xFFF97316),
      Color(0xFFEAB308),
      Color(0xFF22C55E),
    ];
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(children: [
        for (var i = 1; i <= 4; i++)
          Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              height: 5,
              margin: EdgeInsets.only(right: i < 4 ? 6 : 0),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                color: i <= score ? colors[score] : p.border,
              ),
            ),
          ),
        const SizedBox(width: 12),
        SizedBox(
          width: 52,
          child: Text(labels[score],
              style: TextStyle(color: colors[score], fontSize: 12, fontWeight: FontWeight.w800)),
        ),
      ]),
    );
  }
}

/// Multicolour "G" mark for the Google button (no image asset needed).
class _GoogleG extends StatelessWidget {
  const _GoogleG();

  @override
  Widget build(BuildContext context) => ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (r) => const SweepGradient(colors: [
          Color(0xFF4285F4),
          Color(0xFF34A853),
          Color(0xFFFBBC05),
          Color(0xFFEA4335),
          Color(0xFF4285F4),
        ]).createShader(r),
        child: const Text('G',
            style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, height: 1)),
      );
}
