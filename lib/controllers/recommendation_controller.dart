import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';
import 'package:tiktok_tutorial/constants.dart';
import 'package:tiktok_tutorial/models/video.dart';

class RecommendationController extends GetxController {
  // --- For You Feed ---
  final Rx<List<Video>> _forYouVideos = Rx<List<Video>>([]);
  final Rx<List<Video>> _followingVideos = Rx<List<Video>>([]);
  final RxInt currentTab = 0.obs;
  final RxBool isLoading = true.obs;

  List<Video> get forYouVideos => _forYouVideos.value;
  List<Video> get followingVideos => _followingVideos.value;

  // --- Suggested Users ---
  final Rx<List<Map<String, dynamic>>> _suggestedUsers =
      Rx<List<Map<String, dynamic>>>([]);
  List<Map<String, dynamic>> get suggestedUsers => _suggestedUsers.value;

  // --- Caption Generator ---
  final Rx<List<String>> _suggestedHashtags = Rx<List<String>>([]);
  final RxString suggestedCaption = ''.obs;
  List<String> get suggestedHashtags => _suggestedHashtags.value;

  // --- Similar Videos ---
  final Rx<List<Video>> _similarVideos = Rx<List<Video>>([]);
  List<Video> get similarVideos => _similarVideos.value;

  // Internal state
  Set<String> _followingUids = {};
  Set<String> _likedCreatorUids = {};
  Set<String> _userHashtags = {};
  List<String>? _shuffledOrder; // video IDs in shuffled order, set once

  @override
  void onInit() {
    super.onInit();
    _loadFollowing()
        .then((_) => _loadLikedCreators())
        .then((_) => _loadVideos());
  }

  void switchTab(int tab) {
    currentTab.value = tab;
  }

  // ==================== PHASE 1: For You Feed ====================

  Future<void> _loadFollowing() async {
    String uid = authController.user.uid;
    var followingDocs = await firestore
        .collection('users')
        .doc(uid)
        .collection('following')
        .get();
    _followingUids = followingDocs.docs.map((d) => d.id).toSet();
  }

  /// Loads creators whose videos the user has liked + user's own hashtag interests
  Future<void> _loadLikedCreators() async {
    String uid = authController.user.uid;
    var allVideos = await firestore.collection('videos').get();

    Set<String> likedCreators = {};
    Set<String> myHashtags = {};

    for (var doc in allVideos.docs) {
      var data = doc.data();
      List likes = data['likes'] ?? [];
      List hashtags = data['hashtags'] ?? [];

      // If user liked this video, track its creator and hashtags
      if (likes.contains(uid)) {
        likedCreators.add(data['uid']);
        for (var tag in hashtags) {
          myHashtags.add(tag.toString().toLowerCase());
        }
      }

      // Also collect hashtags from user's own videos
      if (data['uid'] == uid) {
        for (var tag in hashtags) {
          myHashtags.add(tag.toString().toLowerCase());
        }
      }
    }

    likedCreators.remove(uid); // exclude self
    _likedCreatorUids = likedCreators;
    _userHashtags = myHashtags;
  }

