import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:tiktok_tutorial/constants.dart';
import 'package:tiktok_tutorial/controllers/call_controller.dart';
import 'package:tiktok_tutorial/views/widgets/custom_icon.dart';
import 'package:tiktok_tutorial/views/widgets/incoming_call_dialog.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int pageIdx = 0;
  bool _incomingDialogShown = false;
  StreamSubscription? _callSubscription;

  @override
  void initState() {
    super.initState();
    _listenForIncomingCalls();
  }

  @override
  void dispose() {
    _callSubscription?.cancel();
    super.dispose();
  }

  void _listenForIncomingCalls() {
    String myUid = authController.user.uid;
    // Query only by calleeId to avoid needing a Firestore composite index.
    // Filter status client-side instead.
    _callSubscription = firestore
        .collection('calls')
        .where('calleeId', isEqualTo: myUid)
        .snapshots()
        .listen((snapshot) {
      if (!mounted || _incomingDialogShown) return;
      for (var doc in snapshot.docs) {
        var data = doc.data();
        if (data['status'] != 'ringing') continue;
        var created = data['createdAt'] as Timestamp?;
        if (created != null &&
            DateTime.now().difference(created.toDate()).inSeconds > 30) {
          continue;
        }
        _incomingDialogShown = true;
        _showIncomingCallDialog(doc.id, data);
        break;
      }
    }, onError: (e) {
      debugPrint('[Call] Incoming call listener error: $e');
    });
  }

  void _showIncomingCallDialog(String callId, Map<String, dynamic> data) {
    firestore
        .collection('users')
        .doc(data['callerId'])
        .get()
        .then((userDoc) {
      if (!mounted) return;
      var userData = userDoc.data() ?? {};
      String callerName = userData['name'] ?? 'Unknown';
      String callerPhoto = userData['profilePhoto'] ?? '';

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => IncomingCallDialog(
          callId: callId,
          callerName: callerName,
          callerPhoto: callerPhoto,
          isVideo: data['isVideo'] ?? false,
          onReject: () {
            CallController temp = Get.put(CallController());
            temp.rejectCall(callId);
            Get.delete<CallController>();
            _incomingDialogShown = false;
          },
        ),
      ).then((_) => _incomingDialogShown = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: BottomNavigationBar(
        onTap: (idx) {
          setState(() {
            pageIdx = idx;
          });
        },
        type: BottomNavigationBarType.fixed,
        backgroundColor: backgroundColor,
        selectedItemColor: Colors.red,
        unselectedItemColor: Colors.white,
        currentIndex: pageIdx,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home, size: 30),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.search, size: 30),
            label: 'Search',
          ),
          BottomNavigationBarItem(
            icon: CustomIcon(),
            label: '',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.message, size: 30),
            label: 'Messages',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person, size: 30),
            label: 'Profile',
          ),
        ],
      ),
      body: pages(authController.user.uid)[pageIdx],
    );
  }
}
