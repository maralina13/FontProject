import 'package:flutter/material.dart';

class FontProject {
  final String id;
  final String name;
  final DateTime createdAt;
  final Map<String, List<List<Offset>>> glyphs;
  final Map<String, double> strokeFactors;

  FontProject({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.glyphs,
    required this.strokeFactors,
  });

  int get glyphsCount => glyphs.length;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'createdAt': createdAt.toIso8601String(),
        'glyphs': glyphs.map(
          (char, strokes) => MapEntry(
            char,
            strokes
                .map((s) => s.map((p) => {'x': p.dx, 'y': p.dy}).toList())
                .toList(),
          ),
        ),
        'strokeFactors': strokeFactors,
      };

  factory FontProject.fromJson(Map<String, dynamic> json) {
    final rawGlyphs = (json['glyphs'] as Map<String, dynamic>).map(
      (char, rawStrokes) => MapEntry(
        char,
        (rawStrokes as List)
            .map((stroke) => (stroke as List)
                .map((p) => Offset(
                      (p['x'] as num).toDouble(),
                      (p['y'] as num).toDouble(),
                    ))
                .toList())
            .toList(),
      ),
    );

    final rawFactors = (json['strokeFactors'] as Map<String, dynamic>).map(
      (k, v) => MapEntry(k, (v as num).toDouble()),
    );

    return FontProject(
      id: json['id'] as String,
      name: json['name'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      glyphs: rawGlyphs,
      strokeFactors: rawFactors,
    );
  }
}
