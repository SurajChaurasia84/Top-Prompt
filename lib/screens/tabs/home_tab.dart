import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import '../../constants/app_theme.dart';
import '../../services/prompt_data_service.dart';
import '../prompt_view_screen.dart';
import '../../services/favorites_service.dart';
import '../../services/notification_service.dart';
import '../category_prompts_screen.dart';
import '../fallback_screen.dart';
import '../../widgets/shimmer_prompt_grid.dart';
import '../../widgets/cached_prompt_image.dart';
import '../../widgets/ad_native_widget.dart';

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> with AutomaticKeepAliveClientMixin {
  String _activeFilter = '';
  Set<String> _favorites = {};

  // All loaded docs cached here; re-fetch via key
  final _refreshKey = GlobalKey<_PromptGridLoaderState>();

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    FavoritesService.favoritesNotifier.addListener(_onFavoritesChanged);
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
    // 1. Get from local cache first for instant UI response
    final localFavs = await FavoritesService.getFavorites();
    if (mounted) {
      setState(() => _favorites = localFavs);
    }
  }

  Future<void> _toggleFavorite(String docId) async {
    await FavoritesService.toggleFavorite(docId);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return _PromptGridLoader(
      key: _refreshKey,
      activeFilter: _activeFilter,
      favorites: _favorites,
      isDark: isDark,
      onFilterChange: (f) => setState(() => _activeFilter = f),
      onToggleFavorite: _toggleFavorite,
      onRefreshFavorites: _loadFavorites,
    );
  }
}

// ─── Fetches all prompts and renders them ─────────────────────────────────────

class _PromptGridLoader extends StatefulWidget {
  final String activeFilter;
  final Set<String> favorites;
  final bool isDark;
  final ValueChanged<String> onFilterChange;
  final Future<void> Function(String) onToggleFavorite;
  final VoidCallback onRefreshFavorites;

  const _PromptGridLoader({
    super.key,
    required this.activeFilter,
    required this.favorites,
    required this.isDark,
    required this.onFilterChange,
    required this.onToggleFavorite,
    required this.onRefreshFavorites,
  });

  @override
  State<_PromptGridLoader> createState() => _PromptGridLoaderState();
}

class _PromptGridLoaderState extends State<_PromptGridLoader> {
  List<Map<String, dynamic>> _allDocs = [];
  List<Map<String, dynamic>> _featuredDocs = [];
  List<Map<String, dynamic>> _forYouDocs = [];
  bool _isLoading = true;
  int _adRetryToken = 0;
  String? _error;

  void _updateSections(List<Map<String, dynamic>> source) {
    final pool = List<Map<String, dynamic>>.from(source)..shuffle();
    final featured = pool.take(12).toList();
    final featuredIds = featured.map((d) => d['docId']).toSet();
    final forYou =
        source.where((d) => !featuredIds.contains(d['docId'])).toList();
    _allDocs = source;
    _featuredDocs = featured;
    _forYouDocs = forYou.isNotEmpty ? forYou : source;
  }

