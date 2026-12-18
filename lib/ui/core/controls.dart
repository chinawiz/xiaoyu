import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'design.dart';
import '../../l10n/generated/app_localizations.dart';

/// The word every character surface carries (SAFE-06: 界面标明角色是 AI). A
/// compact chip for the tile's corner or the call's status line; it claims
/// its own hits and stays on the chrome of the surface — never over the
/// picture's lower region, where the platform's deep-synthesis mark is
/// burned into the frames (SAFE-07).
class AiBadge extends StatelessWidget {
  const AiBadge({super.key, required this.label});
  final String label;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: const Color(0xB317191F),
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: const Color(0x59C2B7FF)),
    ),
    child: Text(
      label,
      style: const TextStyle(
        fontSize: 10,
        height: 1.2,
        fontWeight: FontWeight.w600,
        color: XiaoyuDesign.lavender,
      ),
    ),
  );
}

/// Only floating actions use glass; opaque and text actions use Flutter buttons.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.child,
    this.onPressed,
    this.primary = false,
    this.accent = false,
    this.destructive = false,
    this.plain = false,
    this.icon,
    this.semanticLabel,
  });
  final Widget child;
  final Widget? icon;
  final String? semanticLabel;
  final VoidCallback? onPressed;
  final bool primary, accent, destructive, plain;
  @override
  Widget build(BuildContext context) {
    final content = icon == null
        ? child
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              icon!,
              const SizedBox(width: 8),
              Flexible(child: child),
            ],
          );
    final color = destructive ? Colors.redAccent : XiaoyuDesign.text;
    final style =
        TextButton.styleFrom(
          foregroundColor: color,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          textStyle: Theme.of(context).textTheme.labelLarge!
              .copyWith(fontSize: 13, fontWeight: FontWeight.w600),
        ).copyWith(
          overlayColor: destructive
              ? const WidgetStatePropertyAll(XiaoyuDesign.dangerPressed)
              : XiaoyuDesign.buttonOverlay,
        );
    if (plain) {
      return TextButton(onPressed: onPressed, style: style, child: content);
    }
    if (primary) {
      return FilledButton(
        onPressed: onPressed,
        style:
            FilledButton.styleFrom(
              backgroundColor: const Color(0xFFE5E5EA),
              foregroundColor: const Color(0xFF121317),
              minimumSize: const Size(48, 48),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            ).copyWith(
              overlayColor: const WidgetStatePropertyAll(
                XiaoyuDesign.primaryPressed,
              ),
            ),
        child: content,
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final scaler = MediaQuery.textScalerOf(context);
        final label =
            semanticLabel ?? (child is Text ? (child as Text).data : null);
        // The package's child doesn't size its lens. Measure text before laying it out.
        final width = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : 160.0;
        final buttonTextStyle = Theme.of(context).textTheme.bodyMedium!
            .copyWith(fontSize: 13, fontWeight: FontWeight.w600, height: 1.4);
        final painter =
            TextPainter(
              text: TextSpan(
                text: label ?? '',
                style: buttonTextStyle.merge(
                  child is Text ? (child as Text).style : null,
                ),
              ),
              textDirection: Directionality.of(context),
              textScaler: scaler,
            )..layout(
              maxWidth: (width - (icon == null ? 32 : 64)).clamp(
                1,
                double.infinity,
              ),
            );
        final height = (painter.height + 24).clamp(48.0, double.infinity);
        painter.dispose();
        return Semantics(
          button: true,
          enabled: onPressed != null,
          label: label,
          excludeSemantics: true,
          onTap: onPressed,
          child: Theme(
            data: Theme.of(context).copyWith(
              highlightColor: destructive
                  ? XiaoyuDesign.dangerPressed
                  : XiaoyuDesign.glassPressed,
            ),
            child: _GlassAction(
              width: width,
              height: height,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              onPressed: onPressed,
              foregroundColor: color,
              fontSize: 13,
              style: XiaoyuDesign.glass(context).copyWith(
                color: destructive
                    ? const Color(0xAA9F2327)
                    : accent
                    ? const Color(0x66C2B7FF)
                    : null,
              ),
              child: DefaultTextStyle(style: buttonTextStyle, child: content),
            ),
          ),
        );
      },
    );
  }
}

class AppIconButton extends StatelessWidget {
  const AppIconButton({
    super.key,
    required this.icon,
    required this.label,
    this.onPressed,
    this.destructive = false,
    this.lite = false,
  });
  final Widget icon;
  final String label;
  final VoidCallback? onPressed;
  final bool destructive, lite;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: onPressed != null,
    label: label,
    onTap: onPressed,
    excludeSemantics: true,
    child: Theme(
      data: Theme.of(context).copyWith(
        highlightColor: destructive
            ? XiaoyuDesign.dangerPressed
            : XiaoyuDesign.glassPressed,
      ),
      child: _GlassAction(
        width: 48,
        height: 48,
        onPressed: onPressed,
        padding: EdgeInsets.zero,
        style: XiaoyuDesign.glass(
          context,
          lite: lite,
        ).copyWith(color: destructive ? const Color(0xCCB92832) : null),
        child: icon,
      ),
    ),
  );
}

