import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;

import 'add_outfit_sheet.dart';
import 'database.dart';
import 'models.dart';
import 'outfit_view_page.dart';
import 'theme.dart';

class WardrobeScreen extends StatefulWidget {
  const WardrobeScreen({
    super.key,
    required this.user,
    required this.onChangeStyle,
    required this.onLogout,
    required this.isDarkMode,
    required this.onToggleTheme,
  });

  final User user;
  final VoidCallback onChangeStyle;
  final VoidCallback onLogout;
  final bool isDarkMode;
  final VoidCallback onToggleTheme;

  @override
  State<WardrobeScreen> createState() => _WardrobeScreenState();
}

class _WardrobeScreenState extends State<WardrobeScreen> {
  static const _ratios = [0.78, 0.94, 0.84, 1.02, 0.88, 0.76];
  List<OutfitPreview> _outfits = [];
  bool _loaded = false;
  String? _error;
  int? _openingId;
  int _loadGeneration = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool showLoading = true}) async {
    final generation = ++_loadGeneration;
    if (showLoading && mounted) {
      setState(() {
        _loaded = false;
        _error = null;
      });
    }
    try {
      final list = await db.outfitPreviews(
        widget.user.id,
        category: widget.user.aesthetic,
      );
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _outfits = list;
        _loaded = true;
        _error = null;
      });
    } catch (_) {
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _loaded = true;
        _error = 'Your wardrobe could not be loaded.';
      });
    }
  }

  Future<void> _add() async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (_) =>
          AddOutfitSheet(user: widget.user, category: widget.user.aesthetic!),
    );
    if (saved == true) {
      // Keep the existing screen interactive while fresh thumbnails arrive.
      await _load(showLoading: false);
    }
  }

  Future<void> _open(OutfitPreview preview) async {
    if (_openingId != null) return;
    setState(() => _openingId = preview.id);
    try {
      // The full JPEG BLOB is queried only when the viewer needs it.
      final outfit = await db.outfit(widget.user.id, preview.id);
      if (!mounted) return;
      if (outfit == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('That outfit no longer exists.')),
        );
        await _load(showLoading: false);
        return;
      }
      // Stop the tile spinner before pushing the route; leaving an infinite
      // animation underneath the viewer wastes frames and blocks test settling.
      setState(() => _openingId = null);
      final deleted = await Navigator.of(context).push<bool>(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 260),
          reverseTransitionDuration: const Duration(milliseconds: 200),
          pageBuilder: (_, _, _) => OutfitViewPage(outfit: outfit),
          transitionsBuilder: (_, animation, _, child) =>
              FadeTransition(opacity: animation, child: child),
        ),
      );
      if (deleted == true && mounted) {
        // Navigation and pixels update first; persistence follows asynchronously.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            setState(() {
              _outfits = _outfits
                  .where((item) => item.id != preview.id)
                  .toList(growable: false);
            });
          }
        });
        try {
          await db.deleteOutfit(widget.user.id, preview.id);
        } catch (_) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Could not delete permanently. Reloading wardrobe.',
                ),
              ),
            );
            await _load(showLoading: false);
          }
        }
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open that outfit. Please retry.'),
          ),
        );
      }
    } finally {
      if (mounted && _openingId != null) {
        setState(() => _openingId = null);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final aesthetic = aestheticById(widget.user.aesthetic)!;
    final narrow = MediaQuery.sizeOf(context).width < 600;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) widget.onChangeStyle();
      },
      child: Scaffold(
        floatingActionButton: _loaded && _outfits.isNotEmpty
            ? FloatingActionButton.extended(
                key: const Key('add_outfit'),
                onPressed: _add,
                icon: const Icon(Icons.add_a_photo_outlined),
                label: const Text('Add outfit'),
              )
            : null,
        body: GlowBackground(
          color: Color(aesthetic.color),
          child: SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1100),
                child: CustomScrollView(
                  key: const Key('wardrobe_scroll'),
                  scrollCacheExtent: const ScrollCacheExtent.pixels(480),
                  physics: const ClampingScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(child: _header(aesthetic, narrow)),
                    if (!_loaded)
                      const SliverFillRemaining(
                        hasScrollBody: false,
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (_error != null)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: _LoadError(onRetry: _load),
                      )
                    else if (_outfits.isEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: _EmptyWardrobe(
                          aesthetic: aesthetic,
                          onAdd: _add,
                        ),
                      )
                    else ...[
                      if (_outfits.any((outfit) => outfit.isSample))
                        const SliverToBoxAdapter(child: _SampleBanner()),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 120),
                        sliver: SliverLayoutBuilder(
                          builder: (context, constraints) {
                            final columns = math.max(
                              2,
                              constraints.crossAxisExtent ~/ 260,
                            );
                            const spacing = 14.0;
                            final tileWidth =
                                (constraints.crossAxisExtent -
                                    spacing * (columns - 1)) /
                                columns;
                            final rows = (_outfits.length / columns).ceil();
                            return SliverList.builder(
                              itemCount: rows,
                              itemBuilder: (context, row) {
                                final start = row * columns;
                                final end = math.min(
                                  start + columns,
                                  _outfits.length,
                                );
                                var tallest = 0.0;
                                for (var index = start; index < end; index++) {
                                  tallest = math.max(
                                    tallest,
                                    tileWidth / _ratios[index % _ratios.length],
                                  );
                                }
                                return SizedBox(
                                  height: tallest + spacing,
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    spacing: spacing,
                                    children: [
                                      for (
                                        var index = start;
                                        index < end;
                                        index++
                                      )
                                        Expanded(
                                          child: AspectRatio(
                                            aspectRatio:
                                                _ratios[index % _ratios.length],
                                            child: _OutfitTile(
                                              key: ValueKey(_outfits[index].id),
                                              outfit: _outfits[index],
                                              opening:
                                                  _openingId ==
                                                  _outfits[index].id,
                                              onTap: () =>
                                                  _open(_outfits[index]),
                                            ),
                                          ),
                                        ),
                                      for (
                                        var index = end;
                                        index < start + columns;
                                        index++
                                      )
                                        const Expanded(child: SizedBox()),
                                    ],
                                  ),
                                );
                              },
                            );
                          },
                        ),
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

  Widget _header(Aesthetic aesthetic, bool narrow) {
    final colors = Theme.of(context).colorScheme;
    final count = _outfits.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 12, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Tooltip(
                message: 'Change aesthetic',
                child: StylePill(
                  aesthetic: aesthetic,
                  onTap: widget.onChangeStyle,
                  trailing: Icons.swap_horiz_rounded,
                ),
              ),
              const Spacer(),
              if (!narrow)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Text(
                    widget.user.email,
                    style: TextStyle(
                      color: colors.onSurface.withValues(alpha: 0.55),
                    ),
                  ),
                ),
              IconButton(
                key: const Key('theme_toggle'),
                tooltip: widget.isDarkMode
                    ? 'Switch to light theme'
                    : 'Switch to dark theme',
                onPressed: widget.onToggleTheme,
                icon: Icon(
                  widget.isDarkMode
                      ? Icons.light_mode_outlined
                      : Icons.dark_mode_outlined,
                  size: 20,
                ),
                style: IconButton.styleFrom(
                  backgroundColor: colors.onSurface.withValues(alpha: 0.06),
                  foregroundColor: colors.onSurface.withValues(alpha: 0.75),
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                tooltip: 'Log out',
                onPressed: widget.onLogout,
                icon: const Icon(Icons.logout_rounded, size: 20),
                style: IconButton.styleFrom(
                  backgroundColor: colors.onSurface.withValues(alpha: 0.06),
                  foregroundColor: colors.onSurface.withValues(alpha: 0.75),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Eyebrow(
            !_loaded
                ? ''
                : count == 1
                ? '1 fit saved'
                : '$count fits saved',
            color: Theme.of(context).brightness == Brightness.dark
                ? readable(Color(aesthetic.color))
                : Color(aesthetic.color),
          ),
          const SizedBox(height: 8),
          Text(
            'My Wardrobe',
            style: serif(narrow ? 42 : 54, color: colors.onSurface),
          ),
          const SizedBox(height: 8),
          Text(
            aesthetic.vibe,
            style: TextStyle(
              fontSize: 15,
              color: colors.onSurface.withValues(alpha: 0.62),
            ),
          ),
        ],
      ),
    );
  }
}

