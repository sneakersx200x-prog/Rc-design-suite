// One value, two ways to set it: a slider and a box you can type in.
//
// The app had both, on different screens, and never on the same number: a
// slider that only moved a preview, or a field that gave no hint of the range.
// He asked for the two together - "اعمل شريط لتغيير القيم و جمبه فراغ للكتابه"
// - and for the slider to change the value while it moves, not when he lets go.
//
// So this is one widget with one number behind it:
//
//   - the slider writes the number on every frame of the drag (Slider's
//     onChanged, not onChangeEnd), so the drawing behind it moves with his
//     thumb;
//   - the field writes the same number as he types, so a value he knows
//     exactly (1564 mm) does not have to be reached by dragging;
//   - neither owns the value: both call [onChanged], and the screen's state is
//     the single copy. A slider and a field that keep their own copies drift
//     apart the moment one of them is used, and then the drawing disagrees with
//     the number beside it.
//
// The field is deliberately free: it accepts a number outside the slider's
// range, because the range is a convenience for the thumb, not a limit on the
// engineering. The thumb then sits at the nearest end and the number stands.
//
// Arabic-Indic digits (4، 6.5) are what he types on his own keyboard, so they
// are read as numbers here rather than rejected.
import 'tokens.dart';
import '../design/tokens.dart';

import 'package:material_ui/material_ui.dart';

/// The ASCII form of a number typed on an Arabic keyboard.
///
/// Arabic-Indic 0123456789, the extended Persian forms, the Arabic decimal
/// separator . and the thousands separator ,. The separators are dropped or
/// turned into the point the parser reads; a comma typed as a thousands mark
/// would otherwise end the number at it.
String normalizeDigits(String s) {
  const arabic = '٠١٢٣٤٥٦٧٨٩';
  const persian = '۰۱۲۳۴۵۶۷۸۹';
  var out = s;
  for (var i = 0; i < 10; i++) {
    out = out.replaceAll(arabic[i], '$i').replaceAll(persian[i], '$i');
  }
  return out
      .replaceAll('٫', '.')
      .replaceAll('٬', '')
      .replaceAll('،', '')
      .replaceAll(',', '')
      .replaceAll(' ', '');
}

/// The number in [raw], or null when it is not one.
double? parseNumber(String raw) {
  final t = normalizeDigits(raw).trim();
  if (t.isEmpty) return null;
  if (t == '-' || t == '.' || t == '-.') return null;
  return double.tryParse(t);
}

/// A number as the field prints it: no trailing zeros, at most [digits].
String formatNumber(double v, {int digits = 2}) {
  if (!v.isFinite) return '';
  var s = v.toStringAsFixed(digits);
  if (s.contains('.')) {
    s = s.replaceFirst(RegExp(r'0+$'), '');
    if (s.endsWith('.')) s = s.substring(0, s.length - 1);
  }
  return s;
}

/// A labelled slider with a typing box beside it, one value behind both.
///
/// [ValueRow] takes the value from the screen and reports every change.
/// [ValueRow.field] is the same row with the text owned by a controller, for a
/// screen that has to keep what was typed even when it is not a usable number
/// (the rigid frame stops its calculation and names the field rather than
/// quietly replacing a 0 with a default).
class ValueRow extends StatefulWidget {
  const ValueRow({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.unit = '',
    this.divisions,
    this.step,
    this.enabled = true,
    this.fieldWidth = 66,
    this.labelWidth = 104,
    this.trailing,
    this.hint,
  }) : controller = null;

  const ValueRow.field({
    super.key,
    required this.label,
    required this.controller,
    required this.min,
    required this.max,
    required this.onChanged,
    this.unit = '',
    this.divisions,
    this.step,
    this.enabled = true,
    this.fieldWidth = 66,
    this.labelWidth = 104,
    this.trailing,
    this.hint,
  }) : value = null;

  final String label;

  /// What an empty field says instead of nothing.
  ///
  /// An empty box on a design screen is read as a zero, and a zero is a value
  /// somebody entered. A field that is deliberately not entered - an optional
  /// limit the reader has not stated - says so in the box.
  final String? hint;

  /// The value, for the plain row. Null on a [ValueRow.field].
  final double? value;

  /// The text, for a [ValueRow.field]. Null on a plain row.
  final TextEditingController? controller;

  /// The slider's ends. A typed number outside them is kept, and the thumb
  /// sits at the nearest end.
  final double min, max;

