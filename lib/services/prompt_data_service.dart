// lib/services/prompt_data_service.dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class PromptDataService {
  static const String _cacheKey = 'cached_prompts_list_v2';
  static const String _versionKey = 'cached_prompts_version';

  // ── Remote URLs from SurajChaurasia84/Image-Prompts-Dt ──
  static const String _versionUrl =
      'https://raw.githubusercontent.com/SurajChaurasia84/Image-Prompts-Dt/main/version.json';
  static const String _promptsUrl =
      'https://raw.githubusercontent.com/SurajChaurasia84/Image-Prompts-Dt/main/prompts.json';

  static List<Map<String, dynamic>>? _memoryCache;
  static Future<List<Map<String, dynamic>>>? _inFlight;
  static bool _checkedRemoteThisSession = false;

  /// Synchronous access to in-memory cached prompts (null if not yet loaded).
  static List<Map<String, dynamic>>? get cachedPrompts => _memoryCache;

  /// Primary fetch method called on app open or pull-to-refresh.
  /// 1. Returns in-memory cache immediately if available (unless [forceRefresh] is true).
  /// 2. Deduplicates concurrent calls via [_inFlight] so version.json is only checked once per session.
  /// 3. Checks remote version.json and downloads prompts.json only when remote version > local version or cache is empty.
  static Future<List<Map<String, dynamic>>> fetchAllPrompts({bool forceRefresh = false}) async {
    if (!forceRefresh) {
      if (_memoryCache != null && _memoryCache!.isNotEmpty) {
        return List<Map<String, dynamic>>.from(_memoryCache!);
      }
      if (_inFlight != null) {
        return List<Map<String, dynamic>>.from(await _inFlight!);
      }
    }

    final future = _loadPrompts(forceRefresh: forceRefresh);
    if (!forceRefresh) {
      _inFlight = future;
    }
    try {
      final result = await future;
      return List<Map<String, dynamic>>.from(result);
    } finally {
      if (_inFlight == future) {
        _inFlight = null;
      }
    }
  }

  static Future<List<Map<String, dynamic>>> _loadPrompts({required bool forceRefresh}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final localVersion = prefs.getInt(_versionKey) ?? 0;
      final cachedJson = prefs.getString(_cacheKey);

      List<Map<String, dynamic>> localPrompts = [];
      if (cachedJson != null && cachedJson.isNotEmpty) {
        try {
          final decoded = jsonDecode(cachedJson) as List<dynamic>;
          localPrompts = decoded
              .map((e) => _normalizePrompt(Map<String, dynamic>.from(e as Map)))
              .toList();
        } catch (_) {}
      }

      if (!forceRefresh && localPrompts.isNotEmpty) {
        _memoryCache = localPrompts;
        if (!_checkedRemoteThisSession) {
          _checkedRemoteThisSession = true;
          _syncInBackground(localVersion);
        }
        return localPrompts;
      }

      // Check remote version (only reached when local cache is empty or forceRefresh is true)
      int? remoteVersion;
      try {
        final verRes = await http
            .get(Uri.parse(_versionUrl))
            .timeout(const Duration(seconds: 4));
        if (verRes.statusCode == 200) {
          final verData = jsonDecode(verRes.body) as Map<String, dynamic>;
          remoteVersion = verData['version'] as int? ?? 1;
        }
        _checkedRemoteThisSession = true;
      } catch (_) {}

      // If remote version is newer, or local cache is empty: download fresh prompts
      final shouldDownloadNew =
          localPrompts.isEmpty ||
          (remoteVersion != null && remoteVersion > localVersion);

      if (shouldDownloadNew) {
        final freshPrompts = await _fetchRemotePrompts(newVersion: remoteVersion);
        if (freshPrompts.isNotEmpty) {
          _memoryCache = freshPrompts;
          return freshPrompts;
        }
      }

      // Otherwise cache and return existing local prompts
      if (localPrompts.isNotEmpty) {
        _memoryCache = localPrompts;
      }
      return localPrompts;
    } catch (_) {
      return _memoryCache ?? [];
    }
  }

  /// Silent background check once per session so startup never blocks on network.
  static Future<void> _syncInBackground(int localVersion) async {
    try {
      final verRes = await http
          .get(Uri.parse(_versionUrl))
          .timeout(const Duration(seconds: 4));
      if (verRes.statusCode == 200) {
        final verData = jsonDecode(verRes.body) as Map<String, dynamic>;
        final remoteVersion = verData['version'] as int? ?? 1;
        if (remoteVersion > localVersion) {
          final freshPrompts = await _fetchRemotePrompts(newVersion: remoteVersion);
          if (freshPrompts.isNotEmpty) {
            _memoryCache = freshPrompts;
          }
        }
      }
    } catch (_) {}
  }

  /// Downloads prompts.json and saves to cache
  static Future<List<Map<String, dynamic>>> _fetchRemotePrompts({int? newVersion}) async {
    try {
      final promptRes = await http
          .get(Uri.parse(_promptsUrl))
          .timeout(const Duration(seconds: 8));

      if (promptRes.statusCode == 200) {
        final decoded = jsonDecode(promptRes.body);
        List<dynamic>? rawList;
        if (decoded is List) {
          rawList = decoded;
        } else if (decoded is Map<String, dynamic> && decoded['prompts'] is List) {
          rawList = decoded['prompts'] as List;
        }

        if (rawList != null && rawList.isNotEmpty) {
          final list = rawList
              .map((e) => _normalizePrompt(Map<String, dynamic>.from(e as Map)))
              .toList();
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(_cacheKey, jsonEncode(list));

          if (newVersion != null) {
            await prefs.setInt(_versionKey, newVersion);
          }

          return list;
        }
      }
    } catch (_) {}
    return [];
  }

  /// Extracts deduplicated category names from a prompt map (supports both `category` and `categories`).
  static List<String> extractCategories(Map<String, dynamic> raw) {
    final List<String> result = [];
    final Set<String> seenLower = {};

    void addCat(dynamic value) {
      if (value == null) return;
      if (value is List) {
        for (final item in value) {
          addCat(item);
        }
        return;
      }
      final s = value.toString().trim();
      if (s.isEmpty) return;
      final lower = s.toLowerCase();
      if (seenLower.add(lower)) {
        result.add(s);
      }
    }

    addCat(raw['category']);
    addCat(raw['categories']);
    return result;
  }

  static Map<String, dynamic> _normalizePrompt(Map<String, dynamic> raw) {
    final docId = (raw['docId'] ?? raw['id'] ?? 'p_${raw.hashCode}').toString();
    final title = (raw['title'] as String?)?.trim() ?? 'Untitled';
    final prompt = (raw['prompt'] as String?)?.trim() ?? '';
    final imageUrl = (raw['imageUrl'] ?? raw['image'] as String?)?.trim() ?? '';

    final categories = extractCategories(raw);
    if (categories.isEmpty) {
      categories.add('Trending');
    }

    return {
      'docId': docId,
      'title': title,
      'prompt': prompt,
      'imageUrl': imageUrl,
      'image': imageUrl,
      'category': categories.first,
      'categories': categories,
    };
  }
}
