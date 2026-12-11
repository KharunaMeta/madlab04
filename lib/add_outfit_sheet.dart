import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'camera_screen.dart';
import 'database.dart';
import 'image_service.dart';
import 'models.dart';
import 'theme.dart';

class AddOutfitSheet extends StatefulWidget {
  const AddOutfitSheet({super.key, required this.user, required this.category});

  final User user;
  final String category;

  @override
  State<AddOutfitSheet> createState() => _AddOutfitSheetState();
}

class _AddOutfitSheetState extends State<AddOutfitSheet> {
  final _title = TextEditingController();
  final _notes = TextEditingController();
  Uint8List? _image;
  Uint8List? _thumbnail;
  String? _error;
  bool _saving = false;
  bool _preparing = false;

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    if (_saving || _preparing) return;
    setState(() {
      _preparing = true;
      _error = null;
    });
    try {
      final bytes = await CameraScreen.takePhoto(context);
      if (bytes == null || !mounted) return;
      // JPEG decode, EXIF rotation, resize and thumbnail creation happen here.
      final processed = await compute(processOutfitPhoto, bytes);
      if (!mounted) return;
      setState(() {
        _image = processed.full;
        _thumbnail = processed.thumbnail;
      });
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'The photo could not be prepared. Please retake it.',
        );
      }
    } finally {
      if (mounted) setState(() => _preparing = false);
    }
  }

  Future<void> _save() async {
    if (_saving || _preparing) return;
    if (_image == null) {
      setState(() => _error = 'Take a photo of your outfit first.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await db.addOutfit(
        userId: widget.user.id,
        category: widget.category,
        title: _title.text,
        notes: _notes.text,
        image: _image!,
        thumbnail: _thumbnail,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not save the outfit. Please retry.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final aesthetic = aestheticById(widget.category)!;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Eyebrow('Add to wardrobe'),
                      const SizedBox(height: 4),
                      Text(
                        'New fit',
                        style: serif(
                          30,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
                StylePill(aesthetic: aesthetic),
              ],
            ),
            const SizedBox(height: 18),
            _PhotoBox(
              image: _thumbnail,
              accent: Color(aesthetic.color),
              busy: _preparing,
              onTap: _pick,
            ),
            const SizedBox(height: 16),
            TextField(
              key: const Key('outfit_title'),
              controller: _title,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Title',
                hintText: 'e.g. Friday gig fit',
                prefixIcon: Icon(Icons.edit_outlined),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('outfit_notes'),
              controller: _notes,
              minLines: 1,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Notes (optional)',
                hintText: 'e.g. thrifted jacket, Docs, silver rings',
                prefixIcon: Icon(Icons.notes_rounded),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              ErrorBanner(_error!),
            ],
            const SizedBox(height: 20),
            FilledButton.icon(
              key: const Key('save_outfit'),
              onPressed: _saving || _preparing ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2.2),
                    )
                  : const Icon(Icons.check_rounded),
              label: Text(_saving ? 'Saving outfit…' : 'Save outfit'),
            ),
          ],
        ),
      ),
    );
  }
}

class _PhotoBox extends StatelessWidget {
  const _PhotoBox({
    required this.image,
    required this.accent,
    required this.busy,
    required this.onTap,
  });

  final Uint8List? image;
  final Color accent;
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) => SizedBox(
        height: math.min(box.maxWidth * 0.95, 380),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (image == null)
                CustomPaint(
                  foregroundPainter: _DashedBorder(
                    Theme.of(context).colorScheme.onSurface
                        .withValues(alpha: 0.22),
                  ),
                  child: ColoredBox(
                    color: Theme.of(context).colorScheme.onSurface
                        .withValues(alpha: 0.03),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 68,
                          height: 68,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: accent.withValues(alpha: 0.18),
                          ),
                          child: Icon(
                            Icons.photo_camera_outlined,
                            size: 30,
                            color: readable(accent),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          busy ? 'Preparing photo…' : 'Tap to take a photo',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          busy
                              ? 'Resizing and making a lightweight thumbnail'
                              : 'Stand back so the whole fit is in frame',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: Theme.of(context).colorScheme.onSurface
                                .withValues(alpha: 0.55),
                          ),
                        ),
                        if (busy) ...[
                          const SizedBox(height: 16),
                          const CircularProgressIndicator(strokeWidth: 2.2),
                        ],
                      ],
                    ),
                  ),
                )
              else ...[
                Image.memory(
                  image!,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                  cacheWidth: 560,
                  filterQuality: FilterQuality.medium,
                ),
                Positioned(
                  right: 12,
                  bottom: 12,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.refresh_rounded,
                            size: 16,
                            color: Colors.white,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'Retake',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
              if (busy && image != null)
                const ColoredBox(
                  color: Color(0x66000000),
                  child: Center(child: CircularProgressIndicator()),
                ),
              Material(
                type: MaterialType.transparency,
                child: InkWell(onTap: busy ? null : onTap),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashedBorder extends CustomPainter {
  const _DashedBorder(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(1),
          const Radius.circular(23),
        ),
      );
    for (final metric in path.computeMetrics()) {
      for (double distance = 0; distance < metric.length; distance += 14) {
        canvas.drawPath(
          metric.extractPath(distance, math.min(distance + 8, metric.length)),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorder oldDelegate) => oldDelegate.color != color;
}
