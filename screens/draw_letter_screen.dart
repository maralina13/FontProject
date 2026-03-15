import 'package:flutter/material.dart';

import '../services/persistence_service.dart';
import '../stores/glyph_store.dart';
import '../widgets/glyph_painter.dart';

class DrawLetterScreen extends StatefulWidget {
  final String letter;

  const DrawLetterScreen({super.key, required this.letter});

  @override
  State<DrawLetterScreen> createState() => _DrawLetterScreenState();
}

class _DrawLetterScreenState extends State<DrawLetterScreen> {
  /// Ham (işlenmemiş) stroke'lar — asla değişmez
  late List<List<Offset>> _rawStrokes;

  /// Şu an çizilen stroke (exp. smoothing uygulanmış)
  List<Offset> currentStroke = [];

  Size canvasSize = const Size(1, 1);
  double strokeWidthPx = 8;
  bool showGuides = true;

  // 0.0 = ham çizgi  |  1.0 = maksimum yumuşatma
  double _smoothing = 0.5;

  // Thickness yalnızca ilk layout'ta GlyphStore'dan yüklenir
  bool _strokeWidthLoaded = false;

  /// Multi-pass weighted average — her pass'te %25 yumuşatma.
  /// Sürekli bir parametre (0.0–1.0) ile çalışır, slider'a doğrudan reaktif.
  List<Offset> _smoothStroke(List<Offset> pts, double amount) {
    if (amount < 0.01 || pts.length < 3) return pts;
    final passes = (amount * 10).round(); // 0–10 pass
    var result = pts;
    for (int p = 0; p < passes; p++) {
      final s = <Offset>[result.first];
      for (int i = 1; i < result.length - 1; i++) {
        s.add(Offset(
          (result[i - 1].dx + result[i].dx * 2 + result[i + 1].dx) / 4,
          (result[i - 1].dy + result[i].dy * 2 + result[i + 1].dy) / 4,
        ));
      }
      s.add(result.last);
      result = s;
    }
    return result;
  }

  /// Tamamlanmış stroke'lar — slider her değişince anında yeniden hesaplanır
  List<List<Offset>> get _displayStrokes =>
      _rawStrokes.map((s) => _smoothStroke(s, _smoothing)).toList();

  /// Çizilirken görünen stroke — slider pozisyonuna göre yumuşak
  List<Offset> get _smoothedCurrentStroke =>
      _smoothStroke(currentStroke, _smoothing);

  @override
  void initState() {
    super.initState();
    _rawStrokes = List<List<Offset>>.from(
      (GlyphStore.glyphs[widget.letter] ?? []).map(
        (s) => List<Offset>.from(s),
      ),
    );
  }

  // ── Smoothing algorithms ──────────────────────────────────────────────────

  // ── Stroke handlers ───────────────────────────────────────────────────────

  void _startStroke(Offset p) {
    final norm = Offset(p.dx / canvasSize.width, p.dy / canvasSize.height);
    currentStroke = [norm];
    setState(() {});
  }

  void _addPoint(Offset p) {
    if (currentStroke.isEmpty) return;
    // Ham nokta — smoothing render'da uygulanır
    currentStroke.add(Offset(p.dx / canvasSize.width, p.dy / canvasSize.height));
    setState(() {});
  }

  void _endStroke() {
    if (currentStroke.length >= 2) {
      // Ham stroke'u sakla, smoothing render'da uygulanır
      _rawStrokes.add(List<Offset>.from(currentStroke));
    }
    currentStroke = [];
    setState(() {});
  }

  void _undo() {
    setState(() {
      if (currentStroke.isNotEmpty) {
        currentStroke = [];
      } else if (_rawStrokes.isNotEmpty) {
        _rawStrokes.removeLast();
      }
    });
  }

  void _clear() => setState(() {
        _rawStrokes.clear();
        currentStroke = [];
      });

