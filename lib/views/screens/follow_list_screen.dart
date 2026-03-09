import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:tiktok_tutorial/constants.dart';
import 'package:tiktok_tutorial/views/screens/profile_screen.dart';

class FollowListScreen extends StatefulWidget {
  final String uid;
  final bool showFollowers; // true = followers, false = following

  const FollowListScreen({
    Key? key,
    required this.uid,
    required this.showFollowers,
  }) : super(key: key);

  @override
  State<FollowListScreen> createState() => _FollowListScreenState();
}

class _FollowListScreenState extends State<FollowListScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.showFollowers ? 0 : 1,
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.black12,
        title: const Text('Connections'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Followers'),
            Tab(text: 'Following'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildUserList('followers'),
          _buildUserList('following'),
        ],
      ),
    );
  }

  Widget _buildUserList(String type) {
    return FutureBuilder<QuerySnapshot>(
      future: firestore
          .collection('users')
          .doc(widget.uid)
          .collection(type)
          .get(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Center(
            child: Text(
              'No $type yet',
              style: const TextStyle(fontSize: 16, color: Colors.white54),
            ),
          );
        }

        final userIds = snapshot.data!.docs.map((doc) => doc.id).toList();

        return ListView.builder(
          itemCount: userIds.length,
          itemBuilder: (context, index) {
            return FutureBuilder<DocumentSnapshot>(
              future:
                  firestore.collection('users').doc(userIds[index]).get(),
              builder: (context, userSnap) {
                if (!userSnap.hasData || !userSnap.data!.exists) {
                  return const SizedBox.shrink();
                }
                final userData =
                    userSnap.data!.data() as Map<String, dynamic>;
                return ListTile(
                  leading: ClipOval(
                    child: CachedNetworkImage(
                      imageUrl: userData['profilePhoto'] ?? '',
                      width: 45,
                      height: 45,
                      fit: BoxFit.cover,
                      errorWidget: (_, __, ___) => const CircleAvatar(
                        child: Icon(Icons.person),
                      ),
                    ),
                  ),
                  title: Text(
                    userData['name'] ?? 'Unknown',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) =>
                            ProfileScreen(uid: userIds[index]),
                      ),
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }
}