/// A wide glass entry, as the Me page has for the account. Glass because it is one
/// button, and the design draws it so. [note] says something worth knowing about what
/// it leads to; with large text it goes under the label instead of beside it.
class AppEntry extends StatelessWidget {
  const AppEntry({
    super.key,
    required this.label,
    required this.onTap,
    this.leading,
    this.note,
  });
  final String label;

  /// Shown in a small pill at the right. `null` when there is nothing to say.
  final String? note;
  final Widget? leading;
  final VoidCallback? onTap;

  static const _padding = 14.0, _glyph = 32.0, _gap = 12.0;

  @override
  Widget build(BuildContext context) {
    final note = this.note, leading = this.leading;
    final scaler = MediaQuery.textScalerOf(context);
    final labelStyle = Theme.of(context).textTheme.bodyMedium!
        .copyWith(fontSize: 13, fontWeight: FontWeight.w600, height: 1.4);
    const noteStyle = TextStyle(
      fontSize: 11,
      height: 1.3,
      color: XiaoyuDesign.lavender,
    );
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: note == null ? label : '$label, $note',
      onTap: onTap,
      excludeSemantics: true,
      child: Theme(
        data: Theme.of(context)
            .copyWith(highlightColor: XiaoyuDesign.glassPressed),
        child: LayoutBuilder(
          builder: (context, constraints) {
            // The package's child doesn't size its lens. Measure the words first.
            final width = constraints.hasBoundedWidth
                ? constraints.maxWidth
                : 160.0;
            final room = math.max(
              1.0,
              width - _padding * 2 - (leading == null ? 0 : _glyph + _gap) - 24,
            );
            double heightOf(String text, TextStyle style, double maxWidth) {
              final painter = TextPainter(
                text: TextSpan(text: text, style: style),
                textDirection: Directionality.of(context),
                textScaler: scaler,
              )..layout(maxWidth: math.max(1.0, maxWidth));
              final height = painter.height;
              painter.dispose();
              return height;
            }

            double widthOf(String text, TextStyle style) {
              final painter = TextPainter(
                text: TextSpan(text: text, style: style),
                textDirection: Directionality.of(context),
                textScaler: scaler,
              )..layout();
              final width = painter.width;
              painter.dispose();
              return width;
            }

            // The pill: its own padding and border around the words.
            final pillWidth = note == null
                ? 0.0
                : widthOf(note, noteStyle) + 18;
            final beside = note != null && scaler.scale(1) < 1.5;
            final pill = note == null
                ? null
                : Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0x1AFFFFFF),
                      border: Border.all(color: const Color(0x26FFFFFF)),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(note, style: noteStyle),
                  );
            final words =
                heightOf(
                  label,
                  labelStyle,
                  beside ? room - pillWidth - 8 : room,
                ) +
                (beside
                    ? 0.0
                    : note == null
                    ? 0.0
                    : heightOf(note, noteStyle, room) + 8);
            final height = math.max(52.0, words + 24);
            return _GlassAction(
              width: width,
              height: height,
              padding: const EdgeInsets.symmetric(horizontal: _padding),
              onPressed: onTap,
              style: XiaoyuDesign.glass(context)
                  .copyWith(shape: const LiquidGlassShape(cornerRadius: 22)),
              child: Row(
                children: [
                  if (leading != null) ...[
                    SizedBox(
                      width: _glyph,
                      height: _glyph,
                      child: DecoratedBox(
                        decoration: const BoxDecoration(
                          color: Color(0x1AFFFFFF),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: IconTheme.merge(
                            data: const IconThemeData(
                              size: 16,
                              color: XiaoyuDesign.text,
                            ),
                            child: leading,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: _gap),
                  ],
                  Expanded(
                    child: beside
                        ? Row(
                            children: [
                              Expanded(child: Text(label, style: labelStyle)),
                              const SizedBox(width: 8),
                              pill!,
                            ],
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(label, style: labelStyle),
                              if (pill != null) ...[
                                const SizedBox(height: 2),
                                pill,
                              ],
                            ],
                          ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.chevron_right,
                    size: 16,
                    color: XiaoyuDesign.muted,
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// The package owns the lens; modern Material owns focus and press feedback.
class _GlassAction extends StatelessWidget {
  const _GlassAction({
    required this.width,
    required this.height,
    required this.padding,
    required this.style,
    required this.child,
    this.onPressed,
    this.foregroundColor = Colors.white,
    this.fontSize = 16,
  });

  final double width, height, fontSize;
  final EdgeInsetsGeometry padding;
  final LiquidGlassStyle style;
  final Widget child;
  final VoidCallback? onPressed;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    final shape =
        style.shape ??
        LiquidGlassShape.roundedRectangle(cornerRadius: height / 2);
    // The press highlight follows the lens's corners as closely as a circle can.
    final radius = BorderRadius.circular(
      shape.cornerRadius.clamp(0.0, height / 2),
    );
    return SizedBox(
      width: width,
      height: height,
      child: LiquidGlassLens(
        style: style.copyWith(shape: shape),
        touch: MediaQuery.disableAnimationsOf(context)
            ? const LiquidGlassTouch()
            : null,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: radius,
            onTap: onPressed,
            child: Padding(
              padding: padding,
              child: Center(
                child: IconTheme.merge(
                  data: IconThemeData(color: foregroundColor, size: 20),
                  child: DefaultTextStyle.merge(
                    style: TextStyle(
                      color: foregroundColor,
                      fontSize: fontSize,
                      fontWeight: FontWeight.w600,
                    ),
                    child: child,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AppField extends StatefulWidget {
  const AppField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.maxLength,
    this.minLines = 1,
    this.maxLines = 1,
    this.onChanged,
    this.enabled = true,
    this.password = false,
    this.autofocus = false,
    this.keyboardType,
    this.oneTimeCode = false,
  });
  final TextEditingController controller;
  final String label;
  final String? hint;
  final int? maxLength;
  final int minLines, maxLines;
  final ValueChanged<String>? onChanged;
  final bool enabled, password, autofocus;

  /// The keyboard offered: an email address, a number, plain words.
  final TextInputType? keyboardType;

  /// For a verification code: digits only, and nothing typed here is corrected,
  /// suggested or learned by the keyboard.
  final bool oneTimeCode;
  @override
  State<AppField> createState() => _AppFieldState();
}

class _AppFieldState extends State<AppField> {
  bool revealed = false;

  // A password, a code or an address is typed exactly; keyboards must not help.
  bool get _personal =>
      widget.password ||
      widget.oneTimeCode ||
      widget.keyboardType == TextInputType.emailAddress;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(widget.label, style: const TextStyle(fontWeight: FontWeight.w600)),
      const SizedBox(height: 6),
      TextField(
        controller: widget.controller,
        // Keep the focused field below pinned chrome when the keyboard moves
        // the caret into view. AppPage includes its toolbar in this inset.
        scrollPadding: EdgeInsets.fromLTRB(
          20,
          MediaQuery.paddingOf(context).top + 20,
          20,
          20,
        ),
        enabled: widget.enabled,
        autofocus: widget.autofocus,
        obscureText: widget.password && !revealed,
        keyboardType: widget.keyboardType,
        autocorrect: !_personal,
        enableIMEPersonalizedLearning: !widget.password && !widget.oneTimeCode,
        enableSuggestions: !_personal,
        // The length limit stays (see the formatters below); a code shows no tally,
        // which would not fit in the narrow row beside its button.
        maxLength: widget.oneTimeCode ? null : widget.maxLength,
        minLines: widget.minLines,
        maxLines: widget.maxLines,
        inputFormatters: [
          if (widget.oneTimeCode) FilteringTextInputFormatter.digitsOnly,
          if (widget.maxLength != null)
            LengthLimitingTextInputFormatter(widget.maxLength),
        ],
        onChanged: widget.onChanged,
        style: const TextStyle(fontSize: 13),
        decoration: InputDecoration(
          hintText: widget.hint ?? widget.label,
          suffixIcon: widget.password
              ? IconButton(
                  onPressed: () => setState(() => revealed = !revealed),
                  icon: Icon(
                    revealed
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    semanticLabel: revealed
                        ? AppLocalizations.of(context).hidePassword
                        : AppLocalizations.of(context).showPassword,
                  ),
                )
              : null,
        ),
      ),
    ],
  );
}

class AppToggle extends StatelessWidget {
  const AppToggle({
    super.key,
    required this.title,
    this.subtitle,
    required this.value,
    this.onChanged,
  });
  final Widget title;
  final Widget? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [title, ?subtitle],
          ),
        ),
        const SizedBox(width: 12),
        Semantics(
          label: title is Text ? (title as Text).data : null,
          toggled: value,
          enabled: onChanged != null,
          excludeSemantics: true,
          onTap: onChanged == null ? null : () => onChanged!(!value),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onChanged == null ? null : () => onChanged!(!value),
            child: SizedBox(
              width: 72,
              height: 48,
              child: Center(
                child: IgnorePointer(
                  ignoring: onChanged == null,
                  child: LiquidGlassSwitch(
                    value: value,
                    onChanged: onChanged ?? (_) {},
                    activeColor: XiaoyuDesign.lavender,
                    reserveSwellRoom: false,
                    style: XiaoyuDesign.glass(context),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class AppLoading extends StatelessWidget {
  const AppLoading({super.key});
  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.all(12),
    child: CircularProgressIndicator(color: XiaoyuDesign.lavender),
  );
}
