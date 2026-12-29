import 'package:flutter/material.dart';
import '../constants/app_theme.dart';
import 'tabs/home_tab.dart';
import '../services/favorites_service.dart';
import '../widgets/ad_banner_widget.dart';

class CategoryPromptsScreen extends StatefulWidget {
  final String categoryName;
  final List<Map<String, dynamic>> docs;
  final Set<String> favorites;
  final Future<void> Function(String) onToggleFavorite;
  final VoidCallback onRefreshFavorites;

  const CategoryPromptsScreen({
    super.key,
    required this.categoryName,
    required this.docs,
    required this.favorites,
    required this.onToggleFavorite,
    required this.onRefreshFavorites,
  });

  @override
  State<CategoryPromptsScreen> createState() => _CategoryPromptsScreenState();
}

class _CategoryPromptsScreenState extends State<CategoryPromptsScreen> {
  Set<String> _localFavorites = {};
  List<Map<String, dynamic>> _shuffledDocs = [];

  @override
  void initState() {
    super.initState();
    _localFavorites = Set.from(widget.favorites);
    _shuffledDocs = List<Map<String, dynamic>>.from(widget.docs)..shuffle();
  }

  Future<void> _onRefresh() async {
    setState(() {
      _shuffledDocs = List<Map<String, dynamic>>.from(_shuffledDocs)..shuffle();
    });
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _toggleFavorite(String docId) async {
    await widget.onToggleFavorite(docId);
    final favs = await FavoritesService.getFavorites();
    if (mounted) {
      setState(() {
        _localFavorites = favs;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.lightBackground,
      appBar: AppBar(
        title: Text(
          widget.categoryName,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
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
              child: _shuffledDocs.isEmpty
                  ? Center(
                      child: Text(
                        'No prompts in this category',
                        style: TextStyle(
                          color: Colors.grey[500],
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    )
                  : RefreshIndicator(
                      color: isDark ? Colors.white : const Color(0xFF18181B),
                      onRefresh: _onRefresh,
                      child: PinterestGrid(
                        docs: _shuffledDocs,
                        favorites: _localFavorites,
                        onToggleFavorite: _toggleFavorite,
                        onRefreshFavorites: widget.onRefreshFavorites,
                      ),
                    ),
            ),
            const AdBannerWidget(),
          ],
        ),
      ),
    );
  }
}
