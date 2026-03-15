import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../models/font_project.dart';

class TtfExportService {
  static String safeFileName(String input) {
    final cleaned = input
        .replaceAll(RegExp(r'[<>:"/\\|?*\x00-\x1F]'), '_')
        .trim();
    return cleaned.isEmpty ? 'font' : cleaned;
  }
  static Future<void> exportFont(
      BuildContext context, FontProject font) async {
    if (font.glyphs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This font has no glyphs.')),
      );
      return;
    }

    final glyphsJson = _buildGlyphsJson(font);

    final base64Ttf = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => _FontGeneratorPage(
          fontName: font.name,
          glyphsJson: glyphsJson,
        ),
        fullscreenDialog: true,
      ),
    );

    if (base64Ttf == null || !context.mounted) return;

    try {
      final bytes = base64Decode(base64Ttf);
      final dir = await getTemporaryDirectory();
      final safeName = safeFileName(font.name);
      final file = File('${dir.path}/$safeName.ttf');
      await file.writeAsBytes(bytes);

      if (context.mounted) {
        await Share.shareXFiles(
          [XFile(file.path, mimeType: 'font/ttf')],
          subject: font.name,
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e')),
        );
      }
    }
  }

  static String _buildGlyphsJson(FontProject font) {
    final Map<String, dynamic> result = {};
    font.glyphs.forEach((char, strokes) {
      result[char] = {
        'strokes': strokes
            .map((s) => s.map((p) => {'x': p.dx, 'y': p.dy}).toList())
            .toList(),
        'strokeFactor': font.strokeFactors[char] ?? 0.02,
      };
    });
    return jsonEncode(result);
  }
}

// ---------------------------------------------------------------------------
// Internal page: runs opentype.js in a 1×1 WebView, returns base64 TTF
// ---------------------------------------------------------------------------

class _FontGeneratorPage extends StatefulWidget {
  final String fontName;
  final String glyphsJson;

  const _FontGeneratorPage({
    required this.fontName,
    required this.glyphsJson,
  });

  @override
  State<_FontGeneratorPage> createState() => _FontGeneratorPageState();
}

class _FontGeneratorPageState extends State<_FontGeneratorPage> {
  late final WebViewController _controller;
  String _status = 'Loading opentype.js…';
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..addJavaScriptChannel(
        'FontResult',
        onMessageReceived: (msg) {
          if (mounted) Navigator.of(context).pop(msg.message);
        },
      )
      ..addJavaScriptChannel(
        'FontError',
        onMessageReceived: (msg) {
          if (mounted) {
            setState(() => _errorMsg = msg.message);
          }
        },
      )
      ..setNavigationDelegate(NavigationDelegate(
        onPageFinished: (_) {
          if (mounted) setState(() => _status = 'Generating font…');
        },
      ));