  void _loadVideos() {
    firestore.collection('videos').snapshots().listen((QuerySnapshot query) {
      // Build a map of all videos by ID for fast lookup
      Map<String, Video> videoMap = {};
      for (var element in query.docs) {
        var v = Video.fromSnap(element);
        videoMap[v.id] = v;
      }
      List<Video> allVideos = videoMap.values.toList();

      // Following tab: only followed creators, sorted by recency
      _followingVideos.value = allVideos
          .where((v) => _followingUids.contains(v.uid))
          .toList()
        ..sort((a, b) =>
            _getTimestamp(b.createdAt).compareTo(_getTimestamp(a.createdAt)));

      // For You tab: shuffle once, then preserve order on updates
      if (_shuffledOrder == null) {
        String currentUid = authController.user.uid;

        List<Video> mainFeed = [];
        List<Video> discoveryPool = [];

        for (var v in allVideos) {
          if (v.uid == currentUid ||
              _followingUids.contains(v.uid) ||
              _likedCreatorUids.contains(v.uid) ||
              _userHashtags.intersection(
                      v.hashtags.map((h) => h.toLowerCase()).toSet())
                  .isNotEmpty) {
            mainFeed.add(v);
          } else {
            discoveryPool.add(v);
          }
        }

        // Shuffle both pools randomly (only once per session)
        mainFeed.shuffle();
        discoveryPool.shuffle();

        // Interleave: 2 main : 1 discovery ratio
        List<String> order = [];
        int mainIdx = 0;
        int discIdx = 0;
        int position = 0;

        while (mainIdx < mainFeed.length || discIdx < discoveryPool.length) {
          if (position % 3 == 2 && discIdx < discoveryPool.length) {
            order.add(discoveryPool[discIdx++].id);
          } else if (mainIdx < mainFeed.length) {
            order.add(mainFeed[mainIdx++].id);
          } else if (discIdx < discoveryPool.length) {
            order.add(discoveryPool[discIdx++].id);
          }
          position++;
        }

        _shuffledOrder = order;
      }

      // Rebuild list using saved order, add any new videos at the end
      List<Video> ordered = [];
      Set<String> seen = {};
      for (String id in _shuffledOrder!) {
        if (videoMap.containsKey(id)) {
          ordered.add(videoMap[id]!);
          seen.add(id);
        }
      }
      // Append any new videos not yet in the order
      for (var v in allVideos) {
        if (!seen.contains(v.id)) {
          ordered.add(v);
          _shuffledOrder!.add(v.id);
        }
      }

      _forYouVideos.value = ordered;

      isLoading.value = false;
    });
  }

  int _getTimestamp(dynamic createdAt) {
    if (createdAt is Timestamp) return createdAt.millisecondsSinceEpoch;
    if (createdAt is DateTime) return createdAt.millisecondsSinceEpoch;
    return 0;
  }

  void incrementViewCount(String videoId) {
    firestore.collection('videos').doc(videoId).update({
      'viewCount': FieldValue.increment(1),
    });
  }

  // Keep likeVideo from VideoController so video_screen can use it
  likeVideo(String id) async {
    DocumentSnapshot doc = await firestore.collection('videos').doc(id).get();
    var uid = authController.user.uid;
    if ((doc.data()! as dynamic)['likes'].contains(uid)) {
      await firestore.collection('videos').doc(id).update({
        'likes': FieldValue.arrayRemove([uid]),
      });
    } else {
      await firestore.collection('videos').doc(id).update({
        'likes': FieldValue.arrayUnion([uid]),
      });
    }
  }

  // ==================== PHASE 2: Suggested Users ====================

  Future<void> loadSuggestedUsers() async {
    String currentUid = authController.user.uid;

    if (_followingUids.isEmpty) await _loadFollowing();

    Map<String, int> candidateScores = {};

    // Friends-of-friends
    for (String followedUid in _followingUids) {
      var theirFollowing = await firestore
          .collection('users')
          .doc(followedUid)
          .collection('following')
          .get();

      for (var doc in theirFollowing.docs) {
        String candidateUid = doc.id;
        if (candidateUid != currentUid &&
            !_followingUids.contains(candidateUid)) {
          candidateScores[candidateUid] =
              (candidateScores[candidateUid] ?? 0) + 1;
        }
      }
    }

    // Boost creators whose videos I liked
    var allVideos = await firestore.collection('videos').get();
    for (var videoDoc in allVideos.docs) {
      var data = videoDoc.data();
      List likes = data['likes'] ?? [];
      if (likes.contains(currentUid)) {
        String creatorUid = data['uid'];
        if (creatorUid != currentUid &&
            !_followingUids.contains(creatorUid)) {
          candidateScores[creatorUid] =
              (candidateScores[creatorUid] ?? 0) + 2;
        }
      }
    }

    // Sort and take top 10
    var sortedCandidates = candidateScores.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    var topCandidateUids =
        sortedCandidates.take(10).map((e) => e.key).toList();

    // Fetch user details
    List<Map<String, dynamic>> results = [];
    for (String uid in topCandidateUids) {
      DocumentSnapshot userDoc =
          await firestore.collection('users').doc(uid).get();
      if (userDoc.exists) {
        var userData = userDoc.data() as Map<String, dynamic>;
        results.add({
          'uid': userData['uid'],
          'name': userData['name'],
          'profilePhoto': userData['profilePhoto'],
          'mutualCount': candidateScores[uid],
        });
      }
    }
    _suggestedUsers.value = results;
  }

