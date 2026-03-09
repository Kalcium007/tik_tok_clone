import 'package:cloud_firestore/cloud_firestore.dart';

class Chat {
  String id;
  List participants;
  String lastMessage;
  final lastMessageTimestamp;
  String lastMessageSenderId;
  Map<String, dynamic> user1;
  Map<String, dynamic> user2;

  Chat({
    required this.id,
    required this.participants,
    required this.lastMessage,
    required this.lastMessageTimestamp,
    required this.lastMessageSenderId,
    required this.user1,
    required this.user2,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'participants': participants,
        'lastMessage': lastMessage,
        'lastMessageTimestamp': lastMessageTimestamp,
        'lastMessageSenderId': lastMessageSenderId,
        'user1': user1,
        'user2': user2,
      };

  static Chat fromSnap(DocumentSnapshot snap) {
    var snapshot = snap.data() as Map<String, dynamic>;
    return Chat(
      id: snapshot['id'],
      participants: snapshot['participants'],
      lastMessage: snapshot['lastMessage'],
      lastMessageTimestamp: snapshot['lastMessageTimestamp'],
      lastMessageSenderId: snapshot['lastMessageSenderId'],
      user1: snapshot['user1'],
      user2: snapshot['user2'],
    );
  }

  Map<String, dynamic> getOtherUser(String currentUid) {
    return user1['uid'] == currentUid ? user2 : user1;
  }
}
