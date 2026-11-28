import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/prompt_data_service.dart';
import '../services/favorites_service.dart';
import '../services/history_service.dart';
import 'package:external_app_launcher/external_app_launcher.dart';
import '../constants/app_theme.dart';

class PromptViewScreen extends StatefulWidget {
  final Map<String, dynamic> data;
  final String docId;

  const PromptViewScreen({
    super.key,
    required this.data,
    required this.docId,
  });

  @override
  State<PromptViewScreen> createState() => _PromptViewScreenState();
}

class _PromptViewScreenState extends State<PromptViewScreen> with SingleTickerProviderStateMixin {
  bool _isFavorite = false;
  bool _isGenerating = false;
  bool _showPrompt = false;
  bool _isCopied = false;
  late AnimationController _typewriterController;
  String _currentTypedText = "";

  List<Map<String, dynamic>> _suggestedPrompts = [];
  Set<String> _favorites = {};
  bool _isLoadingSuggestions = true;

  @override
  void initState() {
    super.initState();
    final currentPrompt = {
      'docId': widget.docId,
      ...widget.data,
    };
    FavoritesService.cachePrompts([currentPrompt]);
    FavoritesService.favoritesNotifier.addListener(_onFavoritesChanged);
    _checkFavorite();
    _loadFavorites();
    _fetchSuggestions();
    _typewriterController = AnimationController(
      vsync: this,
    );
  }

  @override
  void dispose() {
    FavoritesService.favoritesNotifier.removeListener(_onFavoritesChanged);
    _typewriterController.dispose();
    super.dispose();
  }

  void _onFavoritesChanged() {
    if (mounted) {
      final notifierValue = FavoritesService.favoritesNotifier.value;
      setState(() {
        _isFavorite = notifierValue.contains(widget.docId);
        _favorites = notifierValue;
      });
    }
  }

  Future<void> _checkFavorite() async {
    final fav = await FavoritesService.isFavorite(widget.docId);
    if (mounted) setState(() => _isFavorite = fav);
  }

  Future<void> _loadFavorites() async {
    final favs = await FavoritesService.getFavorites();
    if (mounted) {
      setState(() => _favorites = favs);
    }
  }

  Future<void> _toggleSuggestionFavorite(String docId) async {
    await FavoritesService.toggleFavorite(docId);
  }

  Future<void> _fetchSuggestions() async {
    if (!mounted) return;
    setState(() => _isLoadingSuggestions = true);

    try {
      final currentCategory = (widget.data['category'] as String?)?.trim().toLowerCase() ?? '';
      final all = FavoritesService.getCachedPrompts().isNotEmpty
          ? FavoritesService.getCachedPrompts()
          : await PromptDataService.fetchAllPrompts();

      final List<Map<String, dynamic>> suggestions = [];
      for (final doc in all) {
        if (doc['docId'] == widget.docId) continue;
        final docCat = (doc['category'] ?? '').toString().toLowerCase();
        if (currentCategory.isEmpty || docCat == currentCategory) {
          suggestions.add(doc);
        }
      }

      // Shuffle so suggestions feel fresh
      suggestions.shuffle();

      if (mounted) {
        FavoritesService.cachePrompts(suggestions);
        setState(() {
          _suggestedPrompts = suggestions;
          _isLoadingSuggestions = false;
        });
      }
    } catch (e) {
      debugPrint("Failed to fetch suggestions: $e");
      if (mounted) {
        setState(() => _isLoadingSuggestions = false);
      }
    }
  }

  List<Map<String, dynamic>> _getLeftColumnSuggestions() {
    final left = <Map<String, dynamic>>[];
    for (var i = 0; i < _suggestedPrompts.length; i++) {
      if (i.isEven) left.add(_suggestedPrompts[i]);
    }
    return left;
  }

  List<Map<String, dynamic>> _getRightColumnSuggestions() {
    final right = <Map<String, dynamic>>[];
    for (var i = 0; i < _suggestedPrompts.length; i++) {
      if (i.isOdd) right.add(_suggestedPrompts[i]);
    }
    return right;
  }

