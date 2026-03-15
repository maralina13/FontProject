import 'package:flutter/material.dart';

import '../models/font_project.dart';
import '../services/persistence_service.dart';
import '../services/ttf_export_service.dart';
import '../stores/font_library_store.dart';
import '../widgets/app_scaffold.dart';

class MyFontsScreen extends StatefulWidget {
  const MyFontsScreen({super.key});

  @override
  State<MyFontsScreen> createState() => _MyFontsScreenState();
}

class _MyFontsScreenState extends State<MyFontsScreen> {
  bool _isExporting = false;

  Future<void> _handleExport(FontProject font) async {
    if (_isExporting) return;

    if (font.glyphsCount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Add at least one glyph before export'),
        ),
      );
      return;
    }

    if (font.glyphsCount < 80) {
      final shouldExport = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Incomplete font'),
          content: Text(
            'You have added only ${font.glyphsCount} symbols. Export anyway?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Export'),
            ),
          ],
        ),
      );

      if (shouldExport != true) return;
    }

    setState(() => _isExporting = true);

    try {
      await TtfExportService.exportFont(context, font);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Export error: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
  }

  String formatDate(DateTime dt) {
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
  }

  Future<void> deleteFont(FontProject font) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete font?'),
        content: Text("Font '${font.name}' will be removed from the library."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (ok == true) {
      setState(() {
        FontLibraryStore.deleteById(font.id);
      });
      await PersistenceService.saveFonts();
    }
  }

  @override
  Widget build(BuildContext context) {
    final fonts = FontLibraryStore.fonts;

    return AppScaffold(
      appBar: AppBar(
        title: const Text('My Fonts'),
        actions: const [],
      ),
      child: fonts.isEmpty
          ? const Center(
        child: Text('No saved fonts yet.'),
      )
          : ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: fonts.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final f = fonts[index];

          return Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.deepPurple.shade50,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.black12),
            ),
            child: Row(
              children: [
                const Icon(Icons.font_download_outlined),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        f.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Created: ${formatDate(f.createdAt)} • Glyphs: ${f.glyphsCount}',
                        style: const TextStyle(color: Colors.black54),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: _isExporting ? 'Exporting...' : 'Download .ttf',
                  onPressed: _isExporting ? null : () => _handleExport(f),
                  icon: _isExporting
                      ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                      : const Icon(Icons.download),
                ),
                IconButton(
                  tooltip: 'Delete',
                  onPressed: () => deleteFont(f),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}