import 'package:flutter/material.dart';

/// Custom single-underline input field with active focus highlight color.
class AuthUnderlineField extends StatefulWidget {
  final String label;
  final TextEditingController controller;
  final IconData prefixIcon;
  final String hintText;
  final bool isPassword;
  final TextInputType keyboardType;
  final bool isCompact;

  const AuthUnderlineField({
    super.key,
    required this.label,
    required this.controller,
    required this.prefixIcon,
    required this.hintText,
    this.isPassword = false,
    this.keyboardType = TextInputType.text,
    this.isCompact = false,
  });

  @override
  State<AuthUnderlineField> createState() => _AuthUnderlineFieldState();
}

class _AuthUnderlineFieldState extends State<AuthUnderlineField> {
  final FocusNode _focusNode = FocusNode();
  bool _isFocused = false;
  bool _obscureText = true;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      if (mounted) {
        setState(() {
          _isFocused = _focusNode.hasFocus;
        });
      }
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: Color(0xFF4A4A4A),
          ),
        ),
        SizedBox(height: widget.isCompact ? 6 : 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Icon(
              widget.prefixIcon,
              size: 18,
              color: _isFocused
                  ? const Color(0xFFE94B64)
                  : const Color(0xFF666666),
            ),
            const SizedBox(width: 8),
            const Text(
              '|',
              style: TextStyle(
                color: Color(0xFFD8D8D8),
                fontSize: 16,
                fontWeight: FontWeight.w300,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: widget.controller,
                focusNode: _focusNode,
                obscureText: widget.isPassword ? _obscureText : false,
                keyboardType: widget.keyboardType,
                style: const TextStyle(
                  fontSize: 14,
                  color: Color(0xFF2B2B2B),
                  fontWeight: FontWeight.w500,
                ),
                decoration: InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  errorBorder: InputBorder.none,
                  disabledBorder: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 4),
                  hintText: widget.hintText,
                  hintStyle: const TextStyle(
                    color: Color(0xFF9E9E9E),
                    fontSize: 14,
                  ),
                ),
              ),
            ),
            if (widget.isPassword)
              GestureDetector(
                onTap: () => setState(() => _obscureText = !_obscureText),
                child: Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Icon(
                    _obscureText
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 18,
                    color: _isFocused
                        ? const Color(0xFFE94B64)
                        : const Color(0xFFB0B0B0),
                  ),
                ),
              ),
          ],
        ),
        AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          margin: const EdgeInsets.only(top: 6),
          height: _isFocused ? 2.0 : 1.2,
          color: _isFocused ? const Color(0xFFE94B64) : const Color(0xFFD8D8D8),
        ),
      ],
    );
  }
}
