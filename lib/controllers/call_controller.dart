import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:get/get.dart' hide navigator;
import 'package:tiktok_tutorial/constants.dart';
import 'package:tiktok_tutorial/controllers/message_controller.dart';

class CallController extends GetxController {
  // Observable state
  final RxString callStatus = 'idle'.obs;
  final RxBool isMuted = false.obs;
  final RxBool isSpeakerOn = false.obs;
  final RxBool isVideoEnabled = true.obs;
  final RxBool hasRemoteStream = false.obs;

  // WebRTC
  RTCPeerConnection? _pc;
  MediaStream? _localStream;
  MediaStream? _remoteStream;
  final RTCVideoRenderer localRenderer = RTCVideoRenderer();
  final RTCVideoRenderer remoteRenderer = RTCVideoRenderer();

  // Call state
  String? _callId;
  String? _otherUid;
  bool _isVideo = false;
  bool _isCaller = false;
  DateTime? _connectedAt;
  bool _callLogged = false;
  bool _disposed = false;
  bool _remoteDescSet = false;
  final List<RTCIceCandidate> _pendingIce = [];
  final List<StreamSubscription> _subs = [];

  void _log(String msg) => debugPrint('[Call] $msg');

  Map<String, dynamic> get _iceConfig => {
        'iceServers': [
          {'urls': 'stun:stun.l.google.com:19302'},
          {'urls': 'stun:stun1.l.google.com:19302'},
          {
            'urls': 'turn:global.relay.metered.ca:80',
            'username': '13b70e158983bbd403f105fc',
            'credential': 'tALVmJzKg5ht216Q',
          },
          {
            'urls': 'turn:global.relay.metered.ca:80?transport=tcp',
            'username': '13b70e158983bbd403f105fc',
            'credential': 'tALVmJzKg5ht216Q',
          },
          {
            'urls': 'turn:global.relay.metered.ca:443',
            'username': '13b70e158983bbd403f105fc',
            'credential': 'tALVmJzKg5ht216Q',
          },
          {
            'urls': 'turns:global.relay.metered.ca:443?transport=tcp',
            'username': '13b70e158983bbd403f105fc',
            'credential': 'tALVmJzKg5ht216Q',
          },
        ],
      };

  // ─── Lifecycle ───

  Future<void> initRenderers() async {
    _disposed = false;
    await localRenderer.initialize();
    await remoteRenderer.initialize();
    _log('Renderers ready');
  }

  Future<void> disposeRenderers() async {
    _disposed = true;
    await _cleanup();
    localRenderer.dispose();
    remoteRenderer.dispose();
    _log('Renderers disposed');
  }

  // ─── Start outgoing call ───

  Future<void> startCall({
    required String calleeUid,
    required String calleeName,
    required bool isVideo,
  }) async {
    _isCaller = true;
    _otherUid = calleeUid;
    _isVideo = isVideo;
    _connectedAt = null;
    _callLogged = false;
    callStatus.value = 'calling';

    await _getLocalMedia(isVideo);
    await _createPeerConnection();
    _addLocalTracks();
    _listenRemoteStream();

    // Save call to Firestore
    String callId = firestore.collection('calls').doc().id;
    _callId = callId;
    _remoteDescSet = false;
    _pendingIce.clear();

    // Set ICE callback BEFORE creating offer to avoid losing candidates
    _pc!.onIceCandidate = (c) {
      _log('ICE candidate: ${c.candidate}');
      firestore
          .collection('calls')
          .doc(callId)
          .collection('callerCandidates')
          .add(c.toMap());
    };

    _listenConnectionState();

    // Create offer (ICE gathering starts after setLocalDescription)
    var offer = await _pc!.createOffer({
      'offerToReceiveAudio': true,
      'offerToReceiveVideo': isVideo,
    });
    await _pc!.setLocalDescription(offer);
    _log('Offer created');

    await firestore.collection('calls').doc(callId).set({
      'callerId': authController.user.uid,
      'calleeId': calleeUid,
      'calleeName': calleeName,
      'isVideo': isVideo,
      'status': 'ringing',
      'createdAt': FieldValue.serverTimestamp(),
      'offer': {'sdp': offer.sdp, 'type': offer.type},
    });
    _log('Call doc: $callId');

    // Wait for answer
    _subs.add(
      firestore.collection('calls').doc(callId).snapshots().listen((snap) {
        if (_disposed || !snap.exists) return;
        var data = snap.data()!;

        // Set remote description when answer arrives
        if (data['answer'] != null && !_remoteDescSet && _pc != null) {
          _log('Got answer');
          var ans = RTCSessionDescription(
            data['answer']['sdp'],
            data['answer']['type'],
          );
          _pc!.setRemoteDescription(ans).then((_) {
            _remoteDescSet = true;
            _flushPendingIce();
          });
        }

        if (data['status'] == 'rejected' || data['status'] == 'ended') {
          endCall();
        }
      }),
    );

    // Listen for callee ICE candidates
    _subs.add(
      firestore
          .collection('calls')
          .doc(callId)
          .collection('calleeCandidates')
          .snapshots()
          .listen((snap) {
        if (_disposed) return;
        for (var change in snap.docChanges) {
          if (change.type == DocumentChangeType.added) {
            _addRemoteIce(change.doc.data()!);
          }
        }
      }),
    );
  }

