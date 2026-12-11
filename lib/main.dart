import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'aesthetic_screen.dart';
import 'auth_screen.dart';
import 'database.dart';
import 'models.dart';
import 'sample_data.dart';
import 'theme.dart';
import 'theme_prefs.dart';
import 'wardrobe_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Bound decoded-image memory on low-RAM phones and integrated-GPU laptops.
  PaintingBinding.instance.imageCache
    ..maximumSize = 96
    ..maximumSizeBytes = 32 << 20;
  runApp(StyleApp(initialization: _bootstrap()));
}

Future<bool> _bootstrap() async {
  final databaseFuture = AppDatabase.open();
  final darkMode = await ThemePrefs.loadThemeMode().catchError((Object error) {
    debugPrint('Theme preference unavailable; using dark mode: $error');
    return true;
  });
  db = await databaseFuture;
  try {
    await SampleWardrobe.ensureSeeded();
  } catch (error) {
    // The app remains usable; the sample-preview button can retry this operation.
    debugPrint('Sample seeding will be retried from login: $error');
  }
  return darkMode;
}

class StyleApp extends StatefulWidget {
  const StyleApp({super.key, required this.initialization});

  final Future<bool> initialization;

  @override
  State<StyleApp> createState() => _StyleAppState();
}

class _StyleAppState extends State<StyleApp> {
  User? _user;
  bool _changingStyle = false;
  bool _isDarkMode = true;
  bool _ready = false;
  Object? _startupError;

  @override
  void initState() {
    super.initState();
    _start(widget.initialization);
  }

  void _start(Future<bool> initialization) {
    setState(() {
      _ready = false;
      _startupError = null;
    });
    initialization
        .then((darkMode) {
          if (!mounted) return;
          setState(() {
            _isDarkMode = darkMode;
            _ready = true;
          });
        })
        .catchError((Object error) {
          if (!mounted) return;
          setState(() => _startupError = error);
        });
  }

  void _onLogin(User user) => setState(() {
    _user = user;
    _changingStyle = false;
  });

  void _onAestheticSaved(String id) => setState(() {
    _user = User(_user!.id, _user!.email, id);
    _changingStyle = false;
  });

  void _logout() => setState(() {
    _user = null;
    _changingStyle = false;
  });

  void _toggleTheme() {
    setState(() => _isDarkMode = !_isDarkMode);
    // Update pixels immediately; encrypted persistence finishes asynchronously.
    unawaited(
      ThemePrefs.saveThemeMode(_isDarkMode).catchError((Object error) {
        debugPrint('Could not save theme preference: $error');
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final aesthetic = aestheticById(_user?.aesthetic);
    final accent = aesthetic == null ? AppColors.brand : Color(aesthetic.color);

    Widget screen;
    if (!_ready) {
      screen = _LaunchScreen(
        key: const ValueKey('launch'),
        error: _startupError,
        onRetry: () => _start(_bootstrap()),
      );
    } else if (_user == null) {
      screen = AuthScreen(key: const ValueKey('auth'), onLogin: _onLogin);
    } else if (_user!.aesthetic == null || _changingStyle) {
      screen = AestheticPickerScreen(
        key: ValueKey('picker-${_user!.id}'),
        user: _user!,
        onSaved: _onAestheticSaved,
        onCancel: _user!.aesthetic == null
            ? null
            : () => setState(() => _changingStyle = false),
        onLogout: _logout,
      );
    } else {
      screen = WardrobeScreen(
        key: ValueKey('${_user!.id}-${_user!.aesthetic}'),
        user: _user!,
        onChangeStyle: () => setState(() => _changingStyle = true),
        onLogout: _logout,
        isDarkMode: _isDarkMode,
        onToggleTheme: _toggleTheme,
      );
    }

    return MaterialApp(
      title: 'StyleTS',
      debugShowCheckedModeBanner: false,
      theme: appTheme(accent, dark: _isDarkMode),
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value:
            (_isDarkMode
                    ? SystemUiOverlayStyle.light
                    : SystemUiOverlayStyle.dark)
                .copyWith(
                  statusBarColor: Colors.transparent,
                  systemNavigationBarColor: _isDarkMode
                      ? AppColors.bg
                      : AppColors.lightBg,
                  systemNavigationBarIconBrightness: _isDarkMode
                      ? Brightness.light
                      : Brightness.dark,
                ),
        child: child!,
      ),
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 240),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween(
              begin: const Offset(0, 0.025),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        ),
        child: screen,
      ),
    );
  }
}

class _LaunchScreen extends StatelessWidget {
  const _LaunchScreen({super.key, required this.error, required this.onRetry});

  final Object? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      body: GlowBackground(
        color: AppColors.brand,
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'StyleTS',
                      textAlign: TextAlign.center,
                      style: serif(48, color: colors.onSurface),
                    ),
                    const SizedBox(height: 24),
                    if (error == null) ...[
                      const Center(child: CircularProgressIndicator()),
                      const SizedBox(height: 18),
                      Text(
                        'Opening your local wardrobe…',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: colors.onSurface.withValues(alpha: 0.65),
                        ),
                      ),
                    ] else ...[
                      const ErrorBanner(
                        'Local storage could not be opened. Your data has not been changed.',
                      ),
                      const SizedBox(height: 18),
                      FilledButton.icon(
                        onPressed: onRetry,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Retry'),
                      ),
                    ],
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
