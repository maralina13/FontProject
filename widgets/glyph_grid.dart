import 'package:flutter/material.dart';
import '../screens/draw_letter_screen.dart';
import '../stores/glyph_store.dart';
import '../theme/app_colors.dart';

class GlyphGrid extends StatelessWidget {
  final List<String> glyphs;
  final int crossAxisCount;
  final VoidCallback onSaved;

  const GlyphGrid({
    super.key,
    required this.glyphs,
    required this.onSaved,
    this.crossAxisCount = 4,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
      ),
      itemCount: glyphs.length,
      itemBuilder: (context, index) {
        final glyph = glyphs[index];
        final done = GlyphStore.glyphs.containsKey(glyph);

        return InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () async {
            final saved = await Navigator.push<bool>(
              context,
              MaterialPageRoute(
                builder: (_) => DrawLetterScreen(letter: glyph),
              ),
            );

            if (saved == true) {
              onSaved();
            }
          },
          child: Container(
            decoration: BoxDecoration(
              color: done
                  ? AppColors.glyphTileCompleted
                  : AppColors.glyphTile,
              borderRadius: BorderRadius.circular(20),
              border: done
                  ? Border.all(
                color: AppColors.glyphTileBorderDone,
                width: 2,
              )
                  : Border.all(
                color: AppColors.glyphTileBorder,
                width: 1,
              ),
            ),
            child: Stack(
              children: [
                Center(
                  child: Text(
                    glyph,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (done)
                  const Positioned(
                    right: 10,
                    top: 10,
                    child: Icon(Icons.check_circle, size: 22),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}