  void _save() {
    // Kayıt sırasında mevcut smoothing seviyesi uygulanmış halini sakla
    GlyphStore.glyphs[widget.letter] = _displayStrokes;
    GlyphStore.strokeFactor[widget.letter] =
        strokeWidthPx / canvasSize.shortestSide;
    PersistenceService.saveGlyphs();
    Navigator.pop(context, true);
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F7FC),
      appBar: _buildAppBar(),
      body: Column(
        children: [
          _buildCanvas(),
          _buildToolbar(),
        ],
      ),
    );
  }

  AppBar _buildAppBar() {
    return AppBar(
      backgroundColor: const Color(0xFFF8F7FC),
      elevation: 0,
      centerTitle: true,
      leading: IconButton(
        icon: const Icon(Icons.close_rounded),
        onPressed: () => Navigator.pop(context),
      ),
      title: Column(
        children: [
          const Text(
            'Drawing',
            style: TextStyle(fontSize: 11, color: Color(0xFF9CA3AF)),
          ),
          Text(
            widget.letter,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1E1B4B),
              height: 1.1,
            ),
          ),
        ],
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: FilledButton.icon(
            onPressed: _rawStrokes.isEmpty ? null : _save,
            icon: const Icon(Icons.check_rounded, size: 18),
            label: const Text('Save'),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF7C3AED),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              textStyle: const TextStyle(fontWeight: FontWeight.w700),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCanvas() {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFE5E7EB)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF7C3AED).withValues(alpha: 0.08),
                blurRadius: 20,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LayoutBuilder(
              builder: (context, constraints) {
                canvasSize = Size(constraints.maxWidth, constraints.maxHeight);

                // Kayıtlı kalınlığı yalnızca ilk layout'ta yükle
                if (!_strokeWidthLoaded) {
                  final saved = GlyphStore.strokeFactor[widget.letter];
                  if (saved != null) {
                    strokeWidthPx =
                        (saved * canvasSize.shortestSide).clamp(2.0, 24.0);
                  }
                  _strokeWidthLoaded = true;
                }

                return GestureDetector(
                  onPanStart: (d) => _startStroke(d.localPosition),
                  onPanUpdate: (d) => _addPoint(d.localPosition),
                  onPanEnd: (_) => _endStroke(),
                  child: CustomPaint(
                    size: canvasSize,
                    painter: GlyphPainter(
                      glyph: widget.letter,
                      strokes: _displayStrokes,
                      currentStroke: _smoothedCurrentStroke,
                      strokeWidthPx: strokeWidthPx,
                      showGuides: showGuides,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildToolbar() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Satır 1: aksiyonlar ──────────────────────────────────────────
          Row(
            children: [
              _ToolButton(
                icon: Icons.undo_rounded,
                tooltip: 'Undo',
                onTap: (_rawStrokes.isNotEmpty || currentStroke.isNotEmpty)
                    ? _undo
                    : null,
              ),
              const SizedBox(width: 4),
              _ToolButton(
                icon: Icons.layers_clear_rounded,
                tooltip: 'Clear all',
                onTap: _rawStrokes.isNotEmpty ? _clear : null,
                destructive: true,
              ),
              const Spacer(),
              _ToolButton(
                icon: showGuides
                    ? Icons.grid_on_rounded
                    : Icons.grid_off_rounded,
                tooltip: showGuides ? 'Hide guides' : 'Show guides',
                onTap: () => setState(() => showGuides = !showGuides),
                active: showGuides,
              ),
            ],
          ),

          const SizedBox(height: 4),
          Divider(height: 1, color: Colors.grey.shade100),
          const SizedBox(height: 8),

          // ── Satır 2: slider'lar ──────────────────────────────────────────
          Row(
            children: [
              // Thickness
              const Icon(Icons.brush_rounded, size: 15,
                  color: Color(0xFF9CA3AF)),
              const SizedBox(width: 4),
              Expanded(child: _buildSlider(
                value: strokeWidthPx,
                min: 2, max: 24,
                onChanged: (v) => setState(() => strokeWidthPx = v),
              )),

              // Divider
              Container(
                width: 1, height: 20,
                margin: const EdgeInsets.symmetric(horizontal: 10),
                color: const Color(0xFFE5E7EB),
              ),

              // Smoothing
              const Icon(Icons.auto_fix_high_rounded, size: 15,
                  color: Color(0xFF9CA3AF)),
              const SizedBox(width: 4),
              Expanded(child: _buildSlider(
                value: _smoothing,
                min: 0, max: 1,
                onChanged: (v) => setState(() => _smoothing = v),
                color: const Color(0xFF10B981),
              )),
            ],
          ),

          // ── Satır 3: label'lar ───────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Row(
              children: [
                const SizedBox(width: 19),
                Expanded(
                  child: Text(
                    'Thickness  ${strokeWidthPx.round()}px',
                    style: const TextStyle(
                        fontSize: 9, color: Color(0xFFB0B7C3)),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(width: 21),
                Expanded(
                  child: Text(
                    _smoothingLabel,
                    style: const TextStyle(
                        fontSize: 9, color: Color(0xFFB0B7C3)),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String get _smoothingLabel {
    if (_smoothing < 0.2) return 'Smoothing  Off';
    if (_smoothing < 0.45) return 'Smoothing  Low';
    if (_smoothing < 0.7) return 'Smoothing  Med';
    if (_smoothing < 0.9) return 'Smoothing  High';
    return 'Smoothing  Max';
  }

  Widget _buildSlider({
    required double value,
    required double min,
    required double max,
    required ValueChanged<double> onChanged,
    Color color = const Color(0xFF7C3AED),
  }) {
    return SliderTheme(
      data: SliderTheme.of(context).copyWith(
        trackHeight: 3,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
        activeTrackColor: color,
        thumbColor: color,
        inactiveTrackColor: color.withValues(alpha: 0.15),
        overlayColor: color.withValues(alpha: 0.12),
      ),
      child: Slider(value: value, min: min, max: max, onChanged: onChanged),
    );
  }
}

// ── Tool button ───────────────────────────────────────────────────────────────

class _ToolButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;
  final bool destructive;
  final bool active;

  const _ToolButton({
    required this.icon,
    required this.tooltip,
    this.onTap,
    this.destructive = false,
    this.active = false,
  });

  @override
  Widget build(BuildContext context) {
    final disabled = onTap == null;
    final Color iconColor;
    final Color bg;

    if (disabled) {
      iconColor = const Color(0xFFD1D5DB);
      bg = Colors.transparent;
    } else if (active) {
      iconColor = const Color(0xFF7C3AED);
      bg = const Color(0xFFEDE9FE);
    } else if (destructive) {
      iconColor = const Color(0xFFEF4444);
      bg = Colors.transparent;
    } else {
      iconColor = const Color(0xFF4B5563);
      bg = Colors.transparent;
    }

    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 20, color: iconColor),
        ),
      ),
    );
  }
}
