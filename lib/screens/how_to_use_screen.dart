import 'package:flutter/material.dart';
import '../constants/app_theme.dart';
import '../widgets/ad_banner_widget.dart';

class HowToUseScreen extends StatelessWidget {
  const HowToUseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final steps = [
      {
        'step': '1',
        'title': 'Browse & Discover',
        'description':
            'Explore top trending prompts across multiple categories or search for specific AI photography concepts in the feed.',
      },
      {
        'step': '2',
        'title': 'Copy the Prompt',
        'description':
            'Tap any prompt card and click "Copy Prompt" for instant 1-tap clipboard copying with animated feedback.',
      },
      {
        'step': '3',
        'title': 'Launch AI Studio',
        'description':
            'Quickly tap "Try ChatGPT" or "Try Gemini" to directly launch your AI generator app or open your favorite creator tool.',
      },
      {
        'step': '4',
        'title': 'Paste & Generate Images',
        'description':
            'Paste the prompt into your AI tool. Customize attributes like face, outfits, lighting, or background to create unique art.',
      },
      {
        'step': '5',
        'title': 'Save to Favorites',
        'description':
            'Tap the heart icon on any prompt card to save it into your Saved collection for instant offline access anytime.',
      },
    ];

    final dividerColor = isDark
        ? Colors.white.withValues(alpha: 0.1)
        : Colors.black.withValues(alpha: 0.08);

    return Scaffold(
      backgroundColor:
          isDark ? AppColors.darkBackground : AppColors.lightBackground,
      appBar: AppBar(
        title: const Text(
          'How To Use',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 18,
            letterSpacing: -0.3,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          children: [
            const SizedBox(height: 10),

            // ── Minimal Centered Steps with Simple Dividers ──
            for (var i = 0; i < steps.length; i++) ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Step & Title (Centered)
                    Text(
                      'Step ${steps[i]['step']}: ${steps[i]['title']}',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                        color: isDark ? Colors.white : const Color(0xFF18181B),
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Description in Small Font (Centered)
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 320),
                      child: Text(
                        steps[i]['description'] as String,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.55,
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.65)
                              : const Color(0xFF6B7280),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Simple Horizontal Divider Between Steps
              if (i < steps.length - 1)
                Divider(
                  height: 1,
                  thickness: 1,
                  color: dividerColor,
                  indent: 20,
                  endIndent: 20,
                ),
            ],

            const SizedBox(height: 40),
          ],
        ),
            ),
            const AdBannerWidget(),
          ],
        ),
      ),
    );
  }
}
