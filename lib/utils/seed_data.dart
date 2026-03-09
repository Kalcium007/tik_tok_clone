import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:tiktok_tutorial/constants.dart';

/// Populates Firestore with demo users + videos so all 4 AI
/// recommendation features can be demonstrated immediately.
///
/// 5 fake creators, 24 videos, varied hashtags/engagement, follow graph.
/// The current user auto-follows dance_queen + foodie_life, so:
///   • Following tab  → their videos appear
///   • Suggested Users → fitness_guru / comedy_king / travel_sam (FOF)
///   • Caption Gen    → trending hashtags from high-engagement videos
///   • Similar Videos → linked by shared hashtags & song names
class SeedData {
  // ── pool of fake liker UIDs (used to fill the `likes` array) ─────────────
  static final List<String> _pool = List.generate(50, (i) => 'fake_liker_$i');

  // ── fake creators ─────────────────────────────────────────────────────────
  static final List<Map<String, dynamic>> _users = [
    {
      'uid': 'seed_dance_queen',
      'name': 'Maya Rodriguez',
      'email': 'maya@demo.com',
      'profilePhoto': 'https://i.pravatar.cc/150?img=1',
    },
    {
      'uid': 'seed_foodie_life',
      'name': 'Jamie Oliver Jr',
      'email': 'jamie@demo.com',
      'profilePhoto': 'https://i.pravatar.cc/150?img=2',
    },
    {
      'uid': 'seed_fitness_guru',
      'name': 'Alex Strong',
      'email': 'alex@demo.com',
      'profilePhoto': 'https://i.pravatar.cc/150?img=3',
    },
    {
      'uid': 'seed_travel_sam',
      'name': 'Sam Wanderlust',
      'email': 'sam@demo.com',
      'profilePhoto': 'https://i.pravatar.cc/150?img=4',
    },
    {
      'uid': 'seed_comedy_king',
      'name': 'Funny Mike',
      'email': 'mike@demo.com',
      'profilePhoto': 'https://i.pravatar.cc/150?img=5',
    },
  ];

  /// Follow graph: key follows everyone in value list.
  /// Current user will auto-follow dance_queen + foodie_life.
  static const Map<String, List<String>> _followGraph = {
    'seed_dance_queen': ['seed_fitness_guru', 'seed_travel_sam'],
    'seed_foodie_life': ['seed_comedy_king', 'seed_fitness_guru'],
    'seed_fitness_guru': ['seed_dance_queen'],
    'seed_travel_sam': ['seed_foodie_life'],
    'seed_comedy_king': ['seed_travel_sam'],
  };

  // ── sample public-domain video URLs (Google sample bucket) ───────────────
  static const _v1 =
      'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerBlazes.mp4';
  static const _v2 =
      'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerEscapes.mp4';
  static const _v3 =
      'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerFun.mp4';
  static const _v4 =
      'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerJoyrides.mp4';
  static const _v5 =
      'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerMeltdowns.mp4';
  static const _v6 =
      'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ElephantsDream.mp4';
  static const _v7 =
      'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/TearsOfSteel.mp4';
  static const _v8 =
      'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/SubaruOutbackOnStreetAndDirt.mp4';
  static const _v9 =
      'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/VolkswagenGTIReview.mp4';
  static const _v10 =
      'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/WeAreGoingOnBullrun.mp4';

  // ── concise video builder helper ─────────────────────────────────────────
  static Map<String, dynamic> _vid(
    String uid,
    String username,
    String photo,
    String caption,
    List<String> tags,
    String song,
    String videoUrl,
    String thumb,
    int likes,          // how many fake likers
    int comments,
    int shares,
    int views,
    Duration ago,
  ) {
    final now = DateTime.now();
    return {
      'uid': uid,
      'username': username,
      'profilePhoto': photo,
      'caption': caption,
      'hashtags': tags,
      'songName': song,
      'videoUrl': videoUrl,
      'thumbnail': thumb,
      'likes': _pool.sublist(0, likes.clamp(0, _pool.length)),
      'commentCount': comments,
      'shareCount': shares,
      'viewCount': views,
      'createdAt': Timestamp.fromDate(now.subtract(ago)),
    };
  }

