import 'package:flutter/material.dart';

import 'database.dart';
import 'models.dart';
import 'sample_data.dart';
import 'theme.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.onLogin});

  final void Function(User) onLogin;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _register = false;
  bool _busy = false;
  bool _hidePassword = true;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final user = _register
          ? await db.register(_email.text, _password.text)
          : await db.login(_email.text, _password.text);
      if (mounted) widget.onLogin(user);
    } on AuthException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Could not access local storage. Please retry.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _previewSamples() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await SampleWardrobe.ensureSeeded();
      final user = await db.login(
        SampleWardrobe.email,
        SampleWardrobe.password,
      );
      if (mounted) widget.onLogin(user);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Samples could not be opened. Please retry.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      body: GlowBackground(
        color: AppColors.brand,
        extra: [
          for (final id in const ['rock_punk', 'y2k', 'indie'])
            Color(aestheticById(id)!.color),
        ],
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Eyebrow('Find your aesthetic'),
                    const SizedBox(height: 10),
                    Text.rich(
                      TextSpan(
                        children: [
                          const TextSpan(text: 'Style'),
                          TextSpan(
                            text: 'TS',
                            style: TextStyle(
                              fontStyle: FontStyle.italic,
                              color: colors.primary,
                            ),
                          ),
                        ],
                      ),
                      style: serif(64, height: 1, color: colors.onSurface),
                    ),
                    const SizedBox(height: 16),
                    const _PaletteBar(),
                    const SizedBox(height: 16),
                    Text(
                      'Save your fits. Own your vibe.',
                      style: TextStyle(
                        fontSize: 16,
                        color: colors.onSurface.withValues(alpha: 0.7),
                      ),
                    ),
                    const SizedBox(height: 30),
                    GlassPanel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _ModeToggle(
                            register: _register,
                            onChanged: (value) => setState(() {
                              _register = value;
                              _error = null;
                            }),
                          ),
                          const SizedBox(height: 20),
                          TextField(
                            key: const Key('email_field'),
                            controller: _email,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            autocorrect: false,
                            decoration: const InputDecoration(
                              labelText: 'Email',
                              prefixIcon: Icon(Icons.alternate_email_rounded),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            key: const Key('password_field'),
                            controller: _password,
                            obscureText: _hidePassword,
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) => _submit(),
                            decoration: InputDecoration(
                              labelText: 'Password',
                              prefixIcon: const Icon(
                                Icons.lock_outline_rounded,
                              ),
                              suffixIcon: IconButton(
                                tooltip: _hidePassword
                                    ? 'Show password'
                                    : 'Hide password',
                                icon: Icon(
                                  _hidePassword
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                                onPressed: () => setState(
                                  () => _hidePassword = !_hidePassword,
                                ),
                              ),
                            ),
                          ),
                          if (_error != null) ...[
                            const SizedBox(height: 12),
                            ErrorBanner(_error!),
                          ],
                          const SizedBox(height: 20),
                          FilledButton(
                            key: const Key('auth_submit'),
                            onPressed: _busy ? null : _submit,
                            child: _busy
                                ? const SizedBox(
                                    height: 22,
                                    width: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.4,
                                    ),
                                  )
                                : Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        _register ? 'Create account' : 'Log in',
                                      ),
                                      const SizedBox(width: 8),
                                      const Icon(
                                        Icons.arrow_forward_rounded,
                                        size: 20,
                                      ),
                                    ],
                                  ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextButton.icon(
                      key: const Key('sample_preview'),
                      onPressed: _busy ? null : _previewSamples,
                      icon: const Icon(Icons.photo_library_outlined, size: 19),
                      label: const Text('Preview 4 sample outfits'),
                    ),
                    Text(
                      'Offline illustrations · ${SampleWardrobe.email} / ${SampleWardrobe.password}',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11.5,
                        height: 1.4,
                        color: colors.onSurface.withValues(alpha: 0.46),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.lock_outline,
                          size: 14,
                          color: colors.onSurface.withValues(alpha: 0.4),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Saved only on this device',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: colors.onSurface.withValues(alpha: 0.4),
                          ),
                        ),
                      ],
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

class _PaletteBar extends StatelessWidget {
  const _PaletteBar();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: SizedBox(
        width: 210,
        child: Row(
          spacing: 6,
          children: [
            for (final aesthetic in aesthetics)
              Expanded(
                child: Container(
                  height: 5,
                  decoration: BoxDecoration(
                    color: Color(aesthetic.color),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ModeToggle extends StatelessWidget {
  const _ModeToggle({required this.register, required this.onChanged});

  final bool register;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    Widget segment(String label, bool value) {
      final selected = register == value;
      return Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(99),
          onTap: () => onChanged(value),
          child: SizedBox(
            height: 44,
            child: Center(
              child: AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 180),
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: selected
                      ? colors.onPrimary
                      : colors.onSurface.withValues(alpha: 0.7),
                ),
                child: Text(label),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colors.onSurface.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: AnimatedAlign(
              alignment: register
                  ? Alignment.centerRight
                  : Alignment.centerLeft,
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              child: FractionallySizedBox(
                widthFactor: 0.5,
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.primary,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
            ),
          ),
          Material(
            type: MaterialType.transparency,
            child: Row(
              children: [segment('Log in', false), segment('Sign up', true)],
            ),
          ),
        ],
      ),
    );
  }
}
