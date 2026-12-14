import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:ui_marirasa/theme/app_theme.dart';

enum AppImageType { food, store, avatar, banner }

class AppImage extends StatelessWidget {
  final String pathOrUrl;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;
  final AppImageType type;

  const AppImage({
    super.key,
    required this.pathOrUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.type = AppImageType.food,
  });

  @override
  Widget build(BuildContext context) {
    Widget imageWidget;

    if (pathOrUrl.startsWith('data:image/')) {
      final separator = pathOrUrl.indexOf(',');
      if (separator < 0) {
        imageWidget = _buildPlaceholder();
      } else {
        try {
          imageWidget = Image.memory(
            base64Decode(pathOrUrl.substring(separator + 1)),
            width: width,
            height: height,
            fit: fit,
            filterQuality: FilterQuality.medium,
            gaplessPlayback: true,
            errorBuilder: (context, error, stackTrace) => _buildPlaceholder(),
          );
        } catch (_) {
          imageWidget = _buildPlaceholder();
        }
      }
    } else if (pathOrUrl.startsWith('http://') ||
        pathOrUrl.startsWith('https://')) {
      imageWidget = Image.network(
        pathOrUrl,
        width: width,
        height: height,
        fit: fit,
        filterQuality: FilterQuality.medium,
        errorBuilder: (context, error, stackTrace) => _buildPlaceholder(),
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return _buildPlaceholder(isLoading: true);
        },
      );
    } else {
      // Asset image
      imageWidget = Image.asset(
        pathOrUrl,
        width: width,
        height: height,
        fit: fit,
        filterQuality: FilterQuality.medium,
        errorBuilder: (context, error, stackTrace) => _buildPlaceholder(),
      );
    }

    if (borderRadius != null) {
      return ClipRRect(borderRadius: borderRadius!, child: imageWidget);
    }

    return imageWidget;
  }

  Widget _buildPlaceholder({bool isLoading = false}) {
    IconData icon;
    Color iconColor = AppColors.primary;

    switch (type) {
      case AppImageType.food:
        icon = Icons.restaurant;
        break;
      case AppImageType.store:
        icon = Icons.storefront;
        break;
      case AppImageType.avatar:
        icon = Icons.person;
        break;
      case AppImageType.banner:
        icon = Icons.image;
        break;
    }

    return Container(
      width: width,
      height: height,
      color: AppColors.primaryLight.withValues(alpha: 0.25),
      child: Center(
        child: isLoading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.primary,
                ),
              )
            : Icon(
                icon,
                color: iconColor,
                size: (width != null && width! < 50) ? 20 : 32,
              ),
      ),
    );
  }
}
