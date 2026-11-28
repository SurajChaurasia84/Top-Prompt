// lib/screens/fallback_screen.dart
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class FallbackScreen extends StatefulWidget {
  final Future<void> Function() onRetry;
  final String? title;

  const FallbackScreen({
    super.key,
    required this.onRetry,
    this.title,
  });

  @override
  State<FallbackScreen> createState() => _FallbackScreenState();
}

class _FallbackScreenState extends State<FallbackScreen>
    with SingleTickerProviderStateMixin {
  bool _isRetrying = false;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _contactSupport(BuildContext context) async {
    final Uri emailLaunchUri = Uri(
      scheme: 'mailto',
      path: 'topprompt.app@gmail.com',
      queryParameters: {
        'subject': 'Support & Feedback - Top Prompt',
      },
    );
    try {
      if (await canLaunchUrl(emailLaunchUri)) {
        await launchUrl(emailLaunchUri);
      } else {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Could not open email client.'),
            ),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
          ),
        );
      }
    }
  }

  Future<void> _handleRetry() async {
    if (_isRetrying) return;
    setState(() => _isRetrying = true);
    try {
      await widget.onRetry();
    } finally {
      if (mounted) {
        setState(() => _isRetrying = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final title = widget.title ?? "We'll Be Right Back!";

    return RefreshIndicator(
      color: isDark ? Colors.white : const Color(0xFF18181B),
      onRefresh: _handleRetry,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: constraints.maxHeight,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const SizedBox(height: 20),

                    // ── Concentric Glowing Radar / Cloud Graphic ──
                    ScaleTransition(
                      scale: _pulseAnimation,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // Outer ring
                          Container(
                            width: 140,
                            height: 140,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.03)
                                  : Colors.black.withValues(alpha: 0.02),
                              border: Border.all(
                                color: isDark
                                    ? Colors.white.withValues(alpha: 0.07)
                                    : Colors.black.withValues(alpha: 0.05),
                                width: 1.5,
                              ),
                            ),
                          ),
                          // Middle ring
                          Container(
                            width: 104,
                            height: 104,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isDark
                                  ? const Color(0xFF1E1E24)
                                  : const Color(0xFFF3F4F6),
                              border: Border.all(
                                color: isDark
                                    ? Colors.white.withValues(alpha: 0.12)
                                    : Colors.black.withValues(alpha: 0.08),
                                width: 1,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(
                                    alpha: isDark ? 0.3 : 0.06,
                                  ),
                                  blurRadius: 16,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Center(
                              child: Icon(
                                Icons.wifi_tethering_off_rounded,
                                size: 48,
                                color: isDark
                                    ? Colors.white.withValues(alpha: 0.85)
                                    : const Color(0xFF333333),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 32),

                    // ── Catchy Headline ──
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        letterSpacing: -0.4,
                        color: isDark
                            ? Colors.white
                            : const Color(0xFF18181B),
                      ),
                    ),

                    const SizedBox(height: 10),

                    // ── Friendly Reassuring Subtitle with Bold Contact Us Link ──
                    Text.rich(
                      TextSpan(
                        text: "We are currently curating and stocking up fresh AI prompts. Please pull down to refresh or check back shortly. ",
                        style: TextStyle(
                          fontSize: 13.5,
                          height: 1.5,
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.6)
                              : const Color(0xFF6B7280),
                        ),
                        children: [
                          TextSpan(
                            text: "Facing issues?",
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.bold,
                              decorationColor: isDark ? Colors.white70 : const Color(0xFF18181B),
                              color: isDark
                                  ? Colors.white
                                  : const Color(0xFF18181B),
                            ),
                            recognizer: TapGestureRecognizer()
                              ..onTap = () => _contactSupport(context),
                          ),
                        ],
                      ),
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 32),

                    // ── Primary Action Button (Retry / Refresh) ──
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 240),
                      child: SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                        onPressed: _isRetrying ? null : _handleRetry,
                        icon: _isRetrying
                            ? SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    isDark
                                        ? const Color(0xFF111111)
                                        : Colors.white,
                                  ),
                                ),
                              )
                            : Icon(
                                Icons.refresh_rounded,
                                size: 19,
                                color: isDark
                                    ? const Color(0xFF111111)
                                    : Colors.white,
                              ),
                        label: Text(
                          _isRetrying ? "Refreshing..." : "Retry Now",
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.2,
                            color: isDark
                                ? const Color(0xFF111111)
                                : Colors.white,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isDark
                              ? Colors.white
                              : const Color(0xFF18181B),
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                          elevation: 0,
                        ),
                      ),
                    ),
                  ),

                    const SizedBox(height: 16),

                    // ── Pull down hint ──
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.arrow_downward_rounded,
                          size: 13,
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.35)
                              : Colors.black.withValues(alpha: 0.35),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          "or pull down anywhere to refresh",
                          style: TextStyle(
                            fontSize: 11.5,
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.4)
                                : Colors.black.withValues(alpha: 0.4),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