  // ── the 24 seed videos ───────────────────────────────────────────────────
  static List<Map<String, dynamic>> _buildVideos() => [
        // ── Maya Rodriguez / dance_queen ─── (followed by current user)
        _vid('seed_dance_queen', 'Maya Rodriguez', 'https://i.pravatar.cc/150?img=1',
            'When the beat drops just right 🔥 #dance #viral #fyp #music',
            ['dance', 'viral', 'fyp', 'music'], 'Blinding Lights - The Weeknd',
            _v1, 'https://picsum.photos/seed/d1/400/700',
            47, 90, 58, 8200, const Duration(hours: 2)),
        _vid('seed_dance_queen', 'Maya Rodriguez', 'https://i.pravatar.cc/150?img=1',
            'Trending choreo challenge! Join me 💃 #dance #challenge #trending',
            ['dance', 'challenge', 'trending'], 'As It Was - Harry Styles',
            _v2, 'https://picsum.photos/seed/d2/400/700',
            38, 62, 35, 5500, const Duration(days: 1)),
        _vid('seed_dance_queen', 'Maya Rodriguez', 'https://i.pravatar.cc/150?img=1',
            'Morning vibes only ☀️ #dance #fyp #viral',
            ['dance', 'fyp', 'viral'], 'Levitating - Dua Lipa',
            _v3, 'https://picsum.photos/seed/d3/400/700',
            25, 38, 18, 3100, const Duration(days: 2)),
        _vid('seed_dance_queen', 'Maya Rodriguez', 'https://i.pravatar.cc/150?img=1',
            'Try this with your bestie! #dance #music #friends',
            ['dance', 'music', 'friends'], 'Blinding Lights - The Weeknd',
            _v4, 'https://picsum.photos/seed/d4/400/700',
            14, 22, 10, 1800, const Duration(days: 4)),
        _vid('seed_dance_queen', 'Maya Rodriguez', 'https://i.pravatar.cc/150?img=1',
            'Old school never goes out of style 😎 #dance #throwback',
            ['dance', 'throwback'], 'Uptown Funk - Bruno Mars',
            _v5, 'https://picsum.photos/seed/d5/400/700',
            7, 10, 4, 900, const Duration(days: 7)),

        // ── Jamie Oliver Jr / foodie_life ─── (followed by current user)
        _vid('seed_foodie_life', 'Jamie Oliver Jr', 'https://i.pravatar.cc/150?img=2',
            'Pasta from scratch in 15 min! 🍝 #food #recipe #cooking #fyp',
            ['food', 'recipe', 'cooking', 'fyp'], 'Good as Hell - Lizzo',
            _v6, 'https://picsum.photos/seed/f1/400/700',
            19, 44, 26, 3600, const Duration(hours: 8)),
        _vid('seed_foodie_life', 'Jamie Oliver Jr', 'https://i.pravatar.cc/150?img=2',
            'Secret ramen hack 🍜 you NEED to try this #food #ramen #recipe',
            ['food', 'ramen', 'recipe'], 'Good as Hell - Lizzo',
            _v7, 'https://picsum.photos/seed/f2/400/700',
            15, 33, 17, 2800, const Duration(days: 1, hours: 6)),
        _vid('seed_foodie_life', 'Jamie Oliver Jr', 'https://i.pravatar.cc/150?img=2',
            'Best chocolate cake ever 🍰 #food #baking #yum',
            ['food', 'baking', 'yum'], 'Sugar - Maroon 5',
            _v8, 'https://picsum.photos/seed/f3/400/700',
            11, 22, 9, 1900, const Duration(days: 3)),
        _vid('seed_foodie_life', 'Jamie Oliver Jr', 'https://i.pravatar.cc/150?img=2',
            'Street food tour in 60 sec! 🌮 #food #travel #foodie',
            ['food', 'travel', 'foodie'], 'Dynamite - BTS',
            _v9, 'https://picsum.photos/seed/f4/400/700',
            8, 16, 7, 1300, const Duration(days: 5)),
        _vid('seed_foodie_life', 'Jamie Oliver Jr', 'https://i.pravatar.cc/150?img=2',
            'Smoothie bowl inspo 🥑 #food #healthy #recipe #yum',
            ['food', 'healthy', 'recipe', 'yum'], 'Happy - Pharrell Williams',
            _v10, 'https://picsum.photos/seed/f5/400/700',
            5, 9, 4, 700, const Duration(days: 8)),

        // ── Alex Strong / fitness_guru ─── (suggested user via FOF)
        _vid('seed_fitness_guru', 'Alex Strong', 'https://i.pravatar.cc/150?img=3',
            '10 min HIIT that will change your life 💪 #fitness #workout #gym #fyp',
            ['fitness', 'workout', 'gym', 'fyp'], 'Eye of the Tiger - Survivor',
            _v1, 'https://picsum.photos/seed/g1/400/700',
            50, 130, 88, 12000, const Duration(hours: 1)),
        _vid('seed_fitness_guru', 'Alex Strong', 'https://i.pravatar.cc/150?img=3',
            'Protein meal prep Sunday 🥗 #fitness #health #gains',
            ['fitness', 'health', 'gains'], 'Eye of the Tiger - Survivor',
            _v2, 'https://picsum.photos/seed/g2/400/700',
            43, 82, 48, 8000, const Duration(days: 1)),
        _vid('seed_fitness_guru', 'Alex Strong', 'https://i.pravatar.cc/150?img=3',
            '30 day challenge results! 😱 #fitness #workout #challenge #viral',
            ['fitness', 'workout', 'challenge', 'viral'],
            "Can't Stop the Feeling - Justin Timberlake",
            _v3, 'https://picsum.photos/seed/g3/400/700',
            33, 58, 34, 5500, const Duration(days: 2)),
        _vid('seed_fitness_guru', 'Alex Strong', 'https://i.pravatar.cc/150?img=3',
            'Beginner home workout - no equipment! #fitness #home #health',
            ['fitness', 'home', 'health'], 'Stronger - Kanye West',
            _v4, 'https://picsum.photos/seed/g4/400/700',
            22, 36, 21, 3200, const Duration(days: 4)),
        _vid('seed_fitness_guru', 'Alex Strong', 'https://i.pravatar.cc/150?img=3',
            'Morning routine for maximum gains 🌅 #fitness #gym #morning',
            ['fitness', 'gym', 'morning'], 'Work Hard Play Hard - Wiz Khalifa',
            _v5, 'https://picsum.photos/seed/g5/400/700',
            13, 18, 9, 1800, const Duration(days: 6)),

        // ── Sam Wanderlust / travel_sam ─── (suggested user via FOF)
        _vid('seed_travel_sam', 'Sam Wanderlust', 'https://i.pravatar.cc/150?img=4',
            'Hidden beaches in Thailand 🏖️ #travel #adventure #wanderlust',
            ['travel', 'adventure', 'wanderlust'], 'Somewhere Only We Know - Keane',
            _v6, 'https://picsum.photos/seed/t1/400/700',
            10, 14, 6, 1000, const Duration(days: 2)),
        _vid('seed_travel_sam', 'Sam Wanderlust', 'https://i.pravatar.cc/150?img=4',
            'Budget travel tips that actually work ✈️ #travel #explore #tips',
            ['travel', 'explore', 'tips'], 'Feeling Good - Nina Simone',
            _v7, 'https://picsum.photos/seed/t2/400/700',
            7, 10, 4, 700, const Duration(days: 3)),
        _vid('seed_travel_sam', 'Sam Wanderlust', 'https://i.pravatar.cc/150?img=4',
            'Solo travel is the best decision 🌍 #travel #wanderlust #adventure',
            ['travel', 'wanderlust', 'adventure'], 'Somewhere Only We Know - Keane',
            _v8, 'https://picsum.photos/seed/t3/400/700',
            5, 8, 3, 500, const Duration(days: 5)),
        _vid('seed_travel_sam', 'Sam Wanderlust', 'https://i.pravatar.cc/150?img=4',
            'Street food hunting in Tokyo 🍣 #travel #food #japan',
            ['travel', 'food', 'japan'], 'Tokyo Drift - Teriyaki Boyz',
            _v9, 'https://picsum.photos/seed/t4/400/700',
            3, 6, 2, 350, const Duration(days: 8)),

        // ── Funny Mike / comedy_king ─── (suggested user via FOF)
        _vid('seed_comedy_king', 'Funny Mike', 'https://i.pravatar.cc/150?img=5',
            'When your mom finds your camera 😂 #funny #comedy #viral #fyp',
            ['funny', 'comedy', 'viral', 'fyp'], 'In My Feelings - Drake',
            _v10, 'https://picsum.photos/seed/c1/400/700',
            29, 68, 48, 6500, const Duration(hours: 5)),
        _vid('seed_comedy_king', 'Funny Mike', 'https://i.pravatar.cc/150?img=5',
            'POV: trying to wake up on Monday 😩 #funny #relatable #meme',
            ['funny', 'relatable', 'meme'], 'In My Feelings - Drake',
            _v1, 'https://picsum.photos/seed/c2/400/700',
            21, 42, 30, 4100, const Duration(days: 1, hours: 3)),
        _vid('seed_comedy_king', 'Funny Mike', 'https://i.pravatar.cc/150?img=5',
            'My dog judging my dance moves 🐶 #funny #comedy #dog #viral',
            ['funny', 'comedy', 'dog', 'viral'], 'Happy - Pharrell Williams',
            _v2, 'https://picsum.photos/seed/c3/400/700',
            16, 30, 20, 2900, const Duration(days: 3)),
        _vid('seed_comedy_king', 'Funny Mike', 'https://i.pravatar.cc/150?img=5',
            'Trying every food trend in 60 sec 🤣 #funny #food #challenge',
            ['funny', 'food', 'challenge'], 'Telephone - Lady Gaga',
            _v3, 'https://picsum.photos/seed/c4/400/700',
            10, 20, 13, 1900, const Duration(days: 5)),
        _vid('seed_comedy_king', 'Funny Mike', 'https://i.pravatar.cc/150?img=5',
            'Why does this always happen to me 😂 #funny #lol #comedy',
            ['funny', 'lol', 'comedy'], 'Happy - Pharrell Williams',
            _v4, 'https://picsum.photos/seed/c5/400/700',
            7, 14, 8, 1200, const Duration(days: 7)),
      ];

