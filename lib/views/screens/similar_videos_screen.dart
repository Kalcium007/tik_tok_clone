import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:tiktok_tutorial/controllers/recommendation_controller.dart';
import 'package:tiktok_tutorial/models/video.dart';

class SimilarVideosScreen extends StatelessWidget {
  final Video sourceVideo;
  SimilarVideosScreen({Key? key, required this.sourceVideo}) : super(key: key);

  final RecommendationController recController =
      Get.find<RecommendationController>();

  @override
  Widget build(BuildContext context) {
    recController.findSimilarVideos(sourceVideo);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.black12,
        title: const Text(
          'More Like This',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ),
      body: Obx(() {
        if (recController.similarVideos.isEmpty) {
          return const Center(
            child: Text(
              'No similar videos found',
              style: TextStyle(
                fontSize: 20,
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          );
        }
        return GridView.builder(
          itemCount: recController.similarVideos.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            childAspectRatio: 0.75,
            crossAxisSpacing: 4,
            mainAxisSpacing: 4,
          ),
          itemBuilder: (context, index) {
            Video video = recController.similarVideos[index];
            return GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CachedNetworkImage(
                    imageUrl: video.thumbnail,
                    fit: BoxFit.cover,
                  ),
                  Positioned(
                    bottom: 8,
                    left: 8,
                    child: Row(
                      children: [
                        const Icon(Icons.favorite,
                            color: Colors.white, size: 14),
                        const SizedBox(width: 4),
                        Text(
                          '${video.likes.length}',
                          style: const TextStyle(
                              color: Colors.white, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    bottom: 8,
                    right: 8,
                    child: Text(
                      video.username,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      }),
    );
  }
}
