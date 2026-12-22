import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Android TV / kumanda dostu giriş odak düğümü.
///
/// Sistem klavyesi kapanınca `EditableText.connectionClosed` odağı düşürmek
/// için `focusNode.unfocus()` çağırır. Bu düğüm çağrıyı yutar; odak metin
/// kutusunda kalır, böylece kumandayla aşağı inip diğer öğelere ulaşılabilir.
/// Klavye kapalıyken OK/Enter girişi yeniden açar. D-pad ile başka öğeye geçiş
/// `unfocus()` çağırmadığı için engellenmez.
class HStreamInputFocusNode extends FocusNode {
  HStreamInputFocusNode({super.debugLabel}) {
    onKeyEvent = _handleKey;
    addListener(_handleFocusChange);
  }

  bool _disposed = false;
  bool _inputClosed = false;

  @override
  void unfocus({UnfocusDisposition disposition = UnfocusDisposition.scope}) {
    if (hasFocus && canRequestFocus && !_disposed) {
      _inputClosed = true;
      return;
    }
    super.unfocus(disposition: disposition);
  }

  void _handleFocusChange() {
    if (!hasFocus) _inputClosed = false;
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent || !hasFocus) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    final direction = switch (key) {
      LogicalKeyboardKey.arrowUp => TraversalDirection.up,
      LogicalKeyboardKey.arrowDown => TraversalDirection.down,
      LogicalKeyboardKey.arrowLeft => TraversalDirection.left,
      LogicalKeyboardKey.arrowRight => TraversalDirection.right,
      _ => null,
    };
    if (direction != null) {
      // Klavye kapalıyken yön tuşları yazı seçmek yerine odak gezdirir.
      // Android TV'de tek satırlı alanlarda yukarı/aşağı her zaman odak
      // taşır; aksi hâlde EditableText bu tuşları yakalayıp kullanıcıyı
      // metin kutusunda kilitler.
      final closed = _inputClosed;
      final vertical =
          direction == TraversalDirection.up ||
          direction == TraversalDirection.down;
      if (closed ||
          (vertical && defaultTargetPlatform == TargetPlatform.android)) {
        final moved = focusInDirection(direction);
        if (moved) return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }
    if (!_inputClosed) return KeyEventResult.ignored;
    final activate =
        key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter ||
        key == LogicalKeyboardKey.select ||
        key == LogicalKeyboardKey.gameButtonA ||
        key == LogicalKeyboardKey.space;
    if (!activate) return KeyEventResult.ignored;
    _inputClosed = false;
    // Önce odak gerçekten düşer (EditableText bağlantıyı kapatsın), sonra
    // sonraki mikro görevde geri alınır; odak değişimi klavyeyi yeniden açar.
    super.unfocus();
    scheduleMicrotask(() {
      if (!_disposed && !hasFocus) requestFocus();
    });
    return KeyEventResult.handled;
  }

  @override
  void dispose() {
    _disposed = true;
    removeListener(_handleFocusChange);
    onKeyEvent = null;
    super.dispose();
  }
}

/// TV/kumanda dostu metin kutusu.
///
/// Dışarıdan odak düğümü verilmediyse [HStreamInputFocusNode] oluşturup
/// yönetir; böylece tüm form alanlarında klavye kapanınca odak kaybolmaz.
class HStreamTextField extends StatefulWidget {
  const HStreamTextField({
    super.key,
    this.controller,
    this.focusNode,
    this.autofocus = false,
    this.enabled,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.autocorrect,
    this.enableSuggestions,
    this.autofillHints,
    this.onChanged,
    this.onSubmitted,
    this.onTap,
    this.style,
    this.textAlign = TextAlign.start,
    this.maxLength,
    this.inputFormatters,
    this.decoration,
    this.debugLabel,
  });

  final TextEditingController? controller;

  /// Verilirse dışarıdaki düğüm kullanılır (ör. [HStreamInputFocusNode]).
  final FocusNode? focusNode;
  final bool autofocus;
  final bool? enabled;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final bool? autocorrect;
  final bool? enableSuggestions;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onTap;
  final TextStyle? style;
  final TextAlign textAlign;
  final int? maxLength;
  final List<TextInputFormatter>? inputFormatters;
  final InputDecoration? decoration;
  final String? debugLabel;

  @override
  State<HStreamTextField> createState() => _HStreamTextFieldState();
}

class _HStreamTextFieldState extends State<HStreamTextField> {
  HStreamInputFocusNode? _internalFocus;

  FocusNode get _focusNode => widget.focusNode ?? _internalFocus!;

  @override
  void initState() {
    super.initState();
    if (widget.focusNode == null) {
      _internalFocus = HStreamInputFocusNode(
        debugLabel: widget.debugLabel ?? 'hstream-text-field',
      );
    }
  }

  @override
  void didUpdateWidget(covariant HStreamTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode == widget.focusNode) return;
    if (widget.focusNode == null) {
      _internalFocus ??= HStreamInputFocusNode(
        debugLabel: widget.debugLabel ?? 'hstream-text-field',
      );
    } else {
      _internalFocus?.dispose();
      _internalFocus = null;
    }
  }

  @override
  void dispose() {
    _internalFocus?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: widget.controller,
      focusNode: _focusNode,
      autofocus: widget.autofocus,
      enabled: widget.enabled,
      obscureText: widget.obscureText,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      autocorrect: widget.autocorrect,
      enableSuggestions: widget.enableSuggestions ?? true,
      autofillHints: widget.autofillHints,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
      onTap: widget.onTap,
      style: widget.style,
      textAlign: widget.textAlign,
      maxLength: widget.maxLength,
      inputFormatters: widget.inputFormatters,
      decoration: widget.decoration,
    );
  }
}