  // ── public API ────────────────────────────────────────────────────────────

  /// Returns true if demo data has already been seeded.
  static Future<bool> isSeeded() async {
    final doc =
        await firestore.collection('users').doc('seed_dance_queen').get();
    return doc.exists;
  }

  /// Creates all demo users, follow relationships, and videos in Firestore.
  static Future<void> seedDemoData(String currentUid) async {
    if (await isSeeded()) {
      Get.snackbar(
        'Already seeded',
        'Demo data already exists. Clear it first to reseed.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.orange.shade800,
        colorText: Colors.white,
      );
      return;
    }

    // 1. Fake user documents
    final batch = firestore.batch();
    for (final u in _users) {
      batch.set(firestore.collection('users').doc(u['uid'] as String), u);
    }
    await batch.commit();

    // 2. Follow graph between fake users
    for (final entry in _followGraph.entries) {
      final followerUid = entry.key;
      for (final followingUid in entry.value) {
        await firestore
            .collection('users')
            .doc(followingUid)
            .collection('followers')
            .doc(followerUid)
            .set({});
        await firestore
            .collection('users')
            .doc(followerUid)
            .collection('following')
            .doc(followingUid)
            .set({});
      }
    }

    // 3. Current user auto-follows dance_queen + foodie_life
    for (final followeeUid in ['seed_dance_queen', 'seed_foodie_life']) {
      await firestore
          .collection('users')
          .doc(followeeUid)
          .collection('followers')
          .doc(currentUid)
          .set({});
      await firestore
          .collection('users')
          .doc(currentUid)
          .collection('following')
          .doc(followeeUid)
          .set({});
    }

    // 4. Videos (each gets a Firestore auto-ID stored in the 'id' field)
    for (final vid in _buildVideos()) {
      final ref = firestore.collection('videos').doc();
      await ref.set({...vid, 'id': ref.id});
    }

    Get.snackbar(
      'Demo data ready! 🎉',
      '5 users + 24 videos added. Restart the app to see them.',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.green.shade700,
      colorText: Colors.white,
      duration: const Duration(seconds: 5),
    );
  }

