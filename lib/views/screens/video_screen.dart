import 'package:flutter/material.dart';
import 'package:tiktok_tutorial/constants.dart';
import 'package:tiktok_tutorial/controllers/recommendation_controller.dart';
import 'package:tiktok_tutorial/models/video.dart';
import 'package:tiktok_tutorial/views/screens/comment_screen.dart';
import 'package:tiktok_tutorial/views/screens/similar_videos_screen.dart';
import 'package:tiktok_tutorial/views/widgets/circle_animation.dart';
import 'package:tiktok_tutorial/views/widgets/video_player_iten.dart';
import 'package:get/get.dart';

class VideoScreen extends StatelessWidget {
  VideoScreen({Key? key}) : super(key: key);

  final RecommendationController recController =
      Get.put(RecommendationController());

  buildProfile(String profilePhoto) {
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
        )
      ]),
    );
  }

  buildMusicAlbum(String profilePhoto) {
    return SizedBox(
      width: 60,
      height: 60,
      child: Column(
        children: [
          Container(
              padding: EdgeInsets.all(11),
              height: 50,
              width: 50,
              decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      Colors.grey,
                      Colors.white,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(25)),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(25),
                child: Image(
                  image: NetworkImage(profilePhoto),
                  fit: BoxFit.cover,
                ),
              ))
        ],
      ),
    );
  }

  List<TextSpan> _buildCaptionSpans(String caption) {
    List<TextSpan> spans = [];
    RegExp regex = RegExp(r'(#\w+)');
    int lastEnd = 0;
    for (var match in regex.allMatches(caption)) {
      if (match.start > lastEnd) {
        spans.add(TextSpan(
          text: caption.substring(lastEnd, match.start),
          style: const TextStyle(fontSize: 15, color: Colors.white),
        ));
      }
      spans.add(TextSpan(
        text: match.group(0),
        style: const TextStyle(
            fontSize: 15,
            color: Colors.lightBlueAccent,
            fontWeight: FontWeight.bold),
      ));
      lastEnd = match.end;
    }
    if (lastEnd < caption.length) {
      spans.add(TextSpan(
        text: caption.substring(lastEnd),
        style: const TextStyle(fontSize: 15, color: Colors.white),
      ));
    }
    if (spans.isEmpty) {
      spans.add(TextSpan(
        text: caption,
        style: const TextStyle(fontSize: 15, color: Colors.white),
      ));
    }
    return spans;
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      body: Obx(() {
        if (recController.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }

        List<Video> videos = recController.currentTab.value == 0
            ? recController.forYouVideos
            : recController.followingVideos;

        if (videos.isEmpty) {
          return Stack(
            children: [
              const Center(
                child: Text(
                  'No videos yet',
                  style: TextStyle(
                    fontSize: 25,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              _buildTabSelector(),
            ],
          );
        }

        return Stack(
          children: [
            PageView.builder(
              itemCount: videos.length,
              controller:
                  PageController(initialPage: 0, viewportFraction: 1),
              scrollDirection: Axis.vertical,
              onPageChanged: (index) {
                recController.incrementViewCount(videos[index].id);
              },
              itemBuilder: (context, index) {
                final data = videos[index];
                return Stack(
                  children: [
                    VideoPlayerItem(
                      videoUrl: data.videoUrl,
                    ),
                    Column(
                      children: [
                        const SizedBox(
                          height: 100,
                        ),
                        Expanded(
                          child: Row(
                            mainAxisSize: MainAxisSize.max,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.only(
                                    left: 20,
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceEvenly,
                                    children: [
                                      Text(
                                        data.username,
                                        style: const TextStyle(
                                          fontSize: 20,
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      RichText(
                                        text: TextSpan(
                                          children: _buildCaptionSpans(
                                              data.caption),
                                        ),
                                      ),
                                      Row(
                                        children: [
                                          const Icon(
                                            Icons.music_note,
                                            size: 15,
                                            color: Colors.white,
                                          ),
                                          Text(
                                            data.songName,
                                            style: const TextStyle(
                                              fontSize: 15,
                                              color: Colors.white,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      )
                                    ],
                                  ),
                                ),
                              ),
                              Container(
                                width: 100,
                                margin: EdgeInsets.only(
                                    top: size.height / 5),
                                child: Column(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceEvenly,
                                  children: [
                                    buildProfile(
                                      data.profilePhoto,
                                    ),
                                    Column(
                                      children: [
                                        InkWell(
                                          onTap: () => recController
                                              .likeVideo(data.id),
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
                                            fontSize: 20,
                                            color: Colors.white,
                                          ),
                                        )
                                      ],
                                    ),
                                    Column(
                                      children: [
                                        InkWell(
                                          onTap: () =>
                                              Navigator.of(context).push(
                                            MaterialPageRoute(
                                              builder: (context) =>
                                                  CommentScreen(
                                                id: data.id,
                                              ),
                                            ),
                                          ),
                                          child: const Icon(
                                            Icons.comment,
                                            size: 40,
                                            color: Colors.white,
                                          ),
                                        ),
                                        const SizedBox(height: 7),
                                        Text(
                                          data.commentCount.toString(),
                                          style: const TextStyle(
                                            fontSize: 20,
                                            color: Colors.white,
                                          ),
                                        )
                                      ],
                                    ),
                                    Column(
                                      children: [
                                        InkWell(
                                          onTap: () {},
                                          child: const Icon(
                                            Icons.reply,
                                            size: 40,
                                            color: Colors.white,
                                          ),
                                        ),
                                        const SizedBox(height: 7),
                                        Text(
                                          data.shareCount.toString(),
                                          style: const TextStyle(
                                            fontSize: 20,
                                            color: Colors.white,
                                          ),
                                        )
                                      ],
                                    ),
                                    Column(
                                      children: [
                                        InkWell(
                                          onTap: () =>
                                              Navigator.of(context).push(
                                            MaterialPageRoute(
                                              builder: (context) =>
                                                  SimilarVideosScreen(
                                                sourceVideo: data,
                                              ),
                                            ),
                                          ),
                                          child: const Icon(
                                            Icons.more_horiz,
                                            size: 35,
                                            color: Colors.white,
                                          ),
                                        ),
                                        const SizedBox(height: 7),
                                        const Text(
                                          'More',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.white,
                                          ),
                                        )
                                      ],
                                    ),
                                    CircleAnimation(
                                      child: buildMusicAlbum(
                                          data.profilePhoto),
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
            _buildTabSelector(),
          ],
        );
      }),
    );
  }

  Widget _buildTabSelector() {
    return Positioned(
      top: 50,
      left: 0,
      right: 0,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          GestureDetector(
            onTap: () => recController.switchTab(0),
            child: Obx(() => Text(
                  'For You',
                  style: TextStyle(
                    fontSize: 17,
                    color: Colors.white,
                    fontWeight: recController.currentTab.value == 0
                        ? FontWeight.bold
                        : FontWeight.normal,
                  ),
                )),
          ),
          const SizedBox(width: 20),
          GestureDetector(
            onTap: () => recController.switchTab(1),
            child: Obx(() => Text(
                  'Following',
                  style: TextStyle(
                    fontSize: 17,
                    color: Colors.white,
                    fontWeight: recController.currentTab.value == 1
                        ? FontWeight.bold
                        : FontWeight.normal,
                  ),
                )),
          ),
        ],
      ),
    );
  }
}
