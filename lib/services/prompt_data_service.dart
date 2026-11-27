// lib/services/prompt_data_service.dart
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class PromptDataService {
  static const String _cacheKey = 'cached_prompts_list_v2';
  static const String _defaultUrl =
      'https://raw.githubusercontent.com/surajchaurasia84/Try-Prompt/main/prompts.json';

  // ── Bundled default prompts (guarantees offline & instant screen loading) ─
  static final List<Map<String, dynamic>> _defaultPrompts = [
    // ── Portrait ──
    {
      'docId': 'p_port_1',
      'title': 'Neon Cyberpunk Geisha',
      'category': 'Portrait',
      'type': 'Portrait',
      'imageUrl': 'https://images.unsplash.com/photo-1578632767115-351597cf2477?w=800&q=80',
      'prompt': 'Hyper-realistic AI portrait of a cybernetic geisha with glowing crimson and teal optical circuitry on porcelain skin, intricate metallic headpiece, traditional silk kimono, moody rainy neo-Tokyo background, shallow depth of field, 85mm f/1.2 lens, Octane render, photorealistic 8k.',
      'createdAt': DateTime.now().subtract(const Duration(minutes: 5)).millisecondsSinceEpoch,
    },
    {
      'docId': 'p_port_2',
      'title': 'Cinematic Noir Studio Portrait',
      'category': 'Portrait',
      'type': 'Portrait',
      'imageUrl': 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=800&q=80',
      'prompt': 'Dramatic high-fashion studio portrait of a woman with captivating hazel eyes, volumetric rim lighting, subtle film grain, Hasselblad medium format camera, editorial magazine cover, ultra-detailed skin texture, soft shadows, 8k resolution.',
      'createdAt': DateTime.now().subtract(const Duration(minutes: 15)).millisecondsSinceEpoch,
    },
    {
      'docId': 'p_port_3',
      'title': 'Vintage 35mm Sunkissed Portrait',
      'category': 'Portrait',
      'type': 'Portrait',
      'imageUrl': 'https://images.unsplash.com/photo-1517841905240-472988babdf9?w=800&q=80',
      'prompt': 'Nostalgic 1990s aesthetic portrait shot on Kodak Portra 400 film, natural golden sunset backlighting creating warm halo on hair, freckles, effortless candid expression, dreamy analog bokeh, cinematic color grading.',
      'createdAt': DateTime.now().subtract(const Duration(minutes: 30)).millisecondsSinceEpoch,
    },
    {
      'docId': 'p_port_4',
      'title': 'Futuristic Cyber Warrior Headshot',
      'category': 'Portrait',
      'type': 'Portrait',
      'imageUrl': 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=800&q=80',
      'prompt': 'Close-up portrait of a futuristic tactical warrior with bionic eye implant, dual-tone magenta and cyan neon illumination, wet raindrops on cheekbones, sharp jawline, cinematic movie still, Unreal Engine 5 photorealistic.',
      'createdAt': DateTime.now().subtract(const Duration(hours: 1)).millisecondsSinceEpoch,
    },

    // ── Couple ──
    {
      'docId': 'p_coup_1',
      'title': 'Sunset Coastal Romance',
      'category': 'Couple',
      'type': 'Couple',
      'imageUrl': 'https://images.unsplash.com/photo-1516589178581-6cd7833ae3b2?w=800&q=80',
      'prompt': 'Cinematic wide shot of a young couple embracing passionately on an ocean cliff edge during vibrant golden sunset, dramatic crashing sea waves, soft sea breeze fluttering hair and linen clothing, warm lens flare, romantic mood, 8k.',
      'createdAt': DateTime.now().subtract(const Duration(hours: 2)).millisecondsSinceEpoch,
    },
    {
      'docId': 'p_coup_2',
      'title': 'Parisian Autumn Cafe Couple',
      'category': 'Couple',
      'type': 'Couple',
      'imageUrl': 'https://images.unsplash.com/photo-1529333166437-7750a6dd5a70?w=800&q=80',
      'prompt': 'Intimate candid shot of a stylish couple sharing warm coffee at a vintage cobblestone Parisian sidewalk cafe, golden autumn leaves falling, soft morning fog, cozy wool trench coats, cinematic French romance movie aesthetic.',
      'createdAt': DateTime.now().subtract(const Duration(hours: 3)).millisecondsSinceEpoch,
    },
    {
      'docId': 'p_coup_3',
      'title': 'Twilight Campfire Stargazers',
      'category': 'Couple',
      'type': 'Couple',
      'imageUrl': 'https://images.unsplash.com/photo-1494774157365-9e04c6720e47?w=800&q=80',
      'prompt': 'Couple wrapped in a cozy patterned blanket sitting together beside a glowing campfire in pine woods, gazing at a breathtaking starry night sky with Milky Way galaxy, warm fire embers floating, magical atmospheric lighting.',
      'createdAt': DateTime.now().subtract(const Duration(hours: 4)).millisecondsSinceEpoch,
    },
    {
      'docId': 'p_coup_4',
      'title': 'Golden Hour Silhouette Romance',
      'category': 'Couple',
      'type': 'Couple',
      'imageUrl': 'https://images.unsplash.com/photo-1492562080023-ab3db95bfbce?w=800&q=80',
      'prompt': 'Dreamy silhouette of a couple holding hands in a field of tall wild grass at dusk, fiery orange and lavender twilight sky, rim-lit outlines, poetic emotional atmosphere, fine art photography, cinematic 35mm anamorphic.',
      'createdAt': DateTime.now().subtract(const Duration(hours: 5)).millisecondsSinceEpoch,
    },

    // ── Rainy Weather ──
    {
      'docId': 'p_rain_1',
      'title': 'Neon Tokyo Rain Storm',
      'category': 'Rainy Weather',
      'type': 'Rainy Weather',
      'imageUrl': 'https://images.unsplash.com/photo-1515694346937-94d85e41e6f0?w=800&q=80',
      'prompt': 'Heavy downpour on Shibuya Tokyo streets at midnight, vivid neon Kanji signs reflecting on puddle-covered asphalt, people walking with clear umbrella glowing under streetlights, mist and steam rising, Blade Runner cinematic mood.',
      'createdAt': DateTime.now().subtract(const Duration(hours: 6)).millisecondsSinceEpoch,
    },
    {
      'docId': 'p_rain_2',
      'title': 'Aesthetic Rainy Window Cafe',
      'category': 'Rainy Weather',
      'type': 'Rainy Weather',
      'imageUrl': 'https://images.unsplash.com/photo-1519692933481-e162a57d6721?w=800&q=80',
      'prompt': 'Macro close-up of water droplets dripping down a coffee shop window glass, steam rising from ceramic cup on wooden windowsill, blurred bokeh of city traffic lights and red taillights in rain outside, melancholic lo-fi aesthetic.',
      'createdAt': DateTime.now().subtract(const Duration(hours: 7)).millisecondsSinceEpoch,
    },
    {
      'docId': 'p_rain_3',
      'title': 'Solitary Walk in Misty Rain',
      'category': 'Rainy Weather',
      'type': 'Rainy Weather',
      'imageUrl': 'https://images.unsplash.com/photo-1437622368342-7a3d73a34c8f?w=800&q=80',
      'prompt': 'A lone figure in a long dark trench coat carrying a classic black umbrella down a foggy European cobblestone alley during continuous rain, glowing warm vintage street lamps, water puddles with rippling reflections, cinematic drama.',
      'createdAt': DateTime.now().subtract(const Duration(hours: 8)).millisecondsSinceEpoch,
    },
    {
      'docId': 'p_rain_4',
      'title': 'Night Rain Bokeh on Glass',
      'category': 'Rainy Weather',
      'type': 'Rainy Weather',
      'imageUrl': 'https://images.unsplash.com/photo-1501999635878-71cb5379c2d8?w=800&q=80',
      'prompt': 'Rain-drenched car windshield at night in a bustling metropolis, colorful circular bokeh orbs from traffic lights and neon storefronts, intricate water droplet refractions, moody ambient chillhop aesthetic, 8k resolution.',
      'createdAt': DateTime.now().subtract(const Duration(hours: 9)).millisecondsSinceEpoch,
    },

    // ── Mountain ──
    {
      'docId': 'p_mtn_1',
      'title': 'Majestic Misty Alpine Peaks',
      'category': 'Mountain',
      'type': 'Mountain',
      'imageUrl': 'https://images.unsplash.com/photo-1464822759023-fed622ff2c3b?w=800&q=80',
      'prompt': 'Epic panoramic landscape of towering snow-capped jagged mountain summits piercing through dense sea of morning fog, pristine crystal-clear glacial lake reflecting the peaks, first ray of golden sunrise, unreal engine 5, 8k.',
      'createdAt': DateTime.now().subtract(const Duration(hours: 10)).millisecondsSinceEpoch,
    },
    {
      'docId': 'p_mtn_2',
      'title': 'Moody Foggy Himalayan Pass',
      'category': 'Mountain',
      'type': 'Mountain',
      'imageUrl': 'https://images.unsplash.com/photo-1506744038136-46273834b3fb?w=800&q=80',
      'prompt': 'Atmospheric Nordic mountain valley with winding serpentine river and pine forest, dramatic low-hanging storm clouds rolling over dark granite crags, moody dark aesthetic, National Geographic award-winning landscape.',
      'createdAt': DateTime.now().subtract(const Duration(hours: 12)).millisecondsSinceEpoch,
    },
    {
      'docId': 'p_mtn_3',
      'title': 'Fiery Dolomites Alpenglow',
      'category': 'Mountain',
      'type': 'Mountain',
      'imageUrl': 'https://images.unsplash.com/photo-1486870591958-9b9d0d1dda99?w=800&q=80',
      'prompt': 'Iconic sharp jagged needles of Dolomite mountain range glowing in intense crimson and amber alpenglow during dusk, rugged rocky terrain, dramatic altitude perspective, crisp ultra-high definition clarity.',
      'createdAt': DateTime.now().subtract(const Duration(hours: 14)).millisecondsSinceEpoch,
    },
    {
      'docId': 'p_mtn_4',
      'title': 'Alpine Lake Forest Mirror',
      'category': 'Mountain',
      'type': 'Mountain',
      'imageUrl': 'https://images.unsplash.com/photo-1448375240586-882707db888b?w=800&q=80',
      'prompt': 'Still turquoise alpine lake bordered by tall emerald spruce trees with towering snow mountain peak in background, flawless glassy mirror water reflection, early morning dawn mist, serene nature photography.',
      'createdAt': DateTime.now().subtract(const Duration(hours: 16)).millisecondsSinceEpoch,
    },

    // ── Collage ──
    {
      'docId': 'p_col_1',
      'title': 'Vintage Polaroid Aesthetic Collage',
      'category': 'Collage',
      'type': 'Collage',
      'imageUrl': 'https://images.unsplash.com/photo-1513542789411-b6a5d4f31634?w=800&q=80',
      'prompt': 'Artistic multi-panel moodboard collage featuring vintage Polaroid snapshots, pressed wildflowers, washi tape strips, handwritten cursive notes, soft sepia paper textures, nostalgic aesthetic scrapbook composition.',
      'createdAt': DateTime.now().subtract(const Duration(hours: 18)).millisecondsSinceEpoch,
    },
    {
      'docId': 'p_col_2',
      'title': 'Cyberpunk Mixed-Media Moodboard',
      'category': 'Collage',
      'type': 'Collage',
      'imageUrl': 'https://images.unsplash.com/photo-1579783900882-c0d3dad7b119?w=800&q=80',
      'prompt': 'Futuristic graphic design collage combining cybernetic portrait fragments, glitch typography, neon grid lines, circuit schematics, vibrant holographic gradients, contemporary digital art collage.',
      'createdAt': DateTime.now().subtract(const Duration(hours: 20)).millisecondsSinceEpoch,
    },
    {
      'docId': 'p_col_3',
      'title': 'Minimalist Editorial Fashion Moodboard',
      'category': 'Collage',
      'type': 'Collage',
      'imageUrl': 'https://images.unsplash.com/photo-1509198397868-475647b2a1e5?w=800&q=80',
      'prompt': 'Clean minimalist aesthetic moodboard collage, architectural brutalist shadows, luxury fabric swatches, high-fashion model silhouettes, muted warm earth tone palette, modern editorial art layout.',
      'createdAt': DateTime.now().subtract(const Duration(hours: 22)).millisecondsSinceEpoch,
    },
    {
      'docId': 'p_col_4',
      'title': 'Botanical Nature Journal Collage',
      'category': 'Collage',
      'type': 'Collage',
      'imageUrl': 'https://images.unsplash.com/photo-1490730141103-6cac27aaab94?w=800&q=80',
      'prompt': 'Vintage botanical collector collage featuring dried herbs, delicate butterfly specimens, hand-sketched field notes on aged parchment, watercolor leaf washes, cottagecore aesthetic.',
      'createdAt': DateTime.now().subtract(const Duration(days: 1)).millisecondsSinceEpoch,
    },

    // ── Motion Blur ──
    {
      'docId': 'p_mot_1',
      'title': 'Tokyo Highway Neon Light Trails',
      'category': 'Motion Blur',
      'type': 'Motion Blur',
      'imageUrl': 'https://images.unsplash.com/photo-1509114397022-ed747cca3f65?w=800&q=80',
      'prompt': 'Long exposure motion blur photograph speeding down elevated Tokyo expressway at night, dynamic streaking red taillights and white headlights, futuristic speed sensation, sleek skyscrapers rushing by in blur, cinematic.',
      'createdAt': DateTime.now().subtract(const Duration(days: 1, hours: 2)).millisecondsSinceEpoch,
    },
    {
      'docId': 'p_mot_2',
      'title': 'Underground Subway Speed Blur',
      'category': 'Motion Blur',
      'type': 'Motion Blur',
      'imageUrl': 'https://images.unsplash.com/photo-1476820865390-c52aeebb9891?w=800&q=80',
      'prompt': 'Modern underground metro subway train zooming through station platform with heavy horizontal motion blur, solitary commuter standing motionless in contrast, cinematic movie still, high visual dynamism.',
      'createdAt': DateTime.now().subtract(const Duration(days: 1, hours: 4)).millisecondsSinceEpoch,
    },
    {
      'docId': 'p_mot_3',
      'title': 'Night City Panning Motion Blur',
      'category': 'Motion Blur',
      'type': 'Motion Blur',
      'imageUrl': 'https://images.unsplash.com/photo-1518609878373-06d740f60d8b?w=800&q=80',
      'prompt': 'Dynamic panning motion blur shot of a motorcycle rider speeding across illuminated downtown bridge at night, background spinning into vibrant abstract neon bokeh streaks, crisp focus on helmet, hyper-kinetic.',
      'createdAt': DateTime.now().subtract(const Duration(days: 1, hours: 6)).millisecondsSinceEpoch,
    },
    {
      'docId': 'p_mot_4',
      'title': 'High Speed Neon Tunnel Warp',
      'category': 'Motion Blur',
      'type': 'Motion Blur',
      'imageUrl': 'https://images.unsplash.com/photo-1508739773434-c26b3d09e071?w=800&q=80',
      'prompt': 'First-person perspective racing through a futuristic neon tunnel with extreme warp speed motion blur, hyperspace light lines stretching into infinity, electric cyan and violet glow, dynamic sci-fi action.',
      'createdAt': DateTime.now().subtract(const Duration(days: 1, hours: 8)).millisecondsSinceEpoch,
    },

    // ── Trending ──
    {
      'docId': 'p_trend_1',
      'title': 'Cyber Samurai in Heavy Rain',
      'category': 'Trending',
      'type': 'Trending',
      'imageUrl': 'https://images.unsplash.com/photo-1542751371-adc38448a05e?w=800&q=80',
      'prompt': 'Full-body cinematic portrait of a robotic cyber samurai standing in stormy downpour, glowing crimson energy katana, carbon-fiber armor with battle weathering, water droplets bouncing off armor, 8k resolution.',
      'createdAt': DateTime.now().subtract(const Duration(days: 1, hours: 10)).millisecondsSinceEpoch,
    },
    {
      'docId': 'p_trend_2',
      'title': 'Ethereal Aurora Over Peaks',
      'category': 'Trending',
      'type': 'Trending',
      'imageUrl': 'https://images.unsplash.com/photo-1519501025264-65ba15a82390?w=800&q=80',
      'prompt': 'Luminous green and purple aurora borealis swirling across starry midnight sky above jagged snowy mountain peaks, glowing glacial valley, hyper-realistic nature landscape, otherworldly magic.',
      'createdAt': DateTime.now().subtract(const Duration(days: 1, hours: 12)).millisecondsSinceEpoch,
    },
    {
      'docId': 'p_trend_3',
      'title': 'Tokyo Sunset After Rain',
      'category': 'Trending',
      'type': 'Trending',
      'imageUrl': 'https://images.unsplash.com/photo-1503899036084-c55cdd92da26?w=800&q=80',
      'prompt': 'Breathtaking Makoto Shinkai anime aesthetic city panorama at sunset, golden pink clouds reflected in wet city street puddles, cozy warm ambient city lights turning on, nostalgic anime romance feeling.',
      'createdAt': DateTime.now().subtract(const Duration(days: 1, hours: 14)).millisecondsSinceEpoch,
    },
  ];

  /// Fetch all prompts.
  /// 1. Return cached prompts immediately if present.
  /// 2. If empty, load bundled default prompts.
  /// 3. In the background, fetch remote static JSON if available.
  static Future<List<Map<String, dynamic>>> fetchAllPrompts() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedJson = prefs.getString(_cacheKey);

      List<Map<String, dynamic>> prompts = [];

      if (cachedJson != null && cachedJson.isNotEmpty) {
        try {
          final decoded = jsonDecode(cachedJson) as List<dynamic>;
          prompts = decoded
              .map((e) => _normalizePrompt(Map<String, dynamic>.from(e as Map)))
              .toList();
        } catch (_) {}
      }

      // If cache is empty, seed with rich default prompts
      if (prompts.isEmpty) {
        prompts = List<Map<String, dynamic>>.from(
          _defaultPrompts.map((p) => Map<String, dynamic>.from(p)),
        );
        // Save seed to cache for instant future loads
        await prefs.setString(_cacheKey, jsonEncode(prompts));
      }

      // Background remote check (silent non-blocking update)
      _fetchRemoteInBackground();

      return prompts;
    } catch (e) {
      debugPrint('Error loading prompts: $e');
      return List<Map<String, dynamic>>.from(
        _defaultPrompts.map((p) => Map<String, dynamic>.from(p)),
      );
    }
  }

  static Future<void> _fetchRemoteInBackground() async {
    try {
      final res = await http
          .get(Uri.parse(_defaultUrl))
          .timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        List<dynamic>? rawList;
        if (decoded is Map<String, dynamic> && decoded['prompts'] is List) {
          rawList = decoded['prompts'] as List;
        } else if (decoded is List) {
          rawList = decoded;
        }

        if (rawList != null && rawList.isNotEmpty) {
          final list = rawList
              .map((e) => _normalizePrompt(Map<String, dynamic>.from(e as Map)))
              .toList();
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(_cacheKey, jsonEncode(list));
        }
      }
    } catch (_) {
      // Remote silent fallback
    }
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
