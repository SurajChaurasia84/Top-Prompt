// lib/services/prompt_data_service.dart
import 'dart:convert';
import 'package:flutter/foundation.dart';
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

  /// Primary fetch method called on app open or pull-to-refresh.
  /// 1. Reads local cached version & prompts.
  /// 2. Fast network check to version.json (with 3-4s timeout).
  /// 3. If remote version > local version (or if local cache empty), downloads new prompts.json immediately.
  /// 4. If remote version == local version or network fails, instantly returns local cached prompts.
  /// 5. No on-screen sudden mutations while reading.
  static Future<List<Map<String, dynamic>>> fetchAllPrompts({bool forceRemote = false}) async {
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

      // Check remote version
      int? remoteVersion;
      try {
        final verRes = await http
            .get(Uri.parse(_versionUrl))
            .timeout(const Duration(seconds: 4));
        if (verRes.statusCode == 200) {
          final verData = jsonDecode(verRes.body) as Map<String, dynamic>;
          remoteVersion = verData['version'] as int? ?? 1;
        }
      } catch (e) {
        debugPrint('Version check network error: $e');
      }

      // If remote version is newer, or forced, or local cache is empty: download fresh prompts
      final shouldDownloadNew = forceRemote ||
          localPrompts.isEmpty ||
          (remoteVersion != null && remoteVersion > localVersion);

      if (shouldDownloadNew) {
        final freshPrompts = await _fetchRemotePrompts(newVersion: remoteVersion);
        if (freshPrompts.isNotEmpty) {
          return freshPrompts;
        }
      }

      // Otherwise return existing local prompts
      return localPrompts;
    } catch (e) {
      debugPrint('Error loading prompts: $e');
      return [];
    }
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
    } catch (e) {
      debugPrint('Error in _fetchRemotePrompts: $e');
    }
    return [];
  }

  static Map<String, dynamic> _normalizePrompt(Map<String, dynamic> raw) {
    final docId = (raw['docId'] ?? raw['id'] ?? 'p_${raw.hashCode}').toString();
    final title = (raw['title'] as String?)?.trim() ?? 'Untitled';
    final prompt = (raw['prompt'] as String?)?.trim() ?? '';
    final imageUrl = (raw['imageUrl'] ?? raw['image'] as String?)?.trim() ?? '';

    String category = 'Trending';
    if (raw['categories'] is List && (raw['categories'] as List).isNotEmpty) {
      category = (raw['categories'] as List).first.toString();
    } else if (raw['category'] != null && raw['category'].toString().isNotEmpty) {
      category = raw['category'].toString();
    }

    final type = (raw['type'] != null && raw['type'].toString().isNotEmpty)
        ? raw['type'].toString()
        : category;

    final createdAt = raw['createdAt'] is int
        ? raw['createdAt']
        : DateTime.now().millisecondsSinceEpoch;

    return {
      'docId': docId,
      'title': title,
      'prompt': prompt,
      'imageUrl': imageUrl,
      'image': imageUrl,
      'category': category,
      'type': type,
      'createdAt': createdAt,
      'link': raw['link']?.toString() ?? '',
    };
  }
}
