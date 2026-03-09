import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:tiktok_tutorial/constants.dart';
import 'package:tiktok_tutorial/controllers/call_controller.dart';
import 'package:tiktok_tutorial/controllers/message_controller.dart';
import 'package:tiktok_tutorial/views/screens/call_screen.dart';
import 'package:tiktok_tutorial/views/widgets/incoming_call_dialog.dart';
import 'package:timeago/timeago.dart' as tago;

class ChatScreen extends StatefulWidget {
  final String chatId;
  final String otherUid;
  final String otherName;
  final String otherProfilePhoto;

  const ChatScreen({
    Key? key,
    required this.chatId,
    required this.otherUid,
    required this.otherName,
    required this.otherProfilePhoto,
  }) : super(key: key);

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final MessageController messageController = Get.put(MessageController());
  bool _incomingDialogShown = false;

  @override
  void initState() {
    super.initState();
    _listenForIncomingCalls();
  }

  void _listenForIncomingCalls() {
    String myUid = authController.user.uid;
    // Query only by calleeId to avoid needing a Firestore composite index.
    // Filter status client-side instead.
    firestore
        .collection('calls')
        .where('calleeId', isEqualTo: myUid)
        .snapshots()
        .listen((snapshot) {
      if (!mounted || _incomingDialogShown) return;
      for (var doc in snapshot.docs) {
        var data = doc.data();
        if (data['status'] != 'ringing') continue;
        // Only show for calls created in the last 30 seconds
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
    // Look up caller name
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

  void _startCall(bool isVideo) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => CallScreen(
          otherUid: widget.otherUid,
          otherName: widget.otherName,
          otherProfilePhoto: widget.otherProfilePhoto,
          isVideo: isVideo,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    messageController.updateChatId(widget.chatId);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.black12,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Row(
          children: [
            CircleAvatar(
              backgroundImage: CachedNetworkImageProvider(widget.otherProfilePhoto),
              radius: 16,
            ),
            const SizedBox(width: 10),
            Text(
              widget.otherName,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.white,
                fontSize: 18,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.call, color: Colors.white),
            onPressed: () => _startCall(false),
          ),
          IconButton(
            icon: const Icon(Icons.videocam, color: Colors.white),
            onPressed: () => _startCall(true),
          ),
        ],
      ),
      body: SizedBox(
        width: size.width,
        height: size.height,
        child: Column(
          children: [
            Expanded(
              child: Obx(() {
                return ListView.builder(
                  itemCount: messageController.messages.length,
                  itemBuilder: (context, index) {
                    final message = messageController.messages[index];
                    bool isMe =
                        message.senderId == authController.user.uid;

                    // Call log message — centered with icon
                    if (message.type == 'call') {
                      bool isVideo = message.isVideoCall ?? false;
                      return Center(
                        child: Container(
                          margin: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 10),
                          decoration: BoxDecoration(
                            color: Colors.grey[900],
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.grey[700]!),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isVideo ? Icons.videocam : Icons.call,
                                color: (message.callDurationSeconds ?? 0) > 0
                                    ? Colors.green
                                    : Colors.red,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                message.text,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Colors.white70,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                tago.format(message.timestamp.toDate()),
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    // Regular text message
                    return Align(
                      alignment: isMe
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 4),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: isMe ? Colors.red[400] : Colors.grey[800],
                          borderRadius: BorderRadius.circular(16),
                        ),
                        constraints: BoxConstraints(
                          maxWidth: size.width * 0.7,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              message.text,
                              style: const TextStyle(
                                fontSize: 16,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              tago.format(message.timestamp.toDate()),
                              style: const TextStyle(
                                fontSize: 10,
                                color: Colors.white70,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              }),
            ),
            const Divider(height: 1),
            Container(
              color: Colors.black,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _messageController,
                      style: const TextStyle(
                        fontSize: 16,
                        color: Colors.white,
                      ),
                      decoration: const InputDecoration(
                        hintText: 'Send a message...',
                        hintStyle: TextStyle(color: Colors.grey),
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () {
                      if (_messageController.text.trim().isNotEmpty) {
                        messageController.sendMessage(
                          widget.otherUid,
                          _messageController.text,
                        );
                        _messageController.clear();
                      }
                    },
                    icon: Icon(
                      Icons.send,
                      color: Colors.red[400],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
