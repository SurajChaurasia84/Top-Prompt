import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

class CachedPromptImage extends StatelessWidget {
  final String imageUrl;
  final double? width;
  final double? height;
  final BoxFit fit;
  final double placeholderHeight;
  final Widget? placeholder;
  final Widget? errorWidget;

  const CachedPromptImage({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.fit = BoxFit.fitWidth,
    this.placeholderHeight = 180,
    this.placeholder,
    this.errorWidget,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return CachedNetworkImage(
      imageUrl: imageUrl,
      width: width,
      height: height,
      fit: fit,
      fadeInDuration: Duration.zero,
      fadeOutDuration: Duration.zero,
      placeholderFadeInDuration: Duration.zero,
      placeholder: (ctx, url) =>
          placeholder ??
          Container(
            height: height ?? placeholderHeight,
            width: width,
            color: isDark ? const Color(0xFF27272A) : const Color(0xFFE4E4E7),
          ),
      errorWidget: (ctx, url, err) =>
          errorWidget ??
          Container(
            color: isDark ? const Color(0xFF2A2A2A) : Colors.grey[200],
            padding: const EdgeInsets.symmetric(vertical: 30),
            child: const Center(
              child: Icon(
                Icons.broken_image_outlined,
                color: Colors.grey,
                size: 28,
              ),
            ),
          ),
    );
  }
}
