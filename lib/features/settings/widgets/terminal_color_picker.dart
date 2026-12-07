import 'package:material_ui/material_ui.dart';

import '../../../core/terminal/terminal.dart';
import '../../../core/theme/app_tokens.dart';

/// Terminal HSV color picker with 2D Saturation/Value canvas, Hue slider,
/// hex readout, and quick accent swatches.
class TerminalColorPicker extends StatefulWidget {
  /// Creates a [TerminalColorPicker].
  const TerminalColorPicker({
    required this.initialColor,
    required this.onColorChanged,
    super.key,
  });

  /// Initial selected color.
  final Color initialColor;

  /// Callback emitted whenever color changes.
  final ValueChanged<Color> onColorChanged;

  /// Opens a modal terminal bottom sheet returning the picked [Color].
  static Future<Color?> showModal(
    BuildContext context, {
    required Color initialColor,
    String title = 'Pick Accent Color',
  }) async {
    var current = initialColor;
    return showTerminalBottomSheet<Color>(
      context: context,
      title: title,
      builder: (sheetCtx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          TerminalColorPicker(
            initialColor: initialColor,
            onColorChanged: (c) => current = c,
          ),
          const SizedBox(height: AppTokens.space16),
          TerminalButton(
            label: 'Select Color',
            isExpanded: true,
            onPressed: () => Navigator.of(sheetCtx).pop(current),
          ),
        ],
      ),
    );
  }

  @override
  State<TerminalColorPicker> createState() => _TerminalColorPickerState();
}

class _TerminalColorPickerState extends State<TerminalColorPicker> {
  late HSVColor _hsv = HSVColor.fromColor(widget.initialColor);

  void _emit(HSVColor next) {
    setState(() => _hsv = next);
    widget.onColorChanged(next.toColor());
  }

  @override
  Widget build(BuildContext context) {
    final theme = TerminalTheme.of(context);
    final currentColor = _hsv.toColor();
    final hex = currentColor
        .toARGB32()
        .toRadixString(16)
        .padLeft(8, '0')
        .substring(2)
        .toUpperCase();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            const height = 160.0;

            void updateFromOffset(Offset local) {
              final s = (local.dx / width).clamp(0.0, 1.0);
              final v = (1.0 - (local.dy / height)).clamp(0.0, 1.0);
              _emit(_hsv.withSaturation(s).withValue(v));
            }

            return GestureDetector(
              onPanDown: (d) => updateFromOffset(d.localPosition),
              onPanUpdate: (d) => updateFromOffset(d.localPosition),
              child: Container(
                width: width,
                height: height,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(theme.effectiveRadius),
                  border: Border.all(color: theme.borderColor),
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  children: <Widget>[
                    CustomPaint(
                      size: Size(width, height),
                      painter: _SvFieldPainter(hue: _hsv.hue),
                    ),
                    Positioned(
                      left: (_hsv.saturation * width - 10).clamp(0, width - 20),
                      top: ((1 - _hsv.value) * height - 10).clamp(
                        0,
                        height - 20,
                      ),
                      child: Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: currentColor,
                          border: Border.all(color: Colors.white, width: 2.5),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: AppTokens.space12),
        TerminalSlider(
          label: 'Hue',
          value: _hsv.hue,
          min: 0,
          max: 360,
          valueLabel: '${_hsv.hue.round()}°',
          onChanged: (h) => _emit(_hsv.withHue(h)),
        ),
        const SizedBox(height: AppTokens.space8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: currentColor,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: theme.borderColor, width: 1.5),
                  ),
                ),
                const SizedBox(width: AppTokens.space8),
                Text(
                  '#$hex',
                  style: theme.monoStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: theme.foregroundColor,
                  ),
                ),
              ],
            ),
            Wrap(
              spacing: 6,
              children: AppTokens.accentPresets.take(5).map((preset) {
                return GestureDetector(
                  onTap: () => _emit(HSVColor.fromColor(preset)),
                  child: Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: preset,
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(color: theme.borderColor),
                    ),
                  ),
                );
              }).toList(growable: false),
            ),
          ],
        ),
      ],
    );
  }
}

class _SvFieldPainter extends CustomPainter {
  const _SvFieldPainter({required this.hue});

  final double hue;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final pureHue = HSVColor.fromAHSV(1, hue, 1, 1).toColor();
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          colors: <Color>[Colors.white, pureHue],
        ).createShader(rect),
    );
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[Colors.transparent, Colors.black],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_SvFieldPainter oldDelegate) => oldDelegate.hue != hue;
}