  Future<void> _toggleFavorite() async {
    await FavoritesService.toggleFavorite(widget.docId);
    final fav = await FavoritesService.isFavorite(widget.docId);
    if (mounted) {
      setState(() => _isFavorite = fav);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              fav ? 'Added to Favorites ❤️' : 'Removed from Favorites'),
          duration: const Duration(seconds: 1),
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }

  Future<void> _launchApp({
    required String androidPackage,
    required String iosUrlScheme,
    required String appName,
  }) async {
    bool isInstalled = false;
    try {
      isInstalled = await LaunchApp.isAppInstalled(
        androidPackageName: androidPackage,
        iosUrlScheme: iosUrlScheme,
      );
    } catch (e) {
      debugPrint("Error checking app installation: $e");
    }

    bool success = false;
    if (isInstalled) {
      try {
        await LaunchApp.openApp(
          androidPackageName: androidPackage,
          iosUrlScheme: iosUrlScheme,
          openStore: false,
        );
        success = true;
      } catch (e) {
        debugPrint("Error opening app: $e");
      }
    }

    if (!success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Unable to open $appName"),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    }
  }

  Future<void> _generatePrompt() async {
    if (_isGenerating) return;

    setState(() {
      _isGenerating = true;
      _showPrompt = false;
      _currentTypedText = "";
    });

    _typewriterController.reset();

    // Simulate prompt generation processing/loading
    await Future.delayed(const Duration(milliseconds: 1500));

    final prompt = widget.data['prompt'] as String? ?? '';

    if (mounted) {
      setState(() {
        _isGenerating = false;
        _showPrompt = true;
      });

      final durationMs = (prompt.length * 40).clamp(1000, 5000);
      _typewriterController.duration = Duration(milliseconds: durationMs);

      final Animation<double> typingAnimation = Tween<double>(
        begin: 0.0,
        end: prompt.length.toDouble(),
      ).animate(CurvedAnimation(
        parent: _typewriterController,
        curve: Curves.easeOut,
      ));

      void listener() {
        if (mounted) {
          setState(() {
            _currentTypedText = prompt.substring(0, typingAnimation.value.round());
          });
        }
      }

      typingAnimation.addListener(listener);

      _typewriterController.forward().then((_) {
        typingAnimation.removeListener(listener);
      });
    }
  }

  Future<void> _handleCopyPrompt(String imageUrl) async {
    final prompt = widget.data['prompt'] as String? ?? '';
    await Clipboard.setData(ClipboardData(text: prompt));
    await HistoryService.saveToHistory(prompt, imageUrl: imageUrl);
    if (mounted) {
      setState(() => _isCopied = true);
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) {
          setState(() => _isCopied = false);
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Prompt copied to clipboard!'),
          duration: const Duration(seconds: 1),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    }
  }

  Future<void> _launchAppDirect({
    required String androidPackage,
    required String iosUrlScheme,
    required String appName,
    required String imageUrl,
  }) async {
    final prompt = widget.data['prompt'] as String? ?? '';
    await Clipboard.setData(ClipboardData(text: prompt));
    await HistoryService.saveToHistory(prompt, imageUrl: imageUrl);
    await _launchApp(
      androidPackage: androidPackage,
      iosUrlScheme: iosUrlScheme,
      appName: appName,
    );
  }

  int _currentSuggestionIndex = 0;

  void _openNextSimilarPrompt() {
    if (_suggestedPrompts.isEmpty) return;
    final nextDoc = _suggestedPrompts[_currentSuggestionIndex % _suggestedPrompts.length];
    _currentSuggestionIndex++;

    final nextDocId = nextDoc['docId'] as String;
    final nextData = Map<String, dynamic>.from(nextDoc)
      ..remove('docId');

    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            PromptViewScreen(data: nextData, docId: nextDocId),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          const begin = Offset(1.0, 0.0);
          const end = Offset.zero;
          const curve = Curves.easeInOutCubic;
          final tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
          return SlideTransition(position: animation.drive(tween), child: child);
        },
        transitionDuration: const Duration(milliseconds: 300),
      ),
    );
  }

  void _openPreviousSimilarPrompt() {
    if (_suggestedPrompts.isEmpty) return;
    _currentSuggestionIndex = (_currentSuggestionIndex - 1 + _suggestedPrompts.length) % _suggestedPrompts.length;
    final prevDoc = _suggestedPrompts[_currentSuggestionIndex];

    final prevDocId = prevDoc['docId'] as String;
    final prevData = Map<String, dynamic>.from(prevDoc)
      ..remove('docId');

    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            PromptViewScreen(data: prevData, docId: prevDocId),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          const begin = Offset(-1.0, 0.0);
          const end = Offset.zero;
          const curve = Curves.easeInOutCubic;
          final tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
          return SlideTransition(position: animation.drive(tween), child: child);
        },
        transitionDuration: const Duration(milliseconds: 300),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final title = (widget.data['title'] as String?)?.trim() ?? 'Untitled';
    final imageUrl = (widget.data['imageUrl'] as String?)?.trim() ?? '';

    return Scaffold(
      backgroundColor:
          isDark ? AppColors.darkBackground : AppColors.lightBackground,
      body: GestureDetector(
        onHorizontalDragEnd: (details) {
          // Swipe left (negative velocity) -> open next similar prompt
          if (details.primaryVelocity != null && details.primaryVelocity! < -300) {
            _openNextSimilarPrompt();
          }
          // Swipe right (positive velocity) -> open previous similar prompt
          else if (details.primaryVelocity != null && details.primaryVelocity! > 300) {
            _openPreviousSimilarPrompt();
          }
        },
        child: Stack(
          children: [
            SafeArea(
              top: true,
              bottom: false,
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                  // ── Image ──
                  if (imageUrl.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
                      child: GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ImagePreviewScreen(
                                imageUrl: imageUrl,
                                title: title,
                              ),
                            ),
                          );
                        },
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: Image.network(
                            imageUrl,
                            width: double.infinity,
                            fit: BoxFit.fitWidth,
                            loadingBuilder: (ctx, child, progress) {
                              if (progress == null) return child;
                              return Container(
                                color: isDark
                                    ? const Color(0xFF2A2A2A)
                                    : Colors.grey[200],
                                padding:
                                    const EdgeInsets.symmetric(vertical: 40),
                                child: Center(
                                  child: CircularProgressIndicator(
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      isDark ? Colors.white : const Color(0xFF18181B),
                                    ),
                                  ),
                                ),
                              );
                            },
                            errorBuilder: (ctx, err, st) => Container(
                              color: isDark
                                  ? const Color(0xFF2A2A2A)
                                  : Colors.grey[200],
                              padding:
                                  const EdgeInsets.symmetric(vertical: 40),
                              child: const Center(
                                child: Icon(Icons.broken_image_outlined,
                                    size: 48, color: Colors.grey),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ] else ...[
                    const SizedBox(height: 52),
                  ],

                  // ── Title & Like / Favorite Row under Image ──
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 8, 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                              color:
                                  isDark ? Colors.white : const Color(0xFF1E1E1E),
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          icon: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 250),
                            transitionBuilder: (child, anim) =>
                                ScaleTransition(scale: anim, child: child),
                            child: Icon(
                              _isFavorite ? Icons.favorite : Icons.favorite_border,
                              key: ValueKey(_isFavorite),
                              color: _isFavorite
                                  ? Colors.red
                                  : (isDark ? Colors.white70 : Colors.black87),
                              size: 24,
                            ),
                          ),
                          onPressed: _toggleFavorite,
                        ),
                      ],
                    ),
                  ),

              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [

                // ── Generate & Prompt Container Switcher ──
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 350),
                  transitionBuilder: (Widget child, Animation<double> animation) {
                    return FadeTransition(
                      opacity: animation,
                      child: child,
                    );
                  },
                  child: _isGenerating
                      ? Column(
                          key: const ValueKey('prompt_card_loading'),
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(16),
                              height: 120,
                              decoration: BoxDecoration(
                                color: isDark ? const Color(0xFF1C1C1C) : Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: isDark ? Colors.grey[800]! : Colors.grey[200]!,
                                ),
                              ),
                              child: Center(
                                child: CircularProgressIndicator(
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    isDark ? Colors.white : const Color(0xFF18181B),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        )
                      : _showPrompt
                          ? Column(
                              key: const ValueKey('prompt_card'),
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(16),
                                  height: 120,
                                  decoration: BoxDecoration(
                                    color: isDark ? const Color(0xFF1C1C1C) : Colors.white,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: isDark ? Colors.grey[800]! : Colors.grey[200]!,
                                    ),
                                  ),
                                  child: SingleChildScrollView(
                                    physics: const BouncingScrollPhysics(),
                                    child: Text.rich(
                                      TextSpan(
                                        children: [
                                          TextSpan(text: _currentTypedText),
                                          if (_typewriterController.isAnimating)
                                            WidgetSpan(
                                              alignment: PlaceholderAlignment.middle,
                                              child: Padding(
                                                padding: const EdgeInsets.only(left: 2),
                                                child: _BlinkingCursor(isDark: isDark),
                                              ),
                                            ),
                                        ],
                                      ),
                                      style: TextStyle(
                                        fontSize: 14,
                                        height: 1.6,
                                        color: isDark ? Colors.grey[300] : const Color(0xFF333333),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                // Copy Prompt Button
                                ElevatedButton.icon(
                                  onPressed: () => _handleCopyPrompt(imageUrl),
                                  icon: Icon(
                                    _isCopied
                                        ? Icons.check_circle_rounded
                                        : Icons.copy_rounded,
                                    size: 18,
                                    color: _isCopied
                                        ? const Color(0xFF10A37F)
                                        : (isDark ? const Color(0xFF111111) : Colors.white),
                                  ),
                                  label: Text(
                                    _isCopied ? 'Copied to Clipboard' : 'Copy Prompt',
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.bold,
                                      color: _isCopied
                                          ? const Color(0xFF10A37F)
                                          : (isDark ? const Color(0xFF111111) : Colors.white),
                                    ),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: _isCopied
                                        ? (isDark
                                            ? const Color(0xFF10281E)
                                            : const Color(0xFFE8F5E9))
                                        : (isDark
                                            ? Colors.white
                                            : const Color(0xFF18181B)),
                                    padding: const EdgeInsets.symmetric(vertical: 13),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                      side: _isCopied
                                          ? BorderSide(
                                              color: const Color(0xFF10A37F)
                                                  .withValues(alpha: 0.5),
                                            )
                                          : BorderSide.none,
                                    ),
                                    elevation: 0,
                                  ),
                                ),
                              ],
                            )
                          : Column(
                              key: const ValueKey('generate_button_container'),
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                ElevatedButton.icon(
                                  onPressed: _generatePrompt,
                                  icon: Icon(
                                    Icons.auto_awesome_rounded,
                                    size: 18,
                                    color: isDark
                                        ? const Color(0xFF111111)
                                        : Colors.white,
                                  ),
                                  label: Text(
                                    'Generate Prompt',
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.bold,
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
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    elevation: 0,
                                  ),
                                ),
                              ],
                            ),
                ),
                const SizedBox(height: 12),
                // Try ChatGPT & Try Gemini Row
                Row(
                  children: [
                    Expanded(
                      child: TextButton.icon(
                        onPressed: () => _launchAppDirect(
                          androidPackage: 'com.openai.chatgpt',
                          iosUrlScheme: 'chatgpt://',
                          appName: 'ChatGPT',
                          imageUrl: imageUrl,
                        ),
                        icon: Image.asset(
                          'assets/chatgpt.png',
                          width: 16,
                          height: 16,
                          color: const Color(0xFF10A37F),
                        ),
                        label: Text(
                          'Try ChatGPT',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.9)
                                : const Color(0xFF2D3139),
                          ),
                        ),
                        style: TextButton.styleFrom(
                          backgroundColor: isDark
                              ? const Color(0xFF1E1E22)
                              : const Color(0xFFF2F4F7),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.08)
                                  : Colors.black.withValues(alpha: 0.06),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextButton.icon(
                        onPressed: () => _launchAppDirect(
                          androidPackage: 'com.google.android.apps.bard',
                          iosUrlScheme: 'googlegemini://',
                          appName: 'Gemini',
                          imageUrl: imageUrl,
                        ),
                        icon: Image.asset(
                          'assets/gemini.png',
                          width: 16,
                          height: 16,
                        ),
                        label: Text(
                          'Try Gemini',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.9)
                                : const Color(0xFF2D3139),
                          ),
                        ),
                        style: TextButton.styleFrom(
                          backgroundColor: isDark
                              ? const Color(0xFF1E1E22)
                              : const Color(0xFFF2F4F7),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.08)
                                  : Colors.black.withValues(alpha: 0.06),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 15),
                const Text(
                  'More Like This',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),

          // Suggestions Grid
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: _isLoadingSuggestions
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(
                          isDark ? Colors.white : const Color(0xFF18181B),
                        ),
                      ),
                    ),
                  )
                : _suggestedPrompts.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24.0),
                          child: Text(
                            'No similar prompts found',
                            style: TextStyle(
                              color: Colors.grey[500],
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ),
                      )
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Left column
                          Expanded(
                            child: Column(
                              children: _getLeftColumnSuggestions()
                                  .map((doc) => _SuggestionCard(
                                        doc: doc,
                                        isFavorite: _favorites.contains(doc['docId']),
                                        onToggleFavorite: _toggleSuggestionFavorite,
                                        onRefresh: _loadFavorites,
                                      ))
                                  .toList(),
                            ),
                          ),
                          const SizedBox(width: 5),
                          // Right column
                          Expanded(
                            child: Column(
                              children: _getRightColumnSuggestions()
                                  .map((doc) => _SuggestionCard(
                                        doc: doc,
                                        isFavorite: _favorites.contains(doc['docId']),
                                        onToggleFavorite: _toggleSuggestionFavorite,
                                        onRefresh: _loadFavorites,
                                      ))
                                  .toList(),
                            ),
                          ),
                        ],
                      ),
          ),
          const SizedBox(height: 30),
        ],
      ),
    ),
  ),
  // ── Fixed Floating Circular Back Button ──
  Positioned(
    top: MediaQuery.of(context).padding.top + 10,
    left: 12,
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(28),
        onTap: () => Navigator.pop(context),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.48),
            shape: BoxShape.circle,
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.25),
              width: 0.8,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.25),
                blurRadius: 8,
                spreadRadius: 1,
              ),
            ],
          ),
          child: const Icon(
            Icons.arrow_back,
            color: Colors.white,
            size: 24,
          ),
        ),
      ),
    ),
  ),
],
        ),
      ),
    );
  }
}

