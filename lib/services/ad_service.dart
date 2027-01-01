import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class AdService {
  // ── Ad Unit IDs (Test IDs in Debug/Profile, Live IDs in Release) ──
  static String get bannerAdUnitId => kReleaseMode
      ? 'ca-app-pub-2209498185642035/1231368640'
      : 'ca-app-pub-3940256099942544/6300978111';

  static String get rewardedAdUnitId => kReleaseMode
      ? 'ca-app-pub-2209498185642035/5347395987'
      : 'ca-app-pub-3940256099942544/5224354917';

  static String get nativeAdUnitId => kReleaseMode
      ? 'ca-app-pub-2209498185642035/4316760627'
      : 'ca-app-pub-3940256099942544/2247696110';

  static Future<void>? _initFuture;

  /// Lazily initializes MobileAds SDK once before loading any ad.
  static Future<void> ensureInitialized() {
    return _initFuture ??= MobileAds.instance.initialize().then((_) {});
  }

  /// Checks active internet connectivity.
  static Future<bool> hasInternet() async {
    try {
      final result = await InternetAddress.lookup('google.com')
          .timeout(const Duration(seconds: 2));
      return result.isNotEmpty && result.first.rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  static void _showNoInternetMessage(BuildContext context) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('No internet connection'),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
  }

  /// Loads and shows a Rewarded Ad on demand (no preloading).
  /// - If internet is OFF (before load or right after a failed load), shows
  ///   "No internet connection" and returns `false` without running [onRewardEarned].
  /// - If internet is ON and ad fails/times out (natural no-fill), runs
  ///   [onRewardEarned] so the user is never stuck.
  /// - Returns `true` if reward was earned (or natural no-fill fallback ran).
  static Future<bool> showRewardedAd({
    required BuildContext context,
    required VoidCallback onRewardEarned,
    Duration loadTimeout = const Duration(seconds: 8),
  }) async {
    if (!await hasInternet()) {
      if (context.mounted) _showNoInternetMessage(context);
      return false;
    }

    await ensureInitialized();

    final loadCompleter = Completer<RewardedAd?>();
    bool timedOut = false;

    final timer = Timer(loadTimeout, () {
      timedOut = true;
      if (!loadCompleter.isCompleted) {
        loadCompleter.complete(null);
      }
    });

    RewardedAd.load(
      adUnitId: rewardedAdUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          timer.cancel();
          if (timedOut || loadCompleter.isCompleted) {
            ad.dispose();
            return;
          }
          loadCompleter.complete(ad);
        },
        onAdFailedToLoad: (error) {
          timer.cancel();
          if (!loadCompleter.isCompleted) {
            loadCompleter.complete(null);
          }
        },
      ),
    );

    final ad = await loadCompleter.future;

    // If ad failed to load or timed out, verify internet again before fallback.
    if (ad == null) {
      if (!await hasInternet()) {
        if (context.mounted) _showNoInternetMessage(context);
        return false;
      }
      onRewardEarned();
      return true;
    }

    final showCompleter = Completer<bool>();
    bool rewardEarned = false;

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        if (!showCompleter.isCompleted) {
          showCompleter.complete(rewardEarned);
        }
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        if (!showCompleter.isCompleted) {
          showCompleter.complete(false);
        }
      },
    );

    ad.show(
      onUserEarnedReward: (ad, reward) {
        rewardEarned = true;
      },
    );

    final completedWithReward = await showCompleter.future;
    if (completedWithReward) {
      onRewardEarned();
      return true;
    }

    // If ad failed to show (not dismissed early), check internet for natural fallback.
    if (!rewardEarned && !await hasInternet()) {
      if (context.mounted) _showNoInternetMessage(context);
    }
    return false;
  }
}