class _OutfitTile extends StatelessWidget {
  const _OutfitTile({
    super.key,
    required this.outfit,
    required this.opening,
    required this.onTap,
  });

  final OutfitPreview outfit;
  final bool opening;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Hero(
              tag: 'outfit-${outfit.id}',
              child: Image.memory(
                outfit.thumbnail,
                fit: BoxFit.cover,
                gaplessPlayback: true,
                cacheWidth: 420,
                filterQuality: FilterQuality.medium,
                errorBuilder: (_, _, _) => const ColoredBox(
                  color: AppColors.surfaceHigh,
                  child: Center(child: Icon(Icons.broken_image_outlined)),
                ),
              ),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment(0, 0.1),
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Color(0xD9000000)],
                ),
              ),
            ),
            if (outfit.isSample)
              Positioned(
                left: 10,
                top: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.58),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: const Text(
                    'SAMPLE',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
              ),
            Positioned(
              left: 14,
              right: 14,
              bottom: 12,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    outfit.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    formatDate(outfit.createdAt).toUpperCase(),
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.4,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ),
            Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: opening ? null : onTap,
                child: opening
                    ? const Center(
                        child: CircularProgressIndicator(strokeWidth: 2.4),
                      )
                    : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SampleBanner extends StatelessWidget {
  const _SampleBanner();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
      child: Row(
        children: [
          Icon(Icons.offline_bolt_outlined, size: 17, color: colors.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Sample wardrobe · original offline illustrations',
              style: TextStyle(
                fontSize: 12.5,
                color: colors.onSurface.withValues(alpha: 0.62),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyWardrobe extends StatelessWidget {
  const _EmptyWardrobe({required this.aesthetic, required this.onAdd});

  final Aesthetic aesthetic;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final color = Color(aesthetic.color);
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 0, 32, 64),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 112,
            height: 112,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  color.withValues(alpha: 0.35),
                  color.withValues(alpha: 0.04),
                ],
              ),
              border: Border.all(color: color.withValues(alpha: 0.5)),
            ),
            child: Icon(
              aestheticIcon(aesthetic.id),
              size: 46,
              color: readable(color),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Your ${aesthetic.name} closet\nis empty',
            textAlign: TextAlign.center,
            style: serif(28, color: colors.onSurface),
          ),
          const SizedBox(height: 10),
          Text(
            'Add a photo of your first fit and it will live here.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              height: 1.4,
              color: colors.onSurface.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 28),
          FilledButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add_a_photo_outlined),
            label: const Text('Add your first fit'),
          ),
        ],
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.onRetry});

  final Future<void> Function({bool showLoading}) onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ErrorBanner('Your wardrobe could not be loaded.'),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: () => onRetry(),
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
