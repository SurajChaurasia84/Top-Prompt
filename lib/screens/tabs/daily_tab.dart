import 'package:flutter/material.dart';
import '../../services/prompt_data_service.dart';
import '../../services/favorites_service.dart';
import 'home_tab.dart';
import '../fallback_screen.dart';
import '../../widgets/shimmer_prompt_grid.dart';

class DailyTab extends StatefulWidget {
  final String searchQuery;
  const DailyTab({super.key, this.searchQuery = ''});

  @override
  State<DailyTab> createState() => _DailyTabState();
}

class _DailyTabState extends State<DailyTab> with AutomaticKeepAliveClientMixin {
  List<Map<String, dynamic>> _allDocs = [];
  Set<String> _favorites = {};
  bool _isLoading = true;
  String? _error;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    FavoritesService.favoritesNotifier.addListener(_onFavoritesChanged);
    _loadAllPrompts();
    _loadFavorites();
  }

  @override
  void dispose() {
    FavoritesService.favoritesNotifier.removeListener(_onFavoritesChanged);
    super.dispose();
  }

  void _onFavoritesChanged() {
    if (mounted) {
      setState(() {
        _favorites = FavoritesService.favoritesNotifier.value;
      });
    }
  }

  Future<void> _loadFavorites() async {
    final favs = await FavoritesService.getFavorites();
    if (mounted) {
      setState(() {
        _favorites = favs;
      });
    }
  }

  Future<void> _toggleFavorite(String docId) async {
    await FavoritesService.toggleFavorite(docId);
  }

  Future<void> _loadAllPrompts() async {
    final cached = PromptDataService.cachedPrompts;
    if (cached != null && cached.isNotEmpty) {
      final list = List<Map<String, dynamic>>.from(cached)..shuffle();
      FavoritesService.cachePrompts(list);
      if (mounted) {
        setState(() {
          _allDocs = list;
          _isLoading = false;
          _error = null;
        });
      }
      return;
    }

    if (mounted) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }

    try {
      final all = await PromptDataService.fetchAllPrompts();
      if (all.isNotEmpty) {
        all.shuffle();
        FavoritesService.cachePrompts(all);
      }

      if (mounted) {
        setState(() {
          _allDocs = all;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  /// Pull-to-refresh: re-checks data and always shuffles existing/new prompts
  Future<void> _onRefresh() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final all = await PromptDataService.fetchAllPrompts(forceRefresh: true);
      final list = all.isNotEmpty ? all : _allDocs;
      list.shuffle();

      if (mounted) {
        FavoritesService.cachePrompts(list);
        setState(() {
          _allDocs = List.from(list);
          _isLoading = false;
          _error = null;
        });
      }
    } catch (e) {
      if (_allDocs.isNotEmpty && mounted) {
        setState(() {
          _allDocs.shuffle();
          _isLoading = false;
        });
      } else if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_isLoading) {
      return ShimmerPromptGrid(isDark: isDark);
    }

    if (_error != null || (widget.searchQuery.trim().isEmpty && _allDocs.isEmpty)) {
      return FallbackScreen(
        onRetry: _loadAllPrompts,
      );
    }

    // ── Random explore grid (when query is empty) ──
    if (widget.searchQuery.trim().isEmpty) {
      return RefreshIndicator(
        color: isDark ? Colors.white : const Color(0xFF18181B),
        onRefresh: _onRefresh,
        child: PinterestGrid(
          docs: _allDocs,
          favorites: _favorites,
          onToggleFavorite: _toggleFavorite,
          onRefreshFavorites: _loadFavorites,
          useLoadMoreButton: true,
        ),
      );
    }

    // ── Search results state (when query is entered) ──
    final filteredDocs = _allDocs.where((doc) {
      final title = doc['title']?.toString().toLowerCase() ?? '';
      return title.contains(widget.searchQuery.trim().toLowerCase());
    }).toList();

    if (filteredDocs.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.search_off_outlined,
                size: 80,
                color: isDark ? Colors.grey[800] : Colors.grey[300],
              ),
              const SizedBox(height: 16),
              Text(
                'No Results Found',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.grey[400] : Colors.grey[600],
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40.0),
                child: Text(
                  'No prompts match your search query "${widget.searchQuery}".',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: isDark ? Colors.grey[600] : Colors.grey[400],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      color: isDark ? Colors.white : const Color(0xFF18181B),
      onRefresh: _onRefresh,
      child: PinterestGrid(
        docs: filteredDocs,
        favorites: _favorites,
        onToggleFavorite: _toggleFavorite,
        onRefreshFavorites: _loadFavorites,
        useLoadMoreButton: true,
      ),
    );
  }
}