  @override
  void initState() {
    super.initState();
    _loadInitialPrompts();
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _handleCategoryClick(
      String cat, List<Map<String, dynamic>> categoryDocs) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CategoryPromptsScreen(
          categoryName: cat,
          docs: categoryDocs,
          favorites: widget.favorites,
          onToggleFavorite: widget.onToggleFavorite,
          onRefreshFavorites: widget.onRefreshFavorites,
        ),
      ),
    );
  }

  /// On app launch: Uses in-memory cache immediately if available; otherwise shows shimmer while checking version & fetching data
  Future<void> _loadInitialPrompts() async {
    final cached = PromptDataService.cachedPrompts;
    if (cached != null && cached.isNotEmpty) {
      final list = List<Map<String, dynamic>>.from(cached)..shuffle();
      FavoritesService.cachePrompts(list);
      NotificationService.resetAndSchedule(list);
      if (mounted) {
        setState(() {
          _updateSections(list);
          _isLoading = false;
          _error = null;
        });
      }
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final List<Map<String, dynamic>> all =
          await PromptDataService.fetchAllPrompts();
      if (all.isNotEmpty) {
        all.shuffle();
        FavoritesService.cachePrompts(all);
        NotificationService.resetAndSchedule(all);
      }
      if (mounted) {
        setState(() {
          _updateSections(all);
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

  /// On pull-to-refresh:
  /// Check remote version or force fetch, and always shuffle so content feels fresh
  Future<void> _onRefresh() async {
    if (_allDocs.isEmpty) {
      setState(() {
        _isLoading = true;
      });
    }

    try {
      final List<Map<String, dynamic>> all =
          await PromptDataService.fetchAllPrompts();
      final freshList = all.isNotEmpty ? all : _allDocs;
      freshList.shuffle();

      if (mounted) {
        FavoritesService.cachePrompts(freshList);
        setState(() {
          _updateSections(List.from(freshList));
          _adRetryToken++;
          _isLoading = false;
          _error = null;
        });
      }
    } catch (e) {
      if (_allDocs.isNotEmpty && mounted) {
        setState(() {
          _allDocs.shuffle();
          _updateSections(List.from(_allDocs));
          _adRetryToken++;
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
    final isDark = widget.isDark;

    if (_isLoading) {
      return ShimmerPromptGrid(
        isDark: isDark,
        showHorizontalSection: true,
      );
    }

    if (_error != null || _allDocs.isEmpty) {
      return FallbackScreen(
        onRetry: _loadInitialPrompts,
      );
    }

    // Build deduplicated category chip list from both `category` and `categories`
    final List<String> cats = [];
    final Set<String> seenLower = {'trending'};
    for (final doc in _allDocs) {
      for (final category in PromptDataService.extractCategories(doc)) {
        final lower = category.toLowerCase();
        if (seenLower.add(lower)) {
          cats.add(category);
        }
      }
    }
    cats.sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    cats.insert(0, 'Trending');

    final filtered = _forYouDocs;

    final bgColor =
        isDark ? AppColors.darkBackground : AppColors.lightBackground;

    final chipsBar = Container(
      color: bgColor,
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      alignment: Alignment.centerLeft,
      child: SizedBox(
        height: 30,
        child: ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          itemCount: cats.length,
          itemBuilder: (context, index) {
            final cat = cats[index];
            final isSelected = widget.activeFilter.isNotEmpty &&
                cat.toLowerCase() == widget.activeFilter.toLowerCase();
            return GestureDetector(
              onTap: () async {
                widget.onFilterChange(cat);
                final targetLower = cat.toLowerCase();
                final seenIds = <String>{};
                final categoryDocs = _allDocs.where((d) {
                  final docId = d['docId']?.toString() ?? '';
                  final matches = PromptDataService.extractCategories(d)
                      .any((c) => c.toLowerCase() == targetLower);
                  if (!matches) return false;
                  return docId.isEmpty || seenIds.add(docId);
                }).toList();
                await _handleCategoryClick(cat, categoryDocs);
                if (mounted) {
                  widget.onFilterChange('');
                }
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.only(right: 6),
                alignment: Alignment.center,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: isSelected
                      ? (isDark ? Colors.white : const Color(0xFF18181B))
                      : (isDark
                          ? AppColors.darkSurface
                          : AppColors.lightSurface),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isSelected
                        ? (isDark ? Colors.white : const Color(0xFF18181B))
                        : (isDark
                            ? AppColors.darkBorder
                            : AppColors.lightBorder),
                    width: 1,
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.15),
                            blurRadius: 4,
                            offset: const Offset(0, 1.5),
                          ),
                        ]
                      : null,
                ),
                child: Text(
                  cat,
                  style: TextStyle(
                    color: isSelected
                        ? (isDark ? const Color(0xFF111111) : Colors.white)
                        : (isDark
                            ? AppColors.darkTextPrimary
                            : AppColors.lightTextPrimary),
                    fontSize: 11.5,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );

    final homeAppBar = SliverAppBar(
      floating: true,
      snap: true,
      pinned: false,
      backgroundColor: bgColor,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(
                    alpha: isDark ? 0.35 : 0.08,
                  ),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.asset(
                'assets/icon.png',
                fit: BoxFit.cover,
                errorBuilder: (ctx, err, st) => Container(
                  color: isDark
                      ? const Color(0xFF27272A)
                      : const Color(0xFF18181B),
                  child: const Icon(
                    Icons.auto_awesome,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            'Top Prompt',
            style: TextStyle(
              fontFamily: 'Montserrat',
              fontWeight: FontWeight.w800,
              fontSize: 19.5,
              letterSpacing: -0.4,
              color: isDark ? Colors.white : const Color(0xFF18181B),
            ),
          ),
        ],
      ),
    );

    final pinnedChips = SliverPersistentHeader(
      pinned: true,
      delegate: _CategoryChipsHeaderDelegate(
        height: 38,
        child: chipsBar,
      ),
    );

    return RefreshIndicator(
      color: isDark ? Colors.white : const Color(0xFF18181B),
      onRefresh: _onRefresh,
      child: filtered.isEmpty
          ? CustomScrollView(
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              slivers: [
                homeAppBar,
                pinnedChips,
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Text(
                      'No prompts in this category',
                      style: TextStyle(
                        color: Colors.grey[500],
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                ),
              ],
            )
          : PinterestGrid(
              docs: filtered,
              favorites: widget.favorites,
              onToggleFavorite: widget.onToggleFavorite,
              onRefreshFavorites: widget.onRefreshFavorites,
              topSlivers: [
                homeAppBar,
                pinnedChips,
              ],
              header: () {
                if (_featuredDocs.isEmpty) return null;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 4),
                    SizedBox(
                      height: 180,
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        itemCount: _featuredDocs.length,
                        itemBuilder: (context, index) {
                          final doc = _featuredDocs[index];
                          final isFav =
                              widget.favorites.contains(doc['docId']);
                          return TrendingCard(
                            doc: doc,
                            isFavorite: isFav,
                            onToggleFavorite: widget.onToggleFavorite,
                            onRefreshFavorites: widget.onRefreshFavorites,
                          );
                        },
                      ),
                    ),
                    AdNativeWidget(
                      margin: const EdgeInsets.fromLTRB(4, 8, 4, 0),
                      retryToken: _adRetryToken,
                    ),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Text(
                        'For You',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: isDark
                              ? Colors.white
                              : const Color(0xFF1E1E1E),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                  ],
                );
              }(),
            ),
    );
  }
}

class _CategoryChipsHeaderDelegate extends SliverPersistentHeaderDelegate {
  final double height;
  final Widget child;

  _CategoryChipsHeaderDelegate({
    required this.height,
    required this.child,
  });

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return SizedBox(height: height, child: child);
  }

  @override
  bool shouldRebuild(covariant _CategoryChipsHeaderDelegate oldDelegate) {
    return height != oldDelegate.height || child != oldDelegate.child;
  }
}

// ─── Pinterest two-column grid ────────────────────────────────────────────────

class PinterestGrid extends StatefulWidget {
  final List<Map<String, dynamic>> docs;
  final Set<String> favorites;
  final Future<void> Function(String docId) onToggleFavorite;
  final VoidCallback onRefreshFavorites;
  final Widget? header;
  final List<Widget> topSlivers;
  final bool useLoadMoreButton;

  const PinterestGrid({
    super.key,
    required this.docs,
    required this.favorites,
    required this.onToggleFavorite,
    required this.onRefreshFavorites,
    this.header,
    this.topSlivers = const [],
    this.useLoadMoreButton = false,
  });

  @override
  State<PinterestGrid> createState() => _PinterestGridState();
}

class _PinterestGridState extends State<PinterestGrid> {
  late ScrollController _scrollController;
  int _displayLimit = 12;
  int _autoLoadCount = 0;
  bool _isAddingMore = false;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController()..addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant PinterestGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Reset limit when target documents list changes (e.g. changing active category)
    if (oldWidget.docs != widget.docs) {
      setState(() {
        _displayLimit = 12;
        _autoLoadCount = 0;
      });
    }
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      final canAutoLoad = !widget.useLoadMoreButton || _autoLoadCount < 2;
      if (canAutoLoad && _displayLimit < widget.docs.length && !_isAddingMore) {
        _loadNextBatch(isAuto: true);
      }
    }
  }

  void _loadNextBatch({required bool isAuto}) {
    setState(() {
      _isAddingMore = true;
      if (isAuto) _autoLoadCount++;
    });

    Future.delayed(const Duration(milliseconds: 250), () {
      if (mounted) {
        setState(() {
          _displayLimit = (_displayLimit + 10).clamp(0, widget.docs.length);
          _isAddingMore = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final displayedCount = _displayLimit < widget.docs.length
        ? _displayLimit
        : widget.docs.length;

    return CustomScrollView(
      controller: _scrollController,
      physics: const BouncingScrollPhysics(),
      slivers: [
        ...widget.topSlivers,
        if (widget.header != null)
          SliverToBoxAdapter(
            child: widget.header!,
          ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(3, 4, 3, 20),
          sliver: SliverMasonryGrid.count(
            crossAxisCount: 2,
            mainAxisSpacing: 0,
            crossAxisSpacing: 5,
            childCount: displayedCount,
            itemBuilder: (context, index) {
              final doc = widget.docs[index];
              return PromptCard(
                doc: doc,
                isFavorite: widget.favorites.contains(doc['docId']),
                onToggleFavorite: widget.onToggleFavorite,
                onRefreshFavorites: widget.onRefreshFavorites,
              );
            },
          ),
        ),
        if (_displayLimit < widget.docs.length)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(0, 8, 0, 100),
            sliver: SliverToBoxAdapter(
              child: _isAddingMore
                  ? Center(
                      child: SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Theme.of(context).brightness == Brightness.dark
                                ? Colors.white
                                : const Color(0xFF18181B),
                          ),
                        ),
                      ),
                    )
                  : (widget.useLoadMoreButton && _autoLoadCount >= 2)
                      ? Center(
                          child: ElevatedButton.icon(
                            onPressed: () => _loadNextBatch(isAuto: false),
                            icon: const Icon(Icons.add, size: 18),
                            label: const Text(
                              'Load More',
                              style: TextStyle(
                                  fontWeight: FontWeight.w600, fontSize: 13.5),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Theme.of(context).brightness ==
                                      Brightness.dark
                                  ? const Color(0xFF27272A)
                                  : const Color(0xFF18181B),
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 22, vertical: 11),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(24),
                              ),
                            ),
                          ),
                        )
                      : const SizedBox(height: 20),
            ),
          )
        else
          const SliverPadding(
            padding: EdgeInsets.fromLTRB(0, 0, 0, 100),
            sliver: SliverToBoxAdapter(
              child: SizedBox(height: 20),
            ),
          ),
      ],
    );
  }
}

// ─── Individual card ──────────────────────────────────────────────────────────

class PromptCard extends StatelessWidget {
  final Map<String, dynamic> doc;
  final bool isFavorite;
  final Future<void> Function(String docId) onToggleFavorite;
  final VoidCallback onRefreshFavorites;

  const PromptCard({
    super.key,
    required this.doc,
    required this.isFavorite,
    required this.onToggleFavorite,
    required this.onRefreshFavorites,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final docId = doc['docId'] as String;
    final imageUrl = (doc['imageUrl'] as String?)?.trim() ?? '';

    // Build data map without the 'docId'/'category' helper fields
    final data = Map<String, dynamic>.from(doc)..remove('docId');

    return GestureDetector(
      onTap: () async {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => PromptViewScreen(data: data, docId: docId),
          ),
        );
        onRefreshFavorites();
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
            // ── Image ──
            if (imageUrl.isNotEmpty)
              CachedPromptImage(
                imageUrl: imageUrl,
                width: double.infinity,
                fit: BoxFit.fitWidth,
              )
            else
              Container(
                height: 120,
                color: isDark ? const Color(0xFF2A2A2A) : Colors.grey[200],
                child: const Center(
                  child:
                      Icon(Icons.image_outlined, color: Colors.grey, size: 28),
                ),
              ),

            // ── Heart Overlay in Top Corner ──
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
                      isFavorite ? Icons.favorite : Icons.favorite_border,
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

// ─── Trending Card ─────────────────────────────────────────────────────────────

class TrendingCard extends StatelessWidget {
  final Map<String, dynamic> doc;
  final bool isFavorite;
  final Future<void> Function(String) onToggleFavorite;
  final VoidCallback onRefreshFavorites;

  const TrendingCard({
    super.key,
    required this.doc,
    required this.isFavorite,
    required this.onToggleFavorite,
    required this.onRefreshFavorites,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final docId = doc['docId'] as String;
    final imageUrl = (doc['imageUrl'] as String?)?.trim() ?? '';
    final title = (doc['title'] as String?)?.trim() ?? 'Untitled';

    final data = Map<String, dynamic>.from(doc)..remove('docId');

    return GestureDetector(
      onTap: () async {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => PromptViewScreen(data: data, docId: docId),
          ),
        );
        onRefreshFavorites();
      },
      child: Container(
        width: 140,
        margin: const EdgeInsets.only(right: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.08),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            children: [
              // Image
              Positioned.fill(
                child: imageUrl.isNotEmpty
                    ? CachedPromptImage(
                        imageUrl: imageUrl,
                        fit: BoxFit.cover,
                        errorWidget: Container(
                          color:
                              isDark ? AppColors.darkSurface : Colors.grey[200],
                          child: Icon(
                            Icons.image_outlined,
                            color: isDark ? Colors.grey[700] : Colors.grey[400],
                            size: 28,
                          ),
                        ),
                      )
                    : Container(
                        color:
                            isDark ? AppColors.darkSurface : Colors.grey[200],
                        child: Icon(
                          Icons.image_outlined,
                          color: isDark ? Colors.grey[700] : Colors.grey[400],
                          size: 28,
                        ),
                      ),
              ),
              // Gradient Overlay
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.1),
                        Colors.black.withValues(alpha: 0.8),
                      ],
                      stops: const [0.0, 0.5, 1.0],
                    ),
                  ),
                ),
              ),
              // Content (Title & Favorite Heart button)
              Positioned(
                bottom: 8,
                left: 8,
                right: 8,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    GestureDetector(
                      onTap: () async {
                        await onToggleFavorite(docId);
                      },
                      child: Icon(
                        isFavorite ? Icons.favorite : Icons.favorite_border,
                        color: isFavorite ? Colors.red : Colors.white,
                        size: 18,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
