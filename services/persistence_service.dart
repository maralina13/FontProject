import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import '../models/font_project.dart';
import '../stores/font_library_store.dart';
import '../stores/glyph_store.dart';

class PersistenceService {
  static Future<Directory> get _dir async => getApplicationDocumentsDirectory();

  static Future<File> get _glyphsFile async =>
      File('${(await _dir).path}/glyphs.json');

  static Future<File> get _fontsFile async =>
      File('${(await _dir).path}/fonts.json');

  // ── Init ───────────────────────────────────────────────────────────────────

  static Future<void> init() async {
    await _loadGlyphs();
    await _loadFonts();
  }

  // ── GlyphStore ─────────────────────────────────────────────────────────────

  static Future<void> saveGlyphs() async {
    final data = GlyphStore.glyphs.map(
      (char, strokes) => MapEntry(
        char,
        {
          'strokes': strokes
              .map((s) => s.map((p) => {'x': p.dx, 'y': p.dy}).toList())
              .toList(),
          'strokeFactor': GlyphStore.strokeFactor[char] ?? 0.02,
        },
      ),
    );
    final file = await _glyphsFile;
    await file.writeAsString(jsonEncode(data));
  }

  static Future<void> _loadGlyphs() async {
    try {
      final file = await _glyphsFile;
      if (!await file.exists()) return;

      final raw = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      raw.forEach((char, value) {
        final strokes = (value['strokes'] as List)
            .map((stroke) => (stroke as List)
                .map((p) => Offset(
                      (p['x'] as num).toDouble(),
                      (p['y'] as num).toDouble(),
                    ))
                .toList())
            .toList();

        GlyphStore.glyphs[char] = strokes;
        GlyphStore.strokeFactor[char] =
            (value['strokeFactor'] as num).toDouble();
      });
    } catch (_) {
      // İlk çalıştırmada dosya yoktur, sorun değil
    }
  }

  // ── FontLibraryStore ───────────────────────────────────────────────────────

  static Future<void> saveFonts() async {
    final data = FontLibraryStore.fonts.map((f) => f.toJson()).toList();
    final file = await _fontsFile;
    await file.writeAsString(jsonEncode(data));
  }

  static Future<void> _loadFonts() async {
    try {
      final file = await _fontsFile;
      if (!await file.exists()) return;

      final raw = jsonDecode(await file.readAsString()) as List;
      FontLibraryStore.fonts.clear();
      FontLibraryStore.fonts.addAll(
        raw.map((e) => FontProject.fromJson(e as Map<String, dynamic>)),
      );
    } catch (_) {}
  }
}
