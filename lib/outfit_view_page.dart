import 'package:flutter/material.dart';

import 'models.dart';
import 'theme.dart';

class OutfitViewPage extends StatelessWidget {
  const OutfitViewPage({super.key, required this.outfit});

  final Outfit outfit;

  Future<void> _confirmDelete(BuildContext context) async {
    final colors = Theme.of(context).colorScheme;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.delete_outline_rounded),
        title: const Text('Delete this outfit?'),
        content: Text('"${outfit.title}" will be removed from your wardrobe.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep it'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: colors.error,
              foregroundColor: colors.onError,
              minimumSize: const Size(0, 44),
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final aesthetic = aestheticById(outfit.category);
    final accent = aesthetic == null
        ? Colors.white70
        : readable(Color(aesthetic.color));
    final buttonStyle = IconButton.styleFrom(
      backgroundColor: Colors.black.withValues(alpha: 0.45),
      foregroundColor: Colors.white,
      side: BorderSide(color: Colors.white.withValues(alpha: 0.25)),
    );
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          InteractiveViewer(
            maxScale: 4,
            child: Center(
              child: Hero(
                tag: 'outfit-${outfit.id}',
                child: Image.memory(
                  outfit.image,
                  fit: BoxFit.contain,
                  gaplessPlayback: true,
                  cacheWidth: 1440,
                  filterQuality: FilterQuality.high,
                  errorBuilder: (_, _, _) => const Center(
                    child: Icon(
                      Icons.broken_image_outlined,
                      color: Colors.white,
                      size: 48,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: IgnorePointer(
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.fromLTRB(
                  24,
                  96,
                  24,
                  28 + MediaQuery.paddingOf(context).bottom,
                ),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Color(0xE6000000)],
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Eyebrow(
                      '${outfit.isSample ? 'SAMPLE · ' : ''}'
                      '${aesthetic?.name ?? outfit.category} · '
                      '${formatDate(outfit.createdAt)}',
                      color: accent,
                    ),
                    const SizedBox(height: 8),
                    Text(outfit.title, style: serif(32, color: Colors.white)),
                    if (outfit.notes.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        outfit.notes,
                        style: const TextStyle(
                          fontSize: 15,
                          height: 1.4,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.topCenter,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Close',
                      style: buttonStyle,
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.pop(context, false),
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: 'Delete',
                      style: buttonStyle,
                      icon: const Icon(Icons.delete_outline_rounded),
                      onPressed: () => _confirmDelete(context),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