class _BlinkingCursor extends StatefulWidget {
  final bool isDark;
  const _BlinkingCursor({required this.isDark});

  @override
  State<_BlinkingCursor> createState() => _BlinkingCursorState();
}

class _BlinkingCursorState extends State<_BlinkingCursor> with SingleTickerProviderStateMixin {
  late AnimationController _cursorController;

  @override
  void initState() {
    super.initState();
    _cursorController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _cursorController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _cursorController,
      builder: (context, child) {
        return Opacity(
          opacity: _cursorController.value > 0.5 ? 1.0 : 0.0,
          child: Container(
            width: 2,
            height: 14,
            color: widget.isDark ? Colors.white : const Color(0xFF18181B),
          ),
        );
      },
    );
  }
}

class _SuggestionCard extends StatelessWidget {
  final Map<String, dynamic> doc;
  final bool isFavorite;
  final Future<void> Function(String docId) onToggleFavorite;
  final VoidCallback onRefresh;

  const _SuggestionCard({
    required this.doc,
    required this.isFavorite,
    required this.onToggleFavorite,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final docId = doc['docId'] as String;
    final imageUrl = (doc['imageUrl'] as String?)?.trim() ?? '';

    final data = Map<String, dynamic>.from(doc)
      ..remove('docId')
      ..remove('category');

    return GestureDetector(
      onTap: () async {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => PromptViewScreen(data: data, docId: docId),
          ),
        );
        onRefresh();
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1C1C1C) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.06),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            if (imageUrl.isNotEmpty)
              Image.network(
                imageUrl,
                width: double.infinity,
                fit: BoxFit.fitWidth,
                loadingBuilder: (ctx, child, progress) {
                  if (progress == null) return child;
                  return Container(
                    color: isDark
                        ? const Color(0xFF2A2A2A)
                        : Colors.grey[100],
                    padding: const EdgeInsets.symmetric(vertical: 30),
                    child: Center(
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 1.5,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            isDark ? Colors.white : const Color(0xFF18181B),
                          ),
                        ),
                      ),
                    ),
                  );
                },
                errorBuilder: (ctx, err, st) => Container(
                  color: isDark
                      ? const Color(0xFF2A2A2A)
                      : Colors.grey[200],
                  padding: const EdgeInsets.symmetric(vertical: 30),
                  child: const Center(
                    child: Icon(Icons.broken_image_outlined,
                        color: Colors.grey, size: 28),
                  ),
                ),
              )
            else
              Container(
                height: 120,
                color: isDark
                    ? const Color(0xFF2A2A2A)
                    : Colors.grey[200],
                child: const Center(
                  child: Icon(Icons.image_outlined,
                      color: Colors.grey, size: 28),
                ),
              ),
            Positioned(
              top: 8,
              right: 8,
              child: GestureDetector(
                onTap: () => onToggleFavorite(docId),
                behavior: HitTestBehavior.opaque,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.35),
                    shape: BoxShape.circle,
                  ),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    transitionBuilder: (child, anim) =>
                        ScaleTransition(scale: anim, child: child),
                    child: Icon(
                      isFavorite
                          ? Icons.favorite
                          : Icons.favorite_border,
                      key: ValueKey(isFavorite),
                      size: 18,
                      color: isFavorite ? Colors.red : Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ImagePreviewScreen extends StatelessWidget {
  final String imageUrl;
  final String title;

  const ImagePreviewScreen({
    super.key,
    required this.imageUrl,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      body: Stack(
        fit: StackFit.expand,
        children: [
          InteractiveViewer(
            clipBehavior: Clip.none,
            minScale: 1.0,
            maxScale: 5.0,
            panEnabled: true,
            scaleEnabled: true,
            child: SizedBox.expand(
              child: Image.network(
                imageUrl,
                fit: BoxFit.contain,
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return const Center(
                    child: CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  );
                },
                errorBuilder: (context, error, stackTrace) => const Center(
                  child: Icon(
                    Icons.broken_image_outlined,
                    color: Colors.white70,
                    size: 64,
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: MediaQuery.of(context).padding.top + 10,
            left: 12,
            right: 12,
            child: Row(
              children: [
                Material(
                  color: Colors.black.withValues(alpha: 0.5),
                  shape: const CircleBorder(),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(24),
                    onTap: () => Navigator.pop(context),
                    child: const Padding(
                      padding: EdgeInsets.all(8.0),
                      child: Icon(Icons.close, color: Colors.white, size: 24),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      shadows: [
                        Shadow(
                          color: Colors.black87,
                          blurRadius: 8,
                        ),
                      ],
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
