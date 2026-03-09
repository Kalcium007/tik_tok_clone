import 'package:cloud_firestore/cloud_firestore.dart';

class Message {
  String senderId;
  String text;
  final timestamp;
  String id;
  String type; // 'text', 'call'
  bool? isVideoCall;
  int? callDurationSeconds;

  Message({
    required this.senderId,
    required this.text,
    required this.timestamp,
    required this.id,
    this.type = 'text',
    this.isVideoCall,
    this.callDurationSeconds,
  });

  Map<String, dynamic> toJson() => {
        'senderId': senderId,
        'text': text,
        'timestamp': timestamp,
        'id': id,
        'type': type,
        if (isVideoCall != null) 'isVideoCall': isVideoCall,
        if (callDurationSeconds != null) 'callDurationSeconds': callDurationSeconds,
      };

  static Message fromSnap(DocumentSnapshot snap) {
    var snapshot = snap.data() as Map<String, dynamic>;
    return Message(
      senderId: snapshot['senderId'],
      text: snapshot['text'],
      timestamp: snapshot['timestamp'],
      id: snapshot['id'],
      type: snapshot['type'] ?? 'text',
      isVideoCall: snapshot['isVideoCall'],
      callDurationSeconds: snapshot['callDurationSeconds'],
    );
  }
}