  /// What a slider move reports. Also what a typed number reports, on every
  /// keystroke that makes a number.
  final ValueChanged<double> onChanged;

  final String unit;
  final int? divisions;

  /// The smallest step the thumb takes. Null means the slider is continuous.
  final double? step;

  final bool enabled;

  /// Width of the typing box and of the label column, in pixels. The label is
  /// given a fixed column so the sliders of one screen line up.
  final double fieldWidth, labelWidth;

  /// A word after the unit, for a row that needs one ("حد أقصى", "مقفول").
  final String? trailing;

  @override
  State<ValueRow> createState() => _ValueRowState();
}

class _ValueRowState extends State<ValueRow> {
  TextEditingController? _own;
  final FocusNode _focus = FocusNode();

  TextEditingController get _ctl => widget.controller ?? _own!;

  /// The last number this row reported. A half-typed "-" or an empty field is
  /// not a number, and the thumb has to stay where it was rather than jump to
  /// the minimum while he is still typing.
  late double _last;

  @override
  void initState() {
    super.initState();
    if (widget.controller == null) {
      _own = TextEditingController(
        text: formatNumber(widget.value ?? widget.min),
      );
    }
    _last = parseNumber(_ctl.text) ?? widget.value ?? widget.min;
  }

  @override
  void didUpdateWidget(ValueRow old) {
    super.didUpdateWidget(old);
    final v = widget.value;
    // The slider moved, or the screen set a new value: the field follows. It
    // does not follow while he is typing in it, or the caret jumps to the end
    // on every keystroke.
    if (v != null && !_focus.hasFocus) {
      final text = formatNumber(v);
      if (_ctl.text != text) _ctl.text = text;
      _last = v;
    }
    if (v != null) _last = v;
  }

  @override
  void dispose() {
    _own?.dispose();
    _focus.dispose();
    super.dispose();
  }

  double get _shown {
    final typed = parseNumber(_ctl.text);
    final v = typed ?? _last;
    return v;
  }

  void _fromSlider(double v) {
    final stepped = widget.step == null || widget.step! <= 0
        ? v
        : (v / widget.step!).round() * widget.step!;
    _last = stepped;
    final text = formatNumber(stepped);
    if (_ctl.text != text) _ctl.text = text;
    widget.onChanged(stepped);
  }

  void _fromField(String raw) {
    final v = parseNumber(raw);
    if (v == null) return;
    _last = v;
    widget.onChanged(v);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final muted = context.palette.muted;
    final v = _shown;
    final lo = widget.min < widget.max ? widget.min : widget.max;
    final hi = widget.max > widget.min ? widget.max : widget.min;
    final thumb = v.clamp(lo, hi).toDouble();
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          SizedBox(
            width: widget.labelWidth,
            child: Text(
              widget.label,
              maxLines: 2,
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                fontSize: 10.5,
                height: lineHeight(1.25),
                color: muted,
              ),
            ),
          ),
          Expanded(
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 3,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
                activeTrackColor: p.brand,
                inactiveTrackColor: p.hairline,
                thumbColor: p.brand,
              ),
              child: Slider(
                value: thumb,
                min: lo,
                max: hi,
                divisions: widget.divisions,
                // Live, frame by frame, not on release: he asked for the value
                // to change while the thumb moves.
                onChanged: widget.enabled ? _fromSlider : null,
              ),
            ),
          ),
          SizedBox(
            width: widget.fieldWidth,
            child: Container(
              height: 28,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                color: p.fill,
                border: Border.all(
                  color: _focus.hasFocus ? p.brand : p.hairline,
                ),
              ),
              child: Center(
                child: TextField(
                  controller: _ctl,
                  focusNode: _focus,
                  enabled: widget.enabled,
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.ltr,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  cursorColor: p.brand,
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: p.ink,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                  decoration: InputDecoration(
                    hintText: widget.hint,
                    hintStyle: TextStyle(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                      fontSize: 9,
                      fontWeight: FontWeight.w500,
                      color: muted,
                    ),
                    isDense: true,
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                  ),
                  onChanged: (raw) {
                    setState(() {}); // the thumb follows the typed number
                    _fromField(raw);
                  },
                ),
              ),
            ),
          ),
          SizedBox(
            width: widget.unit.isEmpty && widget.trailing == null ? 4 : 44,
            child: Padding(
              padding: const EdgeInsets.only(left: 5),
              child: Text(
                widget.trailing ?? widget.unit,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textDirection: TextDirection.ltr,
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                  fontSize: 9,
                  color: muted,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