  // ==================== PHASE 3: Caption Generator ====================

  Future<void> generateCaptionSuggestions() async {
    var allVideosSnap = await firestore.collection('videos').get();

    List<Map<String, dynamic>> scoredVideos = [];
    Map<String, int> hashtagFrequency = {};
    Map<String, int> wordFrequency = {};

    for (var doc in allVideosSnap.docs) {
      var data = doc.data();
      double score = ((data['likes'] as List?)?.length ?? 0) * 3.0 +
          (data['commentCount'] ?? 0) * 5.0 +
          (data['shareCount'] ?? 0) * 8.0;
      scoredVideos.add({'data': data, 'score': score});
    }

    // Sort by score descending
    scoredVideos
        .sort((a, b) => (b['score'] as double).compareTo(a['score'] as double));

    // Take top 20% (minimum 1)
    int topCount =
        (scoredVideos.length * 0.2).ceil().clamp(1, scoredVideos.length);
    var topVideos = scoredVideos.take(topCount);

    for (var entry in topVideos) {
      String caption = entry['data']['caption'] ?? '';

      // Extract hashtags
      RegExp hashtagRegex = RegExp(r'#(\w+)');
      for (var match in hashtagRegex.allMatches(caption)) {
        String tag = match.group(1)!.toLowerCase();
        hashtagFrequency[tag] = (hashtagFrequency[tag] ?? 0) + 1;
      }

      // Extract meaningful words
      String cleanCaption = caption.replaceAll(RegExp(r'#\w+'), '');
      for (String word in cleanCaption.split(RegExp(r'\s+'))) {
        word = word.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
        if (word.length >= 3) {
          wordFrequency[word] = (wordFrequency[word] ?? 0) + 1;
        }
      }
    }

    // Top 15 hashtags by frequency
    var sortedTags = hashtagFrequency.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    _suggestedHashtags.value =
        sortedTags.take(15).map((e) => '#${e.key}').toList();

    // Build caption from top words
    var sortedWords = wordFrequency.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    var topWords = sortedWords.take(5).map((e) => e.key).toList();
    if (topWords.isNotEmpty) {
      suggestedCaption.value = topWords.join(' ') +
          (sortedTags.isNotEmpty ? ' #${sortedTags.first.key}' : '');
    }
  }

  // --- Caption-based hashtag suggestions ---
  final Rx<List<String>> _captionBasedHashtags = Rx<List<String>>([]);
  List<String> get captionBasedHashtags => _captionBasedHashtags.value;

  // AI-powered topic detection & hashtag dictionary
  static const Map<String, List<String>> _topicHashtags = {
    // Dance & Music
    'dance': ['#dance', '#dancer', '#dancing', '#choreography', '#moves'],
    'music': ['#music', '#song', '#beats', '#musicvideo', '#newmusic'],
    'sing': ['#singing', '#singer', '#vocals', '#cover', '#music'],
    'rap': ['#rap', '#hiphop', '#rapper', '#bars', '#freestyle'],
    'guitar': ['#guitar', '#guitarist', '#acoustic', '#music', '#musician'],
    'piano': ['#piano', '#pianist', '#keys', '#music', '#classical'],
    'beat': ['#beats', '#producer', '#music', '#rhythm', '#vibe'],
    'concert': ['#concert', '#live', '#music', '#performance', '#festival'],

    // Food & Cooking
    'food': ['#food', '#foodie', '#yummy', '#delicious', '#foodporn'],
    'cook': ['#cooking', '#chef', '#recipe', '#homemade', '#kitchen'],
    'recipe': ['#recipe', '#cooking', '#homemade', '#foodie', '#tasty'],
    'eat': ['#eating', '#foodie', '#mukbang', '#yummy', '#hungry'],
    'bake': ['#baking', '#baker', '#dessert', '#homemade', '#sweet'],
    'cake': ['#cake', '#baking', '#dessert', '#sweet', '#birthday'],
    'pizza': ['#pizza', '#food', '#italianfood', '#yummy', '#foodie'],
    'coffee': ['#coffee', '#coffeelover', '#caffeine', '#morning', '#barista'],
    'breakfast': ['#breakfast', '#morning', '#food', '#healthy', '#brunch'],
    'lunch': ['#lunch', '#food', '#meal', '#yummy', '#lunchtime'],
    'dinner': ['#dinner', '#food', '#meal', '#homemade', '#yummy'],

    // Fitness & Health
    'gym': ['#gym', '#fitness', '#workout', '#gains', '#fitlife'],
    'workout': ['#workout', '#fitness', '#exercise', '#gym', '#training'],
    'fitness': ['#fitness', '#fit', '#healthy', '#workout', '#motivation'],
    'yoga': ['#yoga', '#namaste', '#flexibility', '#wellness', '#mindfulness'],
    'run': ['#running', '#runner', '#cardio', '#marathon', '#fitness'],
    'exercise': ['#exercise', '#fitness', '#workout', '#health', '#active'],
    'muscle': ['#muscle', '#bodybuilding', '#gains', '#strong', '#gym'],
    'health': ['#health', '#healthy', '#wellness', '#lifestyle', '#selfcare'],

    // Travel & Nature
    'travel': ['#travel', '#wanderlust', '#explore', '#adventure', '#trip'],
    'beach': ['#beach', '#ocean', '#summer', '#sea', '#sunset'],
    'mountain': ['#mountains', '#hiking', '#nature', '#adventure', '#explore'],
    'sunset': ['#sunset', '#golden', '#sky', '#nature', '#beautiful'],
    'nature': ['#nature', '#outdoors', '#beautiful', '#green', '#earth'],
    'city': ['#city', '#urban', '#citylife', '#downtown', '#skyline'],
    'road': ['#roadtrip', '#travel', '#adventure', '#drive', '#journey'],
    'ocean': ['#ocean', '#sea', '#water', '#waves', '#beach'],
    'forest': ['#forest', '#nature', '#trees', '#green', '#hiking'],
    'sky': ['#sky', '#clouds', '#beautiful', '#nature', '#skyline'],

    // Comedy & Entertainment
    'funny': ['#funny', '#comedy', '#humor', '#lol', '#meme'],
    'joke': ['#joke', '#funny', '#comedy', '#humor', '#laugh'],
    'laugh': ['#laugh', '#funny', '#comedy', '#humor', '#haha'],
    'prank': ['#prank', '#funny', '#comedy', '#prankster', '#lol'],
    'meme': ['#meme', '#funny', '#humor', '#viral', '#trending'],
    'skit': ['#skit', '#comedy', '#funny', '#acting', '#humor'],

    // Fashion & Beauty
    'fashion': ['#fashion', '#style', '#outfit', '#ootd', '#trendy'],
    'outfit': ['#outfit', '#ootd', '#fashion', '#style', '#lookoftheday'],
    'makeup': ['#makeup', '#beauty', '#mua', '#glam', '#cosmetics'],
    'hair': ['#hair', '#hairstyle', '#haircare', '#beauty', '#salon'],
    'style': ['#style', '#fashion', '#trendy', '#look', '#aesthetic'],
    'dress': ['#dress', '#fashion', '#style', '#outfit', '#elegant'],
    'shoes': ['#shoes', '#sneakers', '#footwear', '#fashion', '#kicks'],

    // Tech & Gaming
    'game': ['#gaming', '#gamer', '#videogames', '#gameplay', '#games'],
    'tech': ['#tech', '#technology', '#gadget', '#innovation', '#digital'],
    'code': ['#coding', '#programming', '#developer', '#tech', '#software'],
    'phone': ['#phone', '#smartphone', '#tech', '#mobile', '#gadget'],
    'computer': ['#computer', '#tech', '#setup', '#pc', '#technology'],
    'app': ['#app', '#tech', '#mobile', '#digital', '#software'],

    // Pets & Animals
    'dog': ['#dog', '#puppy', '#dogsofinstagram', '#cute', '#pet'],
    'cat': ['#cat', '#kitten', '#catsofinstagram', '#cute', '#pet'],
    'pet': ['#pet', '#animal', '#cute', '#love', '#adorable'],
    'animal': ['#animal', '#wildlife', '#nature', '#cute', '#animals'],

    // Education & Learning
    'learn': ['#learning', '#education', '#knowledge', '#study', '#tips'],
    'study': ['#study', '#student', '#learning', '#education', '#motivation'],
    'school': ['#school', '#student', '#education', '#learning', '#college'],
    'book': ['#book', '#reading', '#bookworm', '#literature', '#knowledge'],
    'tutorial': ['#tutorial', '#howto', '#learn', '#tips', '#diy'],
    'tip': ['#tips', '#lifehack', '#howto', '#useful', '#hack'],

    // Lifestyle & Vibes
    'love': ['#love', '#heart', '#couple', '#relationship', '#romance'],
    'friend': ['#friends', '#friendship', '#bestfriend', '#squad', '#bff'],
    'family': ['#family', '#love', '#home', '#together', '#familytime'],
    'birthday': ['#birthday', '#celebration', '#party', '#happybirthday', '#cake'],
    'party': ['#party', '#celebration', '#fun', '#nightlife', '#vibes'],
    'night': ['#nightlife', '#nightout', '#vibes', '#party', '#city'],
    'morning': ['#morning', '#goodmorning', '#sunrise', '#motivation', '#newday'],
    'vibe': ['#vibes', '#mood', '#aesthetic', '#chill', '#energy'],
    'aesthetic': ['#aesthetic', '#vibes', '#mood', '#art', '#beautiful'],
    'art': ['#art', '#artist', '#creative', '#artwork', '#design'],
    'photo': ['#photography', '#photo', '#camera', '#picture', '#snap'],
    'car': ['#car', '#cars', '#automotive', '#speed', '#drive'],
    'bike': ['#bike', '#cycling', '#motorcycle', '#ride', '#biker'],
    'home': ['#home', '#homedecor', '#interior', '#cozy', '#lifestyle'],
    'diy': ['#diy', '#craft', '#handmade', '#creative', '#doityourself'],
    'baby': ['#baby', '#cute', '#adorable', '#kids', '#parenting'],
    'wedding': ['#wedding', '#bride', '#love', '#marriage', '#weddingday'],
    'motivation': ['#motivation', '#inspire', '#success', '#hustle', '#goals'],
    'life': ['#life', '#lifestyle', '#living', '#moments', '#daily'],
    'happy': ['#happy', '#happiness', '#joy', '#smile', '#positivity'],
    'sad': ['#sad', '#emotional', '#feelings', '#mood', '#deep'],
    'summer': ['#summer', '#summervibes', '#hot', '#sun', '#vacation'],
    'winter': ['#winter', '#cold', '#snow', '#cozy', '#wintervibes'],
    'rain': ['#rain', '#rainy', '#monsoon', '#cozy', '#nature'],
  };

  // Generic trending hashtags to always include as fallback
  static const List<String> _trendingHashtags = [
    '#fyp', '#foryou', '#viral', '#trending', '#tiktok',
    '#explore', '#reels', '#foryoupage',
  ];

  /// AI-powered hashtag suggestion based on caption text analysis.
  /// Detects topics from caption keywords and suggests relevant hashtags.
  void suggestHashtagsFromCaption(String caption) {
    if (caption.trim().length < 2) {
      _captionBasedHashtags.value = [];
      return;
    }

    String lowerCaption = caption.toLowerCase();

    // Extract words from caption (ignoring existing hashtags)
    Set<String> captionWords = lowerCaption
        .replaceAll(RegExp(r'#\w+'), '')
        .replaceAll(RegExp(r'[^a-z0-9\s]'), '')
        .split(RegExp(r'\s+'))
        .where((w) => w.length >= 2)
        .toSet();

    // Collect already-used hashtags in caption to avoid duplicates
    Set<String> existingTags = RegExp(r'#(\w+)')
        .allMatches(lowerCaption)
        .map((m) => '#${m.group(1)!.toLowerCase()}')
        .toSet();

    // Score hashtags by topic matching
    Map<String, double> scores = {};

    for (String word in captionWords) {
      // Direct keyword match
      if (_topicHashtags.containsKey(word)) {
        for (String tag in _topicHashtags[word]!) {
          if (!existingTags.contains(tag)) {
            scores[tag] = (scores[tag] ?? 0) + 3.0;
          }
        }
      }

      // Partial/stem match (e.g., "dancing" matches "dance")
      for (var entry in _topicHashtags.entries) {
        if (word.startsWith(entry.key) || entry.key.startsWith(word)) {
          for (String tag in entry.value) {
            if (!existingTags.contains(tag)) {
              scores[tag] = (scores[tag] ?? 0) + 1.5;
            }
          }
        }
      }
    }

    // Add a couple trending tags as fallback with lower score
    if (scores.length < 3) {
      for (String tag in _trendingHashtags) {
        if (!existingTags.contains(tag)) {
          scores[tag] = (scores[tag] ?? 0) + 0.5;
        }
      }
    }

    // Sort by score and take top 10
    var sorted = scores.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    _captionBasedHashtags.value = sorted.take(10).map((e) => e.key).toList();
  }