  // ─── Answer incoming call ───

  Future<void> answerCall({
    required String callId,
    required bool isVideo,
  }) async {
    _isCaller = false;
    _callId = callId;
    _isVideo = isVideo;
    _connectedAt = DateTime.now();
    _callLogged = false;
    _remoteDescSet = false;
    _pendingIce.clear();
    callStatus.value = 'connected';

    var callDoc = await firestore.collection('calls').doc(callId).get();
    var callData = callDoc.data()!;
    _otherUid = callData['callerId'];

    _log('Answering: $callId');

    await _getLocalMedia(isVideo);
    await _createPeerConnection();
    _addLocalTracks();
    _listenRemoteStream();

    // Set ICE callback BEFORE setting descriptions to avoid losing candidates
    _pc!.onIceCandidate = (c) {
      _log('ICE candidate (ans): ${c.candidate}');
      firestore
          .collection('calls')
          .doc(callId)
          .collection('calleeCandidates')
          .add(c.toMap());
    };

    _listenConnectionState();

    // Set remote desc (the offer)
    var offer = RTCSessionDescription(
      callData['offer']['sdp'],
      callData['offer']['type'],
    );
    await _pc!.setRemoteDescription(offer);
    _remoteDescSet = true;
    _flushPendingIce();
    _log('Offer set as remote desc');

    // Create and send answer (ICE gathering starts after setLocalDescription)
    var answer = await _pc!.createAnswer({
      'offerToReceiveAudio': true,
      'offerToReceiveVideo': isVideo,
    });
    await _pc!.setLocalDescription(answer);
    _log('Answer created');

    await firestore.collection('calls').doc(callId).update({
      'answer': {'sdp': answer.sdp, 'type': answer.type},
      'status': 'connected',
    });
    _log('Answer saved');

    // Listen for caller ICE candidates
    _subs.add(
      firestore
          .collection('calls')
          .doc(callId)
          .collection('callerCandidates')
          .snapshots()
          .listen((snap) {
        if (_disposed) return;
        for (var change in snap.docChanges) {
          if (change.type == DocumentChangeType.added) {
            _addRemoteIce(change.doc.data()!);
          }
        }
      }),
    );
  }

  // ─── Reject / End ───

  Future<void> rejectCall(String callId) async {
    await firestore.collection('calls').doc(callId).update({
      'status': 'rejected',
    });
  }

  Future<void> endCall() async {
    if (callStatus.value == 'ended') return; // prevent double-end
    callStatus.value = 'ended';

    if (_callId != null) {
      await firestore
          .collection('calls')
          .doc(_callId)
          .update({'status': 'ended'})
          .catchError((_) {});
    }

    // Log call (caller only, once)
    if (!_callLogged && _isCaller && _otherUid != null) {
      _callLogged = true;
      int dur = _connectedAt != null
          ? DateTime.now().difference(_connectedAt!).inSeconds
          : 0;
      try {
        var mc = Get.find<MessageController>();
        await mc.sendCallLog(
          otherUid: _otherUid!,
          isVideo: _isVideo,
          durationSeconds: dur,
        );
      } catch (e) {
        _log('Call log error: $e');
      }
    }

    await _cleanup();
  }

  // ─── Controls ───

  void toggleMute() {
    isMuted.value = !isMuted.value;
    _localStream?.getAudioTracks().forEach((t) {
      t.enabled = !isMuted.value;
    });
  }

  void toggleSpeaker() {
    isSpeakerOn.value = !isSpeakerOn.value;
    _localStream?.getAudioTracks().forEach((t) {
      t.enableSpeakerphone(isSpeakerOn.value);
    });
  }

  void toggleVideo() {
    isVideoEnabled.value = !isVideoEnabled.value;
    _localStream?.getVideoTracks().forEach((t) {
      t.enabled = isVideoEnabled.value;
    });
  }

  void switchCamera() {
    _localStream?.getVideoTracks().forEach((t) {
      Helper.switchCamera(t);
    });
  }

  // ─── Private helpers ───

  Future<void> _getLocalMedia(bool isVideo) async {
    _localStream = await navigator.mediaDevices.getUserMedia({
      'audio': true,
      'video': isVideo
          ? {'facingMode': 'user', 'width': 640, 'height': 480}
          : false,
    });
    localRenderer.srcObject = _localStream;
    isVideoEnabled.value = isVideo;
    _log('Local media: audio=${_localStream!.getAudioTracks().length} video=${_localStream!.getVideoTracks().length}');
  }

  Future<void> _createPeerConnection() async {
    var config = _iceConfig;
    _log('ICE config: ${(config['iceServers'] as List).length} servers');
    _pc = await createPeerConnection(config);
    _log('PeerConnection created');
  }

  void _addLocalTracks() {
    for (var track in _localStream!.getTracks()) {
      _pc!.addTrack(track, _localStream!);
    }
  }

  void _listenRemoteStream() {
    _pc!.onTrack = (RTCTrackEvent event) {
      _log('onTrack: ${event.streams.length} streams');
      if (event.streams.isNotEmpty && !_disposed) {
        _remoteStream = event.streams[0];
        remoteRenderer.srcObject = _remoteStream;
        hasRemoteStream.value = true;
      }
    };

    _pc!.onAddStream = (MediaStream stream) {
      _log('onAddStream: ${stream.getTracks().length} tracks');
      if (!_disposed) {
        _remoteStream = stream;
        remoteRenderer.srcObject = stream;
        hasRemoteStream.value = true;
      }
    };
  }

  void _listenConnectionState() {
    _pc!.onIceConnectionState = (RTCIceConnectionState state) {
      _log('ICE state: $state');
      if (_disposed) return;
      if (state == RTCIceConnectionState.RTCIceConnectionStateConnected ||
          state == RTCIceConnectionState.RTCIceConnectionStateCompleted) {
        callStatus.value = 'connected';
        _connectedAt ??= DateTime.now();
      } else if (state ==
          RTCIceConnectionState.RTCIceConnectionStateFailed) {
        _log('ICE FAILED');
        endCall();
      }
    };

    _pc!.onConnectionState = (RTCPeerConnectionState state) {
      _log('PC state: $state');
      if (_disposed) return;
      if (state == RTCPeerConnectionState.RTCPeerConnectionStateConnected) {
        callStatus.value = 'connected';
        _connectedAt ??= DateTime.now();
      } else if (state ==
              RTCPeerConnectionState.RTCPeerConnectionStateFailed ||
          state ==
              RTCPeerConnectionState.RTCPeerConnectionStateDisconnected) {
        endCall();
      }
    };
  }

  void _addRemoteIce(Map<String, dynamic> data) {
    var candidate = RTCIceCandidate(
      data['candidate'],
      data['sdpMid'],
      data['sdpMLineIndex'],
    );
    if (_remoteDescSet) {
      _pc?.addCandidate(candidate);
    } else {
      _pendingIce.add(candidate);
    }
  }

  void _flushPendingIce() {
    _log('Flushing ${_pendingIce.length} buffered ICE candidates');
    for (var c in _pendingIce) {
      _pc?.addCandidate(c);
    }
    _pendingIce.clear();
  }

  Future<void> _cleanup() async {
    for (var s in _subs) {
      s.cancel();
    }
    _subs.clear();

    _localStream?.getTracks().forEach((t) => t.stop());
    _localStream?.dispose();
    _localStream = null;

    _remoteStream?.dispose();
    _remoteStream = null;

    await _pc?.close();
    _pc = null;

    _callId = null;
    _otherUid = null;
    _isCaller = false;
    _connectedAt = null;
    _remoteDescSet = false;
    _pendingIce.clear();
    hasRemoteStream.value = false;
  }
}
