import 'package:flutter/material.dart';

import 'database.dart';
import 'models.dart';
import 'theme.dart';

class AestheticPickerScreen extends StatefulWidget {
  const AestheticPickerScreen({
    super.key,
    required this.user,
    required this.onSaved,
    required this.onLogout,
    this.onCancel,
  });

  final User user;
  final void Function(String) onSaved;
  final VoidCallback onLogout;
  final VoidCallback? onCancel;

  @override
  State<AestheticPickerScreen> createState() => _AestheticPickerScreenState();
}

class _AestheticPickerScreenState extends State<AestheticPickerScreen> {
  late String? _selected = widget.user.aesthetic;
  bool _saving = false;

  Future<void> _save() async {
    if (_selected == null || _saving) return;
    setState(() => _saving = true);
    try {
      await db.setAesthetic(widget.user.id, _selected!);
      if (mounted) widget.onSaved(_selected!);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not save aesthetic. Please retry.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final picked = aestheticById(_selected);
    final accent = picked == null ? AppColors.brand : Color(picked.color);
    return AnimatedTheme(
      data: appTheme(
        accent,
        dark: Theme.of(context).brightness == Brightness.dark,
      ),
      child: Builder(
        builder: (context) => Scaffold(
          extendBody: true,
          body: GlowBackground(
            color: accent,
            child: SafeArea(
              bottom: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1000),
                  child: CustomScrollView(
                    slivers: [
                      SliverToBoxAdapter(child: _topBar(context)),
                      SliverToBoxAdapter(child: _heading(context, accent)),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 130),
                        sliver: SliverGrid(
                          gridDelegate:
                              const SliverGridDelegateWithMaxCrossAxisExtent(
                                maxCrossAxisExtent: 240,
                                mainAxisSpacing: 14,
                                crossAxisSpacing: 14,
                                childAspectRatio: 0.8,
                              ),
                          delegate: SliverChildBuilderDelegate(
                            (context, index) => _AestheticCard(
                              number: index + 1,
                              aesthetic: aesthetics[index],
                              selected: aesthetics[index].id == _selected,
                              onTap: () => setState(
                                () => _selected = aesthetics[index].id,
                              ),
                            ),
                            childCount: aesthetics.length,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          bottomNavigationBar: _saveBar(context, picked),
        ),
      ),
    );
  }

  Widget _topBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 12, 0),
      child: Row(
        children: [
          if (widget.onCancel != null)
            IconButton(
              tooltip: 'Back to my wardrobe',
              onPressed: widget.onCancel,
              icon: const Icon(Icons.arrow_back_rounded),
            ),
          const Spacer(),
          TextButton.icon(
            onPressed: widget.onLogout,
            icon: const Icon(Icons.logout_rounded, size: 18),
            label: const Text('Log out'),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.onSurface
                  .withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }

  Widget _heading(BuildContext context, Color accent) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Eyebrow('Hey ${displayName(widget.user.email)}'),
          const SizedBox(height: 10),
          Text.rich(
            TextSpan(
              children: [
                const TextSpan(text: "What's your "),
                TextSpan(
                  text: 'vibe?',
                  style: TextStyle(
                    fontStyle: FontStyle.italic,
                    color: Theme.of(context).brightness == Brightness.dark
                        ? readable(accent)
                        : accent,
                  ),
                ),
              ],
            ),
            style: serif(44, color: colors.onSurface),
          ),
          const SizedBox(height: 10),
          Text(
            'Pick the aesthetic that feels most like you. You can change it any time.',
            style: TextStyle(
              fontSize: 15,
              height: 1.45,
              color: colors.onSurface.withValues(alpha: 0.62),
            ),
          ),
        ],
      ),
    );
  }

  Widget _saveBar(BuildContext context, Aesthetic? picked) {
    final background = Theme.of(context).scaffoldBackgroundColor;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0, 0.45, 1],
          colors: [
            background.withValues(alpha: 0),
            background.withValues(alpha: 0.9),
            background,
          ],
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 16),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  key: const Key('save_aesthetic'),
                  onPressed: picked == null || _saving ? null : _save,
                  icon: _saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.check_rounded),
                  label: Text(
                    _saving
                        ? 'Saving…'
                        : picked == null
                        ? 'Pick an aesthetic'
                        : 'Save my aesthetic',
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AestheticCard extends StatelessWidget {
  const _AestheticCard({
    required this.number,
    required this.aesthetic,
    required this.selected,
    required this.onTap,
  });

  final int number;
  final Aesthetic aesthetic;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = Color(aesthetic.color);
    final radius = BorderRadius.circular(24);
    return AnimatedScale(
      scale: selected ? 1.03 : 1.0,
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          borderRadius: radius,
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            stops: const [0, 0.8],
            colors: [
              color.withValues(alpha: selected ? 0.85 : 0.5),
              const Color(0xFF16161B),
            ],
          ),
          border: Border.all(
            color: selected ? color : Colors.white.withValues(alpha: 0.08),
            width: selected ? 2 : 1,
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.black.withValues(alpha: 0.25),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.15),
                          ),
                        ),
                        child: Icon(
                          aestheticIcon(aesthetic.id),
                          size: 20,
                          color: Colors.white,
                        ),
                      ),
                      const Spacer(),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 180),
                        child: selected
                            ? const Icon(
                                Icons.check_circle_rounded,
                                key: ValueKey('on'),
                                color: Colors.white,
                                size: 26,
                              )
                            : Text(
                                number.toString().padLeft(2, '0'),
                                key: const ValueKey('off'),
                                style: serif(
                                  18,
                                  weight: FontWeight.w400,
                                  style: FontStyle.italic,
                                  color: Colors.white38,
                                ),
                              ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Text(aesthetic.name, style: serif(22, color: Colors.white)),
                  const SizedBox(height: 6),
                  Text(
                    aesthetic.vibe,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      height: 1.35,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
