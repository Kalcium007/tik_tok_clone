import 'package:flutter/material.dart';
import 'package:tiktok_tutorial/constants.dart';
import 'package:tiktok_tutorial/controllers/recommendation_controller.dart';
import 'package:tiktok_tutorial/controllers/upload_video_controller.dart';
import 'package:tiktok_tutorial/models/video.dart';
import 'package:tiktok_tutorial/views/screens/comment_screen.dart';
import 'package:tiktok_tutorial/views/widgets/circle_animation.dart';
import 'package:tiktok_tutorial/views/widgets/video_player_iten.dart';
import 'package:get/get.dart';

/// Full-screen vertical video feed for a single user's uploads.
/// Opens at [initialIndex] so tapping a profile thumbnail starts at
/// the correct video.
class ProfileVideosScreen extends StatefulWidget {
  final String uid;
  final int initialIndex;

  const ProfileVideosScreen({
    Key? key,
    required this.uid,
    required this.initialIndex,
  }) : super(key: key);

  @override
  State<ProfileVideosScreen> createState() => _ProfileVideosScreenState();
}

class _ProfileVideosScreenState extends State<ProfileVideosScreen> {
  List<Video> _videos = [];
  bool _loading = true;

  final RecommendationController recController =
      Get.put(RecommendationController());
  final UploadVideoController uploadController =
      Get.put(UploadVideoController());

  @override
  void initState() {
    super.initState();
    _fetchVideos();
  }

  Future<void> _fetchVideos() async {
    final snap = await firestore
        .collection('videos')
        .where('uid', isEqualTo: widget.uid)
        .get();
    final videos =
        snap.docs.map((d) => Video.fromSnap(d)).toList();
    if (mounted) {
      setState(() {
        _videos = videos;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_videos.isEmpty) {
      return Scaffold(
        appBar: AppBar(backgroundColor: Colors.black),
        body: const Center(
          child: Text('No videos', style: TextStyle(color: Colors.white)),
        ),
      );
    }

    final size = MediaQuery.of(context).size;

    return Scaffold(
      body: PageView.builder(
        itemCount: _videos.length,
        controller: PageController(
          initialPage: widget.initialIndex.clamp(0, _videos.length - 1),
          viewportFraction: 1,
        ),
        scrollDirection: Axis.vertical,
        onPageChanged: (i) =>
            recController.incrementViewCount(_videos[i].id),
        itemBuilder: (context, index) {
          final data = _videos[index];
          return Stack(
            children: [
              VideoPlayerItem(videoUrl: data.videoUrl),
              // Back button
              Positioned(
                top: 50,
                left: 16,
                child: GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: const Icon(Icons.arrow_back,
                      color: Colors.white, size: 28),
                ),
              ),
              // Delete button (own videos only)
              if (widget.uid == authController.user.uid)
                Positioned(
                  top: 50,
                  right: 16,
                  child: GestureDetector(
                    onTap: () => _confirmDelete(context, data, index),
                    child: const Icon(Icons.delete_outline,
                        color: Colors.red, size: 28),
                  ),
                ),
              // Bottom overlay: username, caption, song
              Column(
                children: [
                  const SizedBox(height: 100),
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        // Left: info
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(left: 20, bottom: 20),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  data.username,
                                  style: const TextStyle(
                                    fontSize: 20,
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  data.caption,
                                  style: const TextStyle(
                                      fontSize: 15, color: Colors.white),
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    const Icon(Icons.music_note,
                                        size: 15, color: Colors.white),
                                    const SizedBox(width: 4),
                                    Text(
                                      data.songName,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        // Right: action buttons
                        Container(
                          width: 100,
                          margin: EdgeInsets.only(top: size.height / 5),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              // Profile photo
                              _buildProfile(data.profilePhoto),
                              // Like
                              Column(
                                children: [
                                  InkWell(
                                    onTap: () =>
                                        recController.likeVideo(data.id),
                                    child: Icon(
                                      Icons.favorite,
                                      size: 40,
                                      color: data.likes.contains(
                                              authController.user.uid)
                                          ? Colors.red
                                          : Colors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 7),
                                  Text(
                                    data.likes.length.toString(),
                                    style: const TextStyle(
                                        fontSize: 20, color: Colors.white),
                                  ),
                                ],
                              ),
                              // Comment
                              Column(
                                children: [
                                  InkWell(
                                    onTap: () =>
                                        Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            CommentScreen(id: data.id),
                                      ),
                                    ),
                                    child: const Icon(Icons.comment,
                                        size: 40, color: Colors.white),
                                  ),
                                  const SizedBox(height: 7),
                                  Text(
                                    data.commentCount.toString(),
                                    style: const TextStyle(
                                        fontSize: 20, color: Colors.white),
                                  ),
                                ],
                              ),
                              // Share
                              Column(
                                children: [
                                  const Icon(Icons.reply,
                                      size: 40, color: Colors.white),
                                  const SizedBox(height: 7),
                                  Text(
                                    data.shareCount.toString(),
                                    style: const TextStyle(
                                        fontSize: 20, color: Colors.white),
                                  ),
                                ],
                              ),
                              // Spinning album art
                              CircleAnimation(
                                child: _buildMusicAlbum(data.profilePhoto),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  void _confirmDelete(BuildContext context, Video video, int index) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.grey[900],
        title:
            const Text('Delete video?', style: TextStyle(color: Colors.white)),
        content: const Text('This action cannot be undone.',
            style: TextStyle(color: Colors.grey)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child:
                const Text('Cancel', style: TextStyle(color: Colors.white)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(ctx).pop(); // close dialog
              await uploadController.deleteVideo(video.id);
              if (mounted) {
                Navigator.of(context).pop(true); // back to profile, signal refresh
              }
            },
            child:
                const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  Widget _buildProfile(String profilePhoto) {
    return SizedBox(
      width: 60,
      height: 60,
      child: Stack(children: [
        Positioned(
          left: 5,
          child: Container(
            width: 50,
            height: 50,
            padding: const EdgeInsets.all(1),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(25),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(25),
              child: Image(
                image: NetworkImage(profilePhoto),
                fit: BoxFit.cover,
              ),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _buildMusicAlbum(String profilePhoto) {
    return SizedBox(
      width: 60,
      height: 60,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(11),
            height: 50,
            width: 50,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Colors.grey, Colors.white],
              ),
              borderRadius: BorderRadius.circular(25),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(25),
              child: Image(
                image: NetworkImage(profilePhoto),
                fit: BoxFit.cover,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
