import 'package:flutter/material.dart';

import '../services/persistence_service.dart';
import '../stores/font_library_store.dart';
import '../stores/glyph_sets.dart';
import '../stores/glyph_store.dart';
import '../widgets/app_scaffold.dart';
import '../widgets/glyph_grid.dart';

class CreateFontScreen extends StatefulWidget {
  const CreateFontScreen({super.key});

  @override
  State<CreateFontScreen> createState() => _CreateFontScreenState();
}

class _CreateFontScreenState extends State<CreateFontScreen>
    with SingleTickerProviderStateMixin {
  late final TabController tabController;

  @override
  void initState() {
    super.initState();
    tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    tabController.dispose();
    super.dispose();
  }

  int get doneCount => GlyphStore.glyphs.length;
  int get totalCount => GlyphSets.all().length;

  Future<void> _showSaveFontDialog() async {
    final controller = TextEditingController(
      text: 'My Font ${FontLibraryStore.fonts.length + 1}',
    );

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Save Font'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Font name',
            border: OutlineInputBorder(),
          ),
          onSubmitted: (_) => Navigator.pop(context, true),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (confirmed == true && controller.text.trim().isNotEmpty) {
      FontLibraryStore.addFont(controller.text.trim());
      await PersistenceService.saveFonts();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('"${controller.text.trim()}" saved to My Fonts.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final progress = totalCount == 0 ? 0.0 : doneCount / totalCount;

    return AppScaffold(
      appBar: AppBar(
        title: Text('Create Your Font ($doneCount/$totalCount)'),
        bottom: TabBar(
          controller: tabController,
          tabs: const [
            Tab(text: 'A–Z'),
            Tab(text: 'a–z'),
            Tab(text: 'Symbols'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Save as Font',
            onPressed: doneCount == 0 ? null : _showSaveFontDialog,
            icon: const Icon(Icons.save_outlined),
          ),
          IconButton(
            tooltip: 'Clear all glyphs',
            onPressed: () {
              setState(() {
                GlyphStore.glyphs.clear();
                GlyphStore.strokeFactor.clear();
              });
              PersistenceService.saveGlyphs();
            },
            icon: const Icon(Icons.delete_sweep_outlined),
          ),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(value: progress),
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: tabController,
              children: [
                GlyphGrid(
                  glyphs: GlyphSets.uppercase,
                  onSaved: () => setState(() {}),
                ),
                GlyphGrid(
                  glyphs: GlyphSets.lowercase,
                  onSaved: () => setState(() {}),
                ),
                GlyphGrid(
                  glyphs: GlyphSets.punctuation,
                  crossAxisCount: 6,
                  onSaved: () => setState(() {}),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}