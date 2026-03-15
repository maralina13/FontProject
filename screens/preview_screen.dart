import 'package:flutter/material.dart';

import '../models/font_project.dart';
import '../stores/font_library_store.dart';
import '../stores/glyph_store.dart';
import '../stores/settings_store.dart';
import '../widgets/app_scaffold.dart';

class PreviewScreen extends StatefulWidget {
  const PreviewScreen({super.key});

  @override
  State<PreviewScreen> createState() => _PreviewScreenState();
}

class _PreviewScreenState extends State<PreviewScreen> {
  final _textController =
      TextEditingController(text: 'Hello, world!\nType here...');

  // null → "Şu an çizilen" (GlyphStore)
  FontProject? _selectedFont;

  Map<String, List<List<Offset>>> get _glyphs =>
      _selectedFont?.glyphs ?? GlyphStore.glyphs;

  Map<String, double> get _strokeFactors =>
      _selectedFont?.strokeFactors ?? GlyphStore.strokeFactor;

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  void _showFontPicker() {
    final fonts = FontLibraryStore.fonts;
    final hasInProgress = GlyphStore.glyphs.isNotEmpty;

    if (fonts.isEmpty && !hasInProgress) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No fonts saved yet. Draw some letters!')),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 20, 20, 8),
              child: Text(
                'Select font',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
            ),
            if (hasInProgress)
              _FontTile(
                name: 'In progress',
                glyphCount: GlyphStore.glyphs.length,
                isSelected: _selectedFont == null,
                onTap: () {
                  setState(() => _selectedFont = null);
                  Navigator.pop(context);
                },
              ),
            for (final f in fonts)
              _FontTile(
                name: f.name,
                glyphCount: f.glyphsCount,
                isSelected: _selectedFont?.id == f.id,
                onTap: () {
                  setState(() => _selectedFont = f);
                  Navigator.pop(context);
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final selectedLabel = _selectedFont?.name ?? 'In progress';

    return AppScaffold(
      appBar: AppBar(
        title: const Text('Preview'),
        actions: [
          TextButton.icon(
            onPressed: _showFontPicker,
            icon: const Icon(Icons.font_download_outlined, size: 18),
            label: Text(
              selectedLabel,
              style: const TextStyle(fontSize: 13),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              controller: _textController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Preview text',
                border: OutlineInputBorder(),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          Expanded(
            child: AnimatedBuilder(
              animation: settingsStore,
              builder: (_, __) => SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: GlyphTextView(
                  text: _textController.text,
                  glyphs: _glyphs,
                  strokeFactors: _strokeFactors,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Font seçici tile ─────────────────────────────────────────────────────────

class _FontTile extends StatelessWidget {
  final String name;
  final int glyphCount;
  final bool isSelected;
  final VoidCallback onTap;

  const _FontTile({
    required this.name,
    required this.glyphCount,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(
        isSelected ? Icons.check_circle : Icons.circle_outlined,
        color: isSelected ? Colors.deepPurple : Colors.black38,
      ),
      title: Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text('$glyphCount glyphs'),
      onTap: onTap,
    );
  }
}

// ── Glyph text render ────────────────────────────────────────────────────────

class GlyphTextView extends StatelessWidget {
  final String text;
  final Map<String, List<List<Offset>>> glyphs;
  final Map<String, double> strokeFactors;

  const GlyphTextView({
    super.key,
    required this.text,
    required this.glyphs,
    required this.strokeFactors,
  });

  @override
  Widget build(BuildContext context) {
    final lines = text.split('\n');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final line in lines) ...[
          GlyphLineCanvas(
            line: line,
            glyphs: glyphs,
            strokeFactors: strokeFactors,
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class GlyphLineCanvas extends StatelessWidget {
  final String line;
  final Map<String, List<List<Offset>>> glyphs;
  final Map<String, double> strokeFactors;

  const GlyphLineCanvas({
    super.key,
    required this.line,
    required this.glyphs,
    required this.strokeFactors,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => CustomPaint(
        size: Size(constraints.maxWidth, 90),
        painter: LinePainter(
          line: line,
          glyphs: glyphs,
          strokeFactors: strokeFactors,
          letterWidth: 44,
          letterHeight: 72,
          letterGap: settingsStore.previewLetterGap,
          spaceWidth: settingsStore.previewSpaceWidth,
        ),
      ),
    );
  }
}

class LinePainter extends CustomPainter {
  final String line;
  final Map<String, List<List<Offset>>> glyphs;
  final Map<String, double> strokeFactors;
  final double letterWidth;
  final double letterHeight;
  final double letterGap;
  final double spaceWidth;

  LinePainter({
    required this.line,
    required this.glyphs,
    required this.strokeFactors,
    required this.letterWidth,
    required this.letterHeight,
    required this.letterGap,
    required this.spaceWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Arka plan
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(12)),
      Paint()..color = Colors.white,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(12)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Colors.black12,
    );

    double currentX = 10;
    final currentY = (size.height - letterHeight) / 2;

    for (final char in line.runes.map(String.fromCharCode)) {
      if (char == ' ') {
        currentX += spaceWidth;
        continue;
      }

      final strokes = glyphs[char];

      if (strokes == null || strokes.isEmpty) {
        // Çizilmemiş karakter → sistem fontuyla göster
        final tp = TextPainter(
          text: TextSpan(
            text: char,
            style: const TextStyle(
              color: Colors.black38,
              fontSize: 26,
              fontWeight: FontWeight.w600,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(
          canvas,
          Offset(currentX, currentY + (letterHeight - tp.height) / 2),
        );
        currentX += tp.width + letterGap;
        continue;
      }

      final factor = strokeFactors[char] ?? (8 / 420);
      final strokeWidth =
          (factor * (letterWidth < letterHeight ? letterWidth : letterHeight))
              .clamp(1.5, 10.0);

      final paint = Paint()
        ..color = Colors.black
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth;

      Offset denorm(Offset p) => Offset(
            currentX + p.dx * letterWidth,
            currentY + p.dy * letterHeight,
          );

      for (final stroke in strokes) {
        for (int i = 0; i < stroke.length - 1; i++) {
          canvas.drawLine(denorm(stroke[i]), denorm(stroke[i + 1]), paint);
        }
      }

      currentX += letterWidth + letterGap;
      if (currentX > size.width - 10) break;
    }
  }

  @override
  bool shouldRepaint(covariant LinePainter old) => true;
}

