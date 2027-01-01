import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../services/ad_service.dart';

class AdNativeWidget extends StatefulWidget {
  final EdgeInsetsGeometry? margin;
  final int retryToken;

  const AdNativeWidget({
    super.key,
    this.margin,
    this.retryToken = 0,
  });

  @override
  State<AdNativeWidget> createState() => _AdNativeWidgetState();
}

class _AdNativeWidgetState extends State<AdNativeWidget>
    with AutomaticKeepAliveClientMixin {
  NativeAd? _nativeAd;
  bool _isLoaded = false;
  bool _isLoading = false;
  bool? _loadedForDark;
  late int _lastRetryToken;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _lastRetryToken = widget.retryToken;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (_loadedForDark != isDark) {
      _loadedForDark = isDark;
      _nativeAd?.dispose();
      _nativeAd = null;
      _isLoaded = false;
      _loadNativeAd(isDark);
    }
  }

  @override
  void didUpdateWidget(covariant AdNativeWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.retryToken != _lastRetryToken) {
      _lastRetryToken = widget.retryToken;
      if (!_isLoaded && !_isLoading) {
        final isDark = _loadedForDark ??
            (Theme.of(context).brightness == Brightness.dark);
        _loadNativeAd(isDark);
      }
    }
  }

  Future<void> _loadNativeAd(bool isDark) async {
    if (_isLoading) return;
    _isLoading = true;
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
          }
        },
      ),
    );

    await nativeAd.load();
  }

  @override
  void dispose() {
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
