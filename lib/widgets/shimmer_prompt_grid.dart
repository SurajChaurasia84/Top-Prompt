import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';

/// YouTube-style smooth pulsating shimmer placeholder grid
class ShimmerPromptGrid extends StatefulWidget {
  final bool isDark;
  const ShimmerPromptGrid({super.key, required this.isDark});

  @override
  State<ShimmerPromptGrid> createState() => _ShimmerPromptGridState();
}

class _ShimmerPromptGridState extends State<ShimmerPromptGrid>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);

    _anim = Tween<double>(begin: 0.35, end: 0.75).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  // Pre-determined heights for realistic Pinterest/YouTube-like staggered skeleton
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
    final baseColor = widget.isDark
        ? const Color(0xFF27272A)
        : const Color(0xFFE4E4E7);

    return AnimatedBuilder(
      animation: _anim,
      builder: (context, child) {
        return Opacity(
          opacity: _anim.value,
          child: child,
        );
      },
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
                  child: Stack(
                    children: [
                      // Top pill skeleton
                      Positioned(
                        top: 10,
                        left: 10,
                        child: Container(
                          width: 48,
                          height: 18,
                          decoration: BoxDecoration(
                            color: widget.isDark
                                ? const Color(0xFF3F3F46)
                                : const Color(0xFFD4D4D8),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                      // Bottom text skeleton
                      Positioned(
                        bottom: 12,
                        left: 10,
                        right: 10,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              height: 12,
                              width: double.infinity,
                              decoration: BoxDecoration(
                                color: widget.isDark
                                    ? const Color(0xFF3F3F46)
                                    : const Color(0xFFD4D4D8),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              height: 10,
                              width: 60,
                              decoration: BoxDecoration(
                                color: widget.isDark
                                    ? const Color(0xFF3F3F46)
                                    : const Color(0xFFD4D4D8),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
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
