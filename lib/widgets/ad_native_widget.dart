import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../services/ad_service.dart';

class AdNativeWidget extends StatefulWidget {
  final EdgeInsetsGeometry? margin;

  const AdNativeWidget({
    super.key,
    this.margin,
  });

  @override
  State<AdNativeWidget> createState() => _AdNativeWidgetState();
}

class _AdNativeWidgetState extends State<AdNativeWidget>
    with AutomaticKeepAliveClientMixin, WidgetsBindingObserver {
  NativeAd? _nativeAd;
  bool _isLoaded = false;
  bool _isLoading = false;
  bool? _loadedForDark;
  Timer? _retryTimer;
  int _offlineChecks = 0;
  int _noFillRetries = 0;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        !_isLoaded &&
        !_isLoading &&
        _loadedForDark != null) {
      _retryIfOnline();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (_loadedForDark != isDark) {
      _loadedForDark = isDark;
      _retryTimer?.cancel();
      _nativeAd?.dispose();
      _nativeAd = null;
      _isLoaded = false;
      _isLoading = false;
      _offlineChecks = 0;
      _noFillRetries = 0;
      _loadNativeAd(isDark);
    }
  }

  Future<void> _retryIfOnline() async {
    if (!mounted || _isLoaded || _isLoading || _loadedForDark == null) return;
    if (await AdService.hasInternet()) {
      _loadNativeAd(_loadedForDark!);
    }
  }

  void _scheduleRetry() {
    _retryTimer?.cancel();
    if (!mounted || _isLoaded || _loadedForDark == null) return;

    _retryTimer = Timer(const Duration(seconds: 6), () async {
      if (!mounted || _isLoaded || _isLoading || _loadedForDark == null) return;
      final online = await AdService.hasInternet();
      if (!mounted || _isLoaded || _isLoading || _loadedForDark == null) return;

      if (online) {
        if (_offlineChecks > 0 || _noFillRetries < 1) {
          if (_offlineChecks == 0) _noFillRetries++;
          _offlineChecks = 0;
          _loadNativeAd(_loadedForDark!);
        }
      } else if (_offlineChecks < 10) {
        _offlineChecks++;
        _scheduleRetry();
      }
    });
  }

  Future<void> _loadNativeAd(bool isDark) async {
    if (_isLoading || _isLoaded || !mounted) return;
    _isLoading = true;
    _retryTimer?.cancel();

    if (!await AdService.hasInternet()) {
      _isLoading = false;
      _offlineChecks = 1;
      _scheduleRetry();
      return;
    }

    await AdService.ensureInitialized();
    if (!mounted) {
      _isLoading = false;
      return;
    }

    final nativeAd = NativeAd(
      adUnitId: AdService.nativeAdUnitId,
      factoryId: 'topPromptCard',
      customOptions: {'isDark': isDark},
      request: const AdRequest(),
      listener: NativeAdListener(
        onAdLoaded: (ad) {
          _isLoading = false;
          _retryTimer?.cancel();
          if (!mounted) {
            ad.dispose();
            return;
          }
          setState(() {
            _nativeAd = ad as NativeAd;
            _isLoaded = true;
          });
        },
        onAdFailedToLoad: (ad, error) {
          _isLoading = false;
          ad.dispose();
          if (mounted) {
            setState(() {
              _nativeAd = null;
              _isLoaded = false;
            });
            _scheduleRetry();
          }
        },
      ),
    );

    await nativeAd.load();
  }

  @override
  void dispose() {
    _retryTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _nativeAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (!_isLoaded || _nativeAd == null) {
      return const SizedBox.shrink();
    }

    final adBox = SizedBox(
      height: 76,
      child: AdWidget(ad: _nativeAd!),
    );

    if (widget.margin != null) {
      return Padding(
        padding: widget.margin!,
        child: adBox,
      );
    }

    return adBox;
  }
}
