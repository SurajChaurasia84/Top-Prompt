import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:shimmer/shimmer.dart';

/// YouTube-style sweeping shimmer placeholder grid
class ShimmerPromptGrid extends StatelessWidget {
  final bool isDark;
  final bool showHorizontalSection;

  const ShimmerPromptGrid({
    super.key,
    required this.isDark,
    this.showHorizontalSection = false,
  });

  static const List<double> _mockHeights = [
    220.0,
    180.0,
    260.0,
    200.0,
    240.0,
    190.0,
    210.0,
    250.0,
  ];

  @override
  Widget build(BuildContext context) {
    final baseColor =
        isDark ? const Color(0xFF232327) : const Color(0xFFE4E4E7);
    final highlightColor =
        isDark ? const Color(0xFF3A3A40) : const Color(0xFFF5F5F7);

    return Shimmer.fromColors(
      baseColor: baseColor,
      highlightColor: highlightColor,
      period: const Duration(milliseconds: 1200),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Mock Category Chips Bar ──
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            child: SizedBox(
              height: 30,
              child: ListView(
                scrollDirection: Axis.horizontal,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _buildChipSkeleton(baseColor, 72),
                  const SizedBox(width: 8),
                  _buildChipSkeleton(baseColor, 88),
                  const SizedBox(width: 8),
                  _buildChipSkeleton(baseColor, 64),
                  const SizedBox(width: 8),
                  _buildChipSkeleton(baseColor, 96),
                ],
              ),
            ),
          ),

          if (showHorizontalSection) ...[
            const SizedBox(height: 4),
            // ── Mock Horizontal Slider ──
            SizedBox(
              height: 180,
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                scrollDirection: Axis.horizontal,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: 4,
                itemBuilder: (context, index) {
                  return Container(
                    width: 140,
                    margin: const EdgeInsets.only(right: 6),
                    decoration: BoxDecoration(
                      color: baseColor,
                      borderRadius: BorderRadius.circular(16),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 14),
            // ── Mock "For You" Title ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Container(
                width: 72,
                height: 18,
                decoration: BoxDecoration(
                  color: baseColor,
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],

          // ── Mock Staggered Grid ──
          Expanded(
            child: MasonryGridView.count(
              crossAxisCount: 2,
              mainAxisSpacing: 3,
              crossAxisSpacing: 3,
              padding: const EdgeInsets.only(left: 3, right: 3, bottom: 20),
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _mockHeights.length,
              itemBuilder: (context, index) {
                final h = _mockHeights[index % _mockHeights.length];
                return Container(
                  height: h,
                  decoration: BoxDecoration(
                    color: baseColor,
                    borderRadius: BorderRadius.circular(16),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChipSkeleton(Color color, double width) {
    return Container(
      width: width,
      height: 30,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(999),
      ),
    );
  }
}
