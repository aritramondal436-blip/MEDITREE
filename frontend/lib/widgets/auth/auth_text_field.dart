import 'package:flutter/material.dart';

import '../../core/app_theme.dart';

class AuthTextField extends StatefulWidget {
  const AuthTextField({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.hint,
    required this.icon,
    this.errorText,
    this.obscureText = false,
    this.hasVisibilityToggle = false,
    this.visibilityToggleKey = const Key('password-visibility-toggle'),
    this.keyboardType,
    this.textInputAction,
    this.onSubmitted,
    this.onChanged,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String hint;
  final IconData icon;
  final String? errorText;
  final bool obscureText;
  final bool hasVisibilityToggle;
  final Key visibilityToggleKey;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;

  @override
  State<AuthTextField> createState() => _AuthTextFieldState();
}

class _AuthTextFieldState extends State<AuthTextField> {
  late bool _obscured;

  @override
  void initState() {
    super.initState();
    _obscured = widget.obscureText;
    widget.focusNode.addListener(_handleFocusChange);
  }

  @override
  void didUpdateWidget(covariant AuthTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      oldWidget.focusNode.removeListener(_handleFocusChange);
      widget.focusNode.addListener(_handleFocusChange);
    }
    if (oldWidget.obscureText != widget.obscureText) {
      _obscured = widget.obscureText;
    }
  }

  @override
  void dispose() {
    widget.focusNode.removeListener(_handleFocusChange);
    super.dispose();
  }

  void _handleFocusChange() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final bool focused = widget.focusNode.hasFocus;
    final bool hasError = widget.errorText != null;
    final Color borderColor = hasError
        ? AppColors.danger
        : focused
        ? AppColors.deepEmerald
        : AppColors.border;
    final Color iconBackground = hasError
        ? AppColors.danger.withValues(alpha: 0.1)
        : focused
        ? AppColors.deepEmerald.withValues(alpha: 0.12)
        : AppColors.aquaMist;
    final Color iconColor = hasError
        ? AppColors.danger
        : focused
        ? AppColors.deepEmerald
        : AppColors.deepTeal;

    final Widget? suffix = widget.hasVisibilityToggle
        ? IconButton(
            key: widget.visibilityToggleKey,
            padding: EdgeInsets.zero,
            visualDensity: VisualDensity.compact,
            icon: Icon(
              _obscured
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              size: 19,
              color: AppColors.darkNavy.withValues(alpha: 0.7),
            ),
            onPressed: () => setState(() => _obscured = !_obscured),
          )
        : null;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: borderColor,
          width: focused || hasError ? 1.7 : 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: hasError
                ? AppColors.danger.withValues(alpha: 0.08)
                : focused
                ? AppColors.deepEmerald.withValues(alpha: 0.12)
                : AppColors.aquaLight.withValues(alpha: 0.45),
            blurRadius: focused || hasError ? 16 : 8,
            offset: Offset(0, focused || hasError ? 5 : 3),
          ),
        ],
      ),
      child: TextField(
        controller: widget.controller,
        focusNode: widget.focusNode,
        obscureText: _obscured,
        keyboardType: widget.keyboardType,
        textInputAction: widget.textInputAction,
        onSubmitted: widget.onSubmitted,
        onChanged: widget.onChanged,
        cursorColor: AppColors.deepEmerald,
        style: const TextStyle(
          color: AppColors.darkNavy,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
        decoration: InputDecoration(
          hintText: widget.hint,
          errorText: widget.errorText,
          errorMaxLines: 2,
          filled: false,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          errorBorder: InputBorder.none,
          focusedErrorBorder: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          prefixIcon: Padding(
            padding: const EdgeInsets.only(left: 10, right: 8),
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(color: iconBackground, shape: BoxShape.circle),
              child: Icon(widget.icon, size: 18, color: iconColor),
            ),
          ),
          prefixIconConstraints: const BoxConstraints(minWidth: 56, minHeight: 34),
          suffixIcon: suffix,
          suffixIconConstraints: const BoxConstraints(minWidth: 48, minHeight: 34),
          hintStyle: const TextStyle(
            color: AppColors.subtle,
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
          ),
          errorStyle: const TextStyle(
            color: AppColors.danger,
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