    _loadAndRun();
  }

  Future<void> _loadAndRun() async {
    final opentypeJs =
        await rootBundle.loadString('assets/js/opentype.min.js');
    _controller.loadHtmlString(_buildHtml(opentypeJs));
  }

  String _buildHtml(String opentypeJs) {
    final jsFontName = jsonEncode(widget.fontName);
    final jsGlyphs = widget.glyphsJson;

    return '''<!DOCTYPE html>
<html><head><meta charset="utf-8"></head>
<body>
<script>$opentypeJs</script>
<script>
// ── Font metrics ──────────────────────────────────────────────
const UPM        = 1000;
const ASCENDER   = 800;
const DESCENDER  = -200;
const BASELINE_Y = 0.7;   // baseline sits at 70% of canvas height (normalized)

// ── Coordinate conversion ─────────────────────────────────────
// Canvas: (0,0)=top-left, (1,1)=bottom-right, baseline at y=0.7
// Font  : baseline=0, y grows upward
function toFX(nx, aw)  { return Math.round(nx * aw); }
function toFY(ny)      { return Math.round(ASCENDER - ny * (ASCENDER / BASELINE_Y)); }

// ── Per-segment unit normals ───────────────────────────────────
function segmentNormals(pts) {
  const ns = [];
  for (let i = 0; i < pts.length - 1; i++) {
    const dx = pts[i+1].x - pts[i].x;
    const dy = pts[i+1].y - pts[i].y;
    const l  = Math.sqrt(dx*dx + dy*dy) || 1;
    ns.push({ x: -dy/l, y: dx/l });
  }
  return ns;
}

// ── Average normals at interior joints ────────────────────────
function avgNormals(pts, segs) {
  const avg = [segs[0]];
  for (let i = 1; i < pts.length - 1; i++) {
    const nx = segs[i-1].x + segs[i].x;
    const ny = segs[i-1].y + segs[i].y;
    const l  = Math.sqrt(nx*nx + ny*ny) || 1;
    avg.push({ x: nx/l, y: ny/l });
  }
  avg.push(segs[segs.length - 1]);
  return avg;
}

// ── Expand centerline → closed filled outline ─────────────────
function strokeOutline(pts, hw) {
  if (pts.length < 2) return [];
  const segs  = segmentNormals(pts);
  const norms = avgNormals(pts, segs);

  const left  = pts.map((p, i) => ({ x: p.x + norms[i].x * hw, y: p.y + norms[i].y * hw }));
  const right = [...pts].reverse().map((p, i) => {
    const ri = pts.length - 1 - i;
    return { x: p.x - norms[ri].x * hw, y: p.y - norms[ri].y * hw };
  });
  return [...left, ...right];
}

// ── Build opentype.Path from all strokes of one glyph ─────────
function buildPath(strokes, strokeFactor, aw) {
  const path = new opentype.Path();
  const hw   = strokeFactor * aw * 0.5;

  for (const stroke of strokes) {
    if (stroke.length < 2) continue;
    const pts     = stroke.map(p => ({ x: toFX(p.x, aw), y: toFY(p.y) }));
    const outline = strokeOutline(pts, hw);
    if (outline.length < 3) continue;

    path.moveTo(outline[0].x, outline[0].y);
    for (let i = 1; i < outline.length; i++) path.lineTo(outline[i].x, outline[i].y);
    path.close();
  }
  return path;
}

// ── Advance width: tightest x extent + right side bearing ─────
function calcAdvanceWidth(strokes) {
  let maxX = 0;
  for (const s of strokes) for (const p of s) if (p.x > maxX) maxX = p.x;
  return Math.round(Math.max(maxX * 700 + 60, 300));
}

// ── Main ──────────────────────────────────────────────────────
window.addEventListener('load', function () {
  try {
    if (typeof opentype === 'undefined') {
      FontError.postMessage('opentype.js failed to load — check internet connection');
      return;
    }

    const fontName   = $jsFontName;
    const glyphsData = $jsGlyphs;

    const glyphs = [
      new opentype.Glyph({ name: '.notdef', unicode: 0,  advanceWidth: 500, path: new opentype.Path() }),
      new opentype.Glyph({ name: 'space',   unicode: 32, advanceWidth: 250, path: new opentype.Path() }),
    ];

    for (const [ch, d] of Object.entries(glyphsData)) {
      const aw   = calcAdvanceWidth(d.strokes);
      const path = buildPath(d.strokes, d.strokeFactor, aw);
      glyphs.push(new opentype.Glyph({
        name:         ch,
        unicode:      ch.codePointAt(0),
        advanceWidth: aw,
        path:         path,
      }));
    }

    const font = new opentype.Font({
      familyName: fontName,
      styleName:  'Regular',
      unitsPerEm: UPM,
      ascender:   ASCENDER,
      descender:  DESCENDER,
      glyphs,
    });

    const ab    = font.toArrayBuffer ? font.toArrayBuffer() : font.arrayBuffer();
    const bytes = new Uint8Array(ab);
    let   bin   = '';
    for (let i = 0; i < bytes.byteLength; i++) bin += String.fromCharCode(bytes[i]);
    FontResult.postMessage(btoa(bin));

  } catch (e) {
    FontError.postMessage(e.toString());
  }
});
</script>
</body></html>''';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // WebView must be in the widget tree to execute JS — kept 1×1 px
          SizedBox(
            height: 1,
            width: 1,
            child: WebViewWidget(controller: _controller),
          ),
          Center(
            child: _errorMsg != null
                ? Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.error_outline,
                            color: Colors.red, size: 48),
                        const SizedBox(height: 12),
                        Text(
                          _errorMsg!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.red),
                        ),
                        const SizedBox(height: 20),
                        FilledButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Close'),
                        ),
                      ],
                    ),
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CircularProgressIndicator(),
                      const SizedBox(height: 20),
                      Text(
                        _status,
                        style: const TextStyle(
                            fontSize: 16, color: Colors.black54),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
