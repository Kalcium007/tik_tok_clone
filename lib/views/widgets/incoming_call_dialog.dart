import 'package:flutter/material.dart';
import 'package:tiktok_tutorial/views/screens/call_screen.dart';

class IncomingCallDialog extends StatelessWidget {
  final String callId;
  final String callerName;
  final String callerPhoto;
  final bool isVideo;
  final VoidCallback onReject;

  const IncomingCallDialog({
    Key? key,
    required this.callId,
    required this.callerName,
    required this.callerPhoto,
    required this.isVideo,
    required this.onReject,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.grey[900],
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 40,
              backgroundImage: NetworkImage(callerPhoto),
            ),
            const SizedBox(height: 16),
            Text(
              callerName,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isVideo ? 'Incoming Video Call...' : 'Incoming Audio Call...',
              style: const TextStyle(color: Colors.white70, fontSize: 14),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                // Reject
                GestureDetector(
                  onTap: () {
                    onReject();
                    Navigator.of(context).pop();
                  },
                  child: const Column(
                    children: [
                      CircleAvatar(
                        radius: 30,
                        backgroundColor: Colors.red,
                        child:
                            Icon(Icons.call_end, color: Colors.white, size: 28),
                      ),
                      SizedBox(height: 8),
                      Text('Decline',
                          style:
                              TextStyle(color: Colors.white70, fontSize: 12)),
                    ],
                  ),
                ),
                // Accept
                GestureDetector(
                  onTap: () {
                    Navigator.of(context).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => CallScreen(
                          otherUid: '',
                          otherName: callerName,
                          otherProfilePhoto: callerPhoto,
                          isVideo: isVideo,
                          incomingCallId: callId,
                        ),
                      ),
                    );
                  },
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 30,
                        backgroundColor: Colors.green,
                        child: Icon(
                          isVideo ? Icons.videocam : Icons.call,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text('Accept',
                          style:
                              TextStyle(color: Colors.white70, fontSize: 12)),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
