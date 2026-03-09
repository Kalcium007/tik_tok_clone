import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloudinary_public/cloudinary_public.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:tiktok_tutorial/constants.dart';
import 'package:tiktok_tutorial/models/video.dart';
import 'package:video_compress/video_compress.dart';

class UploadVideoController extends GetxController {
  Future<String> _compressVideo(String videoPath) async {
    final info = await VideoCompress.compressVideo(
      videoPath,
      quality: VideoQuality.MediumQuality,
      deleteOrigin: false,
      includeAudio: true,
    );
    if (info != null && info.file != null) {
      return info.file!.path;
    }
    return videoPath; // fallback to original if compression fails
  }

  Future<String> _uploadVideoToStorage(String id, String videoPath) async {
    // Compress first for faster upload
    String compressedPath = await _compressVideo(videoPath);
    CloudinaryResponse response = await cloudinary.uploadFile(
      CloudinaryFile.fromFile(
        compressedPath,
        resourceType: CloudinaryResourceType.Video,
        folder: 'videos',
      ),
    );
    return response.secureUrl;
  }

  _getThumbnail(String videoPath) async {
    final thumbnail = await VideoCompress.getFileThumbnail(videoPath);
    return thumbnail;
  }

  Future<String> _uploadImageToStorage(String id, String videoPath) async {
    final thumbnail = await _getThumbnail(videoPath);
    CloudinaryResponse response = await cloudinary.uploadFile(
      CloudinaryFile.fromFile(
        thumbnail.path,
        resourceType: CloudinaryResourceType.Image,
        folder: 'thumbnails',
      ),
    );
    return response.secureUrl;
  }

  List<String> _extractHashtags(String caption) {
    final RegExp hashtagRegex = RegExp(r'#(\w+)');
    return hashtagRegex
        .allMatches(caption)
        .map((m) => m.group(1)!.toLowerCase())
        .toList();
  }

  /// Deletes a video document and its comments subcollection from Firestore.
  Future<void> deleteVideo(String videoId) async {
    try {
      // Delete comments subcollection
      var comments = await firestore
          .collection('videos')
          .doc(videoId)
          .collection('comments')
          .get();
      for (var doc in comments.docs) {
        await doc.reference.delete();
      }
      // Delete the video document
      await firestore.collection('videos').doc(videoId).delete();
      Get.snackbar('Deleted', 'Video has been removed.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFFD32F2F),
          colorText: const Color(0xFFFFFFFF));
    } catch (e) {
      Get.snackbar('Error', e.toString());
    }
  }

  // upload video
  uploadVideo(String songName, String caption, String videoPath) async {
    try {
      String uid = firebaseAuth.currentUser!.uid;
      DocumentSnapshot userDoc =
          await firestore.collection('users').doc(uid).get();
      // Use Firestore auto-generated unique ID
      String videoId = firestore.collection('videos').doc().id;
      String videoUrl = await _uploadVideoToStorage(videoId, videoPath);
      String thumbnail = await _uploadImageToStorage(videoId, videoPath);

      Video video = Video(
        username: (userDoc.data()! as Map<String, dynamic>)['name'],
        uid: uid,
        id: videoId,
        likes: [],
        commentCount: 0,
        shareCount: 0,
        songName: songName,
        caption: caption,
        videoUrl: videoUrl,
        profilePhoto: (userDoc.data()! as Map<String, dynamic>)['profilePhoto'],
        thumbnail: thumbnail,
        createdAt: DateTime.now(),
        hashtags: _extractHashtags(caption),
        viewCount: 0,
      );

      await firestore.collection('videos').doc(videoId).set(
            video.toJson(),
          );
      Get.back();
    } catch (e) {
      Get.snackbar(
        'Error Uploading Video',
        e.toString(),
      );
    }
  }
}
