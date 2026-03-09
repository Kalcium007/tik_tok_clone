import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:tiktok_tutorial/constants.dart';
import 'package:tiktok_tutorial/models/chat.dart';
import 'package:tiktok_tutorial/models/message.dart';

class MessageController extends GetxController {
  final Rx<List<Chat>> _chatList = Rx<List<Chat>>([]);
  List<Chat> get chatList => _chatList.value;

  final Rx<List<Message>> _messages = Rx<List<Message>>([]);
  List<Message> get messages => _messages.value;

  String _chatId = "";

  @override
  void onInit() {
    super.onInit();
    _loadChats();
  }

  String getChatId(String uid1, String uid2) {
    List<String> ids = [uid1, uid2];
    ids.sort();
    return ids.join('_');
  }

  _loadChats() {
    _chatList.bindStream(
      firestore
          .collection('chats')
          .where('participants', arrayContains: authController.user.uid)
          .orderBy('lastMessageTimestamp', descending: true)
          .snapshots()
          .map((QuerySnapshot query) {
        List<Chat> retVal = [];
        for (var element in query.docs) {
          retVal.add(Chat.fromSnap(element));
        }
        return retVal;
      }),
    );
  }

  updateChatId(String chatId) {
    _chatId = chatId;
    _getMessages();
  }

  _getMessages() {
    _messages.bindStream(
      firestore
          .collection('chats')
          .doc(_chatId)
          .collection('messages')
          .orderBy('timestamp', descending: false)
          .snapshots()
          .map((QuerySnapshot query) {
        List<Message> retVal = [];
        for (var element in query.docs) {
          retVal.add(Message.fromSnap(element));
        }
        return retVal;
      }),
    );
  }

  sendMessage(String otherUid, String messageText) async {
    try {
      if (messageText.trim().isEmpty) return;

      String currentUid = authController.user.uid;
      String chatId = getChatId(currentUid, otherUid);

      DocumentSnapshot chatDoc =
          await firestore.collection('chats').doc(chatId).get();

      if (!chatDoc.exists) {
        DocumentSnapshot currentUserDoc =
            await firestore.collection('users').doc(currentUid).get();
        DocumentSnapshot otherUserDoc =
            await firestore.collection('users').doc(otherUid).get();

        var currentUserData = currentUserDoc.data() as Map<String, dynamic>;
        var otherUserData = otherUserDoc.data() as Map<String, dynamic>;

        Chat chat = Chat(
          id: chatId,
          participants: [currentUid, otherUid],
          lastMessage: messageText.trim(),
          lastMessageTimestamp: DateTime.now(),
          lastMessageSenderId: currentUid,
          user1: {
            'uid': currentUserData['uid'],
            'name': currentUserData['name'],
            'profilePhoto': currentUserData['profilePhoto'],
          },
          user2: {
            'uid': otherUserData['uid'],
            'name': otherUserData['name'],
            'profilePhoto': otherUserData['profilePhoto'],
          },
        );

        await firestore.collection('chats').doc(chatId).set(chat.toJson());
      } else {
        await firestore.collection('chats').doc(chatId).update({
          'lastMessage': messageText.trim(),
          'lastMessageTimestamp': DateTime.now(),
          'lastMessageSenderId': currentUid,
        });
      }

      var allDocs = await firestore
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .get();
      int len = allDocs.docs.length;
      String messageId = 'Message $len';

      Message message = Message(
        senderId: currentUid,
        text: messageText.trim(),
        timestamp: DateTime.now(),
        id: messageId,
      );

      await firestore
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .doc(messageId)
          .set(message.toJson());
    } catch (e) {
      Get.snackbar(
        'Error Sending Message',
        e.toString(),
      );
    }
  }

  String startChat(String otherUid) {
    String currentUid = authController.user.uid;
    String chatId = getChatId(currentUid, otherUid);
    updateChatId(chatId);
    return chatId;
  }

  /// Insert a call log message into the chat between two users
  Future<void> sendCallLog({
    required String otherUid,
    required bool isVideo,
    required int durationSeconds,
  }) async {
    try {
      String currentUid = authController.user.uid;
      String chatId = getChatId(currentUid, otherUid);

      DocumentSnapshot chatDoc =
          await firestore.collection('chats').doc(chatId).get();

      String callText;
      if (durationSeconds == 0) {
        callText = isVideo ? 'Missed video call' : 'Missed voice call';
      } else {
        String duration = _formatDuration(durationSeconds);
        callText = isVideo ? 'Video call · $duration' : 'Voice call · $duration';
      }

      if (!chatDoc.exists) {
        DocumentSnapshot currentUserDoc =
            await firestore.collection('users').doc(currentUid).get();
        DocumentSnapshot otherUserDoc =
            await firestore.collection('users').doc(otherUid).get();

        var currentUserData = currentUserDoc.data() as Map<String, dynamic>;
        var otherUserData = otherUserDoc.data() as Map<String, dynamic>;

        Chat chat = Chat(
          id: chatId,
          participants: [currentUid, otherUid],
          lastMessage: callText,
          lastMessageTimestamp: DateTime.now(),
          lastMessageSenderId: currentUid,
          user1: {
            'uid': currentUserData['uid'],
            'name': currentUserData['name'],
            'profilePhoto': currentUserData['profilePhoto'],
          },
          user2: {
            'uid': otherUserData['uid'],
            'name': otherUserData['name'],
            'profilePhoto': otherUserData['profilePhoto'],
          },
        );

        await firestore.collection('chats').doc(chatId).set(chat.toJson());
      } else {
        await firestore.collection('chats').doc(chatId).update({
          'lastMessage': callText,
          'lastMessageTimestamp': DateTime.now(),
          'lastMessageSenderId': currentUid,
        });
      }

      var allDocs = await firestore
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .get();
      int len = allDocs.docs.length;
      String messageId = 'Message $len';

      Message message = Message(
        senderId: currentUid,
        text: callText,
        timestamp: DateTime.now(),
        id: messageId,
        type: 'call',
        isVideoCall: isVideo,
        callDurationSeconds: durationSeconds,
      );

      await firestore
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .doc(messageId)
          .set(message.toJson());
    } catch (e) {
      debugPrint('Error sending call log: $e');
    }
  }

  String _formatDuration(int seconds) {
    int min = seconds ~/ 60;
    int sec = seconds % 60;
    if (min == 0) return '${sec}s';
    return '${min}m ${sec}s';
  }
}
