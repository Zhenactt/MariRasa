import 'package:flutter/material.dart';

/// Full topographic wave header from the official Figma design (without black phone indicator)
class TopographicWaveHeader extends StatelessWidget {
  final double height;
  final String imagePath;
  final BoxFit fit;
  final Alignment alignment;

  const TopographicWaveHeader({
    super.key,
    required this.height,
    this.imagePath = 'assets/images/auth_wave_header.png',
    this.fit = BoxFit.cover,
    this.alignment = Alignment.topCenter,
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    return SizedBox(
      width: width,
      height: height,
      child: Image.asset(
        imagePath,
        width: width,
        height: height,
        fit: fit,
        alignment: alignment,
        filterQuality: FilterQuality.medium,
      ),
    );
  }
}
