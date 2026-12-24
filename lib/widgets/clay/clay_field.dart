import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimensions.dart';
import 'clay_decoration.dart';

/// Muted caps label used above fields and for section headers.
class ClayLabel extends StatelessWidget {
  final String text;
  final Color color;
  final EdgeInsetsGeometry padding;

  const ClayLabel(this.text, {super.key, this.color = AppColors.textMuted, this.padding = EdgeInsets.zero});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: AppDimensions.fontXs + 0.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.1,
        ),
      ),
    );
  }
}

/// Sunken well with the text inside, label above in muted caps.
/// Focus updates the label tint crisply with no animated depth/blur repaint.
class ClayField extends StatefulWidget {
  final TextEditingController? controller;
  final String? label;
  final String? hint;
  final int? maxLines;
  final int? minLines;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final bool autofocus;
  final bool enabled;
  final bool readOnly;
  final Widget? prefix;
  final Widget? suffix;
  final TextStyle? style;
  final FocusNode? focusNode;
  final TextAlign textAlign;
  final EdgeInsetsGeometry contentPadding;
  final double radius;
  final bool monospace;

  const ClayField({
    super.key,
    this.controller,
    this.label,
    this.hint,
    this.maxLines = 1,
    this.minLines,
    this.onChanged,
    this.onSubmitted,
    this.keyboardType,
    this.inputFormatters,
    this.autofocus = false,
    this.enabled = true,
    this.readOnly = false,
    this.prefix,
    this.suffix,
    this.style,
    this.focusNode,
    this.textAlign = TextAlign.start,
    this.contentPadding = const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    this.radius = AppDimensions.radiusClaySm,
    this.monospace = false,
  });

  @override
  State<ClayField> createState() => _ClayFieldState();
}

class _ClayFieldState extends State<ClayField> {
  late FocusNode _focus;
  bool _ownsFocus = false;
  bool _hasFocus = false;

  @override
  void initState() {
    super.initState();
    _focus = widget.focusNode ?? FocusNode();
    _ownsFocus = widget.focusNode == null;
    _hasFocus = _focus.hasFocus;
    _focus.addListener(_onFocus);
  }

  @override
  void didUpdateWidget(ClayField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      _focus.removeListener(_onFocus);
      if (_ownsFocus) _focus.dispose();
      _focus = widget.focusNode ?? FocusNode();
      _ownsFocus = widget.focusNode == null;
      _hasFocus = _focus.hasFocus;
      _focus.addListener(_onFocus);
    }
  }

  void _onFocus() {
    if (_hasFocus == _focus.hasFocus || !mounted) return;
    setState(() => _hasFocus = _focus.hasFocus);
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocus);
    if (_ownsFocus) _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textStyle = (widget.style ??
            const TextStyle(
              color: AppColors.textPrimary,
              fontSize: AppDimensions.fontMd,
              fontWeight: FontWeight.w600,
              height: 1.35,
            ))
        .copyWith(fontFamily: widget.monospace ? 'monospace' : null);

    Widget well = Container(
      decoration: ClayDecoration.well(
        radius: widget.radius,
        depth: 5,
        shadeOpacity: _hasFocus ? 0.18 : 0.14,
      ),
      child: TextField(
        controller: widget.controller,
        focusNode: _focus,
        maxLines: widget.maxLines,
        minLines: widget.minLines,
        onChanged: widget.onChanged,
        onSubmitted: widget.onSubmitted,
        keyboardType: widget.keyboardType,
        inputFormatters: widget.inputFormatters,
        autofocus: widget.autofocus,
        enabled: widget.enabled,
        readOnly: widget.readOnly,
        textAlign: widget.textAlign,
        cursorColor: AppColors.primary,
        style: textStyle,
        decoration: InputDecoration(
          hintText: widget.hint,
          hintStyle: textStyle.copyWith(color: AppColors.textMuted, fontWeight: FontWeight.w500),
          isDense: true,
          contentPadding: widget.contentPadding,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          disabledBorder: InputBorder.none,
          prefixIcon: widget.prefix,
          suffixIcon: widget.suffix,
          prefixIconConstraints: const BoxConstraints(minWidth: 40, minHeight: 40),
          suffixIconConstraints: const BoxConstraints(minWidth: 40, minHeight: 40),
        ),
      ),
    );

    if (!widget.enabled) {
      well = Opacity(opacity: 0.6, child: well);
    }

    return RepaintBoundary(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.label != null)
            ClayLabel(
              widget.label!,
              color: _hasFocus ? AppColors.primary : AppColors.textMuted,
              padding: const EdgeInsets.only(left: 4, bottom: 6),
            ),
          well,
        ],
      ),
    );
  }
}
