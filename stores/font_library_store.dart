import '../models/font_project.dart';
import '../stores/glyph_store.dart';

class FontLibraryStore {
  static final List<FontProject> fonts = [];

  static void addFont(String name) {
    fonts.insert(
      0,
      FontProject(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: name,
        createdAt: DateTime.now(),
        glyphs: Map.fromEntries(
          GlyphStore.glyphs.entries.map(
            (e) => MapEntry(e.key, e.value.map((s) => List.of(s)).toList()),
          ),
        ),
        strokeFactors: Map.of(GlyphStore.strokeFactor),
      ),
    );
  }

  static void deleteById(String id) {
    fonts.removeWhere((f) => f.id == id);
  }
}
