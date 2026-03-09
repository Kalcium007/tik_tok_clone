import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:tiktok_tutorial/controllers/recommendation_controller.dart';
import 'package:tiktok_tutorial/views/screens/profile_screen.dart';

class SuggestedUsersScreen extends StatelessWidget {
  SuggestedUsersScreen({Key? key}) : super(key: key);

  final RecommendationController recController =
      Get.find<RecommendationController>();

  @override
  Widget build(BuildContext context) {
    recController.loadSuggestedUsers();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.black12,
        title: const Text(
          'Suggested For You',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ),
      body: Obx(() {
        if (recController.suggestedUsers.isEmpty) {
          return const Center(
            child: Text(
              'No suggestions yet',
              style: TextStyle(
                fontSize: 20,
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          );
        }
        return ListView.builder(
          itemCount: recController.suggestedUsers.length,
          itemBuilder: (context, index) {
            final user = recController.suggestedUsers[index];
            return ListTile(
              leading: CircleAvatar(
                backgroundImage: NetworkImage(user['profilePhoto']),
              ),
              title: Text(
                user['name'],
                style: const TextStyle(
                  fontSize: 18,
                  color: Colors.white,
                ),
              ),
              subtitle: Text(
                '${user['mutualCount']} mutual connections',
                style: const TextStyle(color: Colors.grey),
              ),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => ProfileScreen(uid: user['uid']),
                ),
              ),
            );
          },
        );
      }),
    );
  }
}