  /// Deletes all seeded demo data (users + their subcollections + videos).
  static Future<void> clearDemoData(String currentUid) async {
    final seedUids = _users.map((u) => u['uid'] as String).toList();

    // Remove current user's follows to the demo accounts
    for (final followeeUid in ['seed_dance_queen', 'seed_foodie_life']) {
      await firestore
          .collection('users')
          .doc(followeeUid)
          .collection('followers')
          .doc(currentUid)
          .delete();
      await firestore
          .collection('users')
          .doc(currentUid)
          .collection('following')
          .doc(followeeUid)
          .delete();
    }

    // Delete follow subcollections and user docs
    for (final uid in seedUids) {
      final followers =
          await firestore.collection('users').doc(uid).collection('followers').get();
      for (final d in followers.docs) {
        await d.reference.delete();
      }
      final following =
          await firestore.collection('users').doc(uid).collection('following').get();
      for (final d in following.docs) {
        await d.reference.delete();
      }
      await firestore.collection('users').doc(uid).delete();
    }

    // Delete all seeded videos
    for (final uid in seedUids) {
      final videos = await firestore
          .collection('videos')
          .where('uid', isEqualTo: uid)
          .get();
      for (final d in videos.docs) {
        await d.reference.delete();
      }
    }

    Get.snackbar(
      'Demo data cleared',
      'All seeded data has been removed.',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.red.shade700,
      colorText: Colors.white,
    );
  }
}
