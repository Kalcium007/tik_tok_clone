import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:get/get.dart' hide navigator;
import 'package:tiktok_tutorial/controllers/call_controller.dart';

class CallScreen extends StatefulWidget {
  final String otherUid;
  final String otherName;
  final String otherProfilePhoto;
  final bool isVideo;
  final String? incomingCallId; // non-null = incoming call

  const CallScreen({
    Key? key,
    required this.otherUid,
    required this.otherName,
    required this.otherProfilePhoto,
    required this.isVideo,
    this.incomingCallId,
  }) : super(key: key);

  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen> {
  late CallController callController;
  bool _popping = false;

  @override
  void initState() {
    super.initState();
    callController = Get.put(CallController());
    _init();
  }

  Future<void> _init() async {
    await callController.initRenderers();

    if (widget.incomingCallId != null) {
      // Answer incoming call
      await callController.answerCall(
        callId: widget.incomingCallId!,
        isVideo: widget.isVideo,
      );
    } else {
      // Start outgoing call
      await callController.startCall(
        calleeUid: widget.otherUid,
        calleeName: widget.otherName,
        isVideo: widget.isVideo,
      );
    }
  }

  @override
  void dispose() {
    callController.disposeRenderers();
    Get.delete<CallController>();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Obx(() {
        final status = callController.callStatus.value;
        final isVideo = callController.isVideoEnabled.value;
        // Access hasRemoteStream to trigger rebuild when remote stream arrives
        final hasRemote = callController.hasRemoteStream.value;

        if (status == 'ended' && !_popping) {
          _popping = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) Navigator.of(context).pop();
          });
        }

        return Stack(
          children: [
            // Remote video (always in tree to keep renderer bound)
            if (isVideo)
              Positioned.fill(
                child: RTCVideoView(
                  callController.remoteRenderer,
                  objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                ),
              ),

            // Loading overlay while waiting for remote stream
            if (isVideo && !hasRemote)
              const Center(
                child: CircularProgressIndicator(color: Colors.white),
              ),

            if (!isVideo)
              Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircleAvatar(
                      radius: 60,
                      backgroundImage: NetworkImage(widget.otherProfilePhoto),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      widget.otherName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _statusText(status),
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),

            // Local video (picture-in-picture)
            if (isVideo)
              Positioned(
                top: 60,
                right: 16,
                width: 120,
                height: 160,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: RTCVideoView(
                    callController.localRenderer,
                    mirror: true,
                    objectFit:
                        RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                  ),
                ),
              ),

            // Status text for video calls
            if (isVideo && status != 'connected')
              Positioned(
                top: 100,
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _statusText(status),
                      style: const TextStyle(
                          color: Colors.white, fontSize: 16),
                    ),
                  ),
                ),
              ),

            // Call controls at bottom
            Positioned(
              bottom: 50,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  // Mute
                  _controlButton(
                    icon: callController.isMuted.value
                        ? Icons.mic_off
                        : Icons.mic,
                    label: callController.isMuted.value ? 'Unmute' : 'Mute',
                    color: callController.isMuted.value
                        ? Colors.red
                        : Colors.white24,
                    onTap: callController.toggleMute,
                  ),

                  // Speaker
                  _controlButton(
                    icon: callController.isSpeakerOn.value
                        ? Icons.volume_up
                        : Icons.volume_down,
                    label: 'Speaker',
                    color: callController.isSpeakerOn.value
                        ? Colors.blue
                        : Colors.white24,
                    onTap: callController.toggleSpeaker,
                  ),

                  // Video toggle (only if video call)
                  if (widget.isVideo)
                    _controlButton(
                      icon: isVideo ? Icons.videocam : Icons.videocam_off,
                      label: 'Video',
                      color: isVideo ? Colors.white24 : Colors.red,
                      onTap: callController.toggleVideo,
                    ),

                  // Switch camera (only if video enabled)
                  if (widget.isVideo && isVideo)
                    _controlButton(
                      icon: Icons.switch_camera,
                      label: 'Flip',
                      color: Colors.white24,
                      onTap: callController.switchCamera,
                    ),

                  // End call
                  _controlButton(
                    icon: Icons.call_end,
                    label: 'End',
                    color: Colors.red,
                    onTap: () async {
                      if (_popping) return;
                      _popping = true;
                      await callController.endCall();
                      if (mounted) Navigator.of(context).pop();
                    },
                  ),
                ],
              ),
            ),

            // Back button
            Positioned(
              top: 50,
              left: 10,
              child: IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () async {
                  if (_popping) return;
                  _popping = true;
                  await callController.endCall();
                  if (mounted) Navigator.of(context).pop();
                },
              ),
            ),
          ],
        );
      }),
    );
  }

  String _statusText(String status) {
    switch (status) {
      case 'calling':
        return 'Calling...';
      case 'ringing':
        return 'Ringing...';
      case 'connected':
        return 'Connected';
      case 'ended':
        return 'Call ended';
      default:
        return '';
    }
  }

  Widget _controlButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: color,
            child: Icon(icon, color: Colors.white, size: 26),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