  // ==================== PHASE 4: Similar Videos ====================

  void findSimilarVideos(Video sourceVideo) {
    List<Video> pool =
        _forYouVideos.value.where((v) => v.id != sourceVideo.id).toList();

    Set<String> sourceWords = _extractWords(sourceVideo.caption);
    Set<String> sourceHashtags =
        sourceVideo.hashtags.map((h) => h.toLowerCase()).toSet();
    double sourceEngagement = _rawEngagement(sourceVideo);

    List<MapEntry<Video, double>> scored = [];

    for (var video in pool) {
      double score = 0;

      // Same creator
      if (video.uid == sourceVideo.uid) score += 30;

      // Same song
      if (video.songName.toLowerCase() == sourceVideo.songName.toLowerCase() &&
          video.songName.isNotEmpty) {
        score += 20;
      }

      // Shared caption words
      Set<String> videoWords = _extractWords(video.caption);
      int sharedWords = sourceWords.intersection(videoWords).length;
      score += sharedWords * 5;

      // Shared hashtags
      Set<String> videoHashtags =
          video.hashtags.map((h) => h.toLowerCase()).toSet();
      int sharedTags = sourceHashtags.intersection(videoHashtags).length;
      score += sharedTags * 10;

      // Similar engagement level
      double videoEngagement = _rawEngagement(video);
      if (sourceEngagement > 0) {
        double ratio = videoEngagement / sourceEngagement;
        if (ratio >= 0.5 && ratio <= 1.5) score += 15;
      }

      if (score > 0) scored.add(MapEntry(video, score));
    }

    scored.sort((a, b) => b.value.compareTo(a.value));
    _similarVideos.value = scored.take(20).map((e) => e.key).toList();
  }

  Set<String> _extractWords(String text) {
    return text
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), '')
        .split(RegExp(r'\s+'))
        .where((w) => w.length >= 3)
        .toSet();
  }

  double _rawEngagement(Video video) {
    return video.likes.length * 3.0 +
        video.commentCount * 5.0 +
        video.shareCount * 8.0;
  }
}
