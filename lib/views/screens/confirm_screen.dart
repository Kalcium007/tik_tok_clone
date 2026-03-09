import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:tiktok_tutorial/controllers/recommendation_controller.dart';
import 'package:tiktok_tutorial/controllers/upload_video_controller.dart';
import 'package:tiktok_tutorial/views/widgets/text_input_field.dart';
import 'package:video_player/video_player.dart';

class ConfirmScreen extends StatefulWidget {
  final File videoFile;
  final String videoPath;
  const ConfirmScreen({
    Key? key,
    required this.videoFile,
    required this.videoPath,
  }) : super(key: key);

  @override
  State<ConfirmScreen> createState() => _ConfirmScreenState();
}

class _ConfirmScreenState extends State<ConfirmScreen> {
  late VideoPlayerController controller;
  TextEditingController _songController = TextEditingController();
  TextEditingController _captionController = TextEditingController();
  bool _isUploading = false;

  UploadVideoController uploadVideoController =
      Get.put(UploadVideoController());
  RecommendationController recController =
      Get.put(RecommendationController());

  @override
  void initState() {
    super.initState();
    setState(() {
      controller = VideoPlayerController.file(widget.videoFile);
    });
    controller.initialize();
    controller.play();
    controller.setVolume(1);
    controller.setLooping(true);

    // Listen to caption changes for real-time hashtag suggestions
    _captionController.addListener(_onCaptionChanged);
  }

  DateTime _lastCaptionUpdate = DateTime.now();

  void _onCaptionChanged() {
    // Debounce: only trigger after user stops typing for 500ms
    _lastCaptionUpdate = DateTime.now();
    Future.delayed(const Duration(milliseconds: 500), () {
      if (DateTime.now().difference(_lastCaptionUpdate).inMilliseconds >= 450) {
        recController.suggestHashtagsFromCaption(_captionController.text);
      }
    });
  }

  @override
  void dispose() {
    _captionController.removeListener(_onCaptionChanged);
    super.dispose();
    controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(
              height: 30,
            ),
            SizedBox(
              width: MediaQuery.of(context).size.width,
              height: MediaQuery.of(context).size.height / 1.5,
              child: VideoPlayer(controller),
            ),
            const SizedBox(
              height: 30,
            ),
            SingleChildScrollView(
              scrollDirection: Axis.vertical,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 10),
                    width: MediaQuery.of(context).size.width - 20,
                    child: TextInputField(
                      controller: _songController,
                      labelText: 'Song Name',
                      icon: Icons.music_note,
                    ),
                  ),
                  const SizedBox(
                    height: 10,
                  ),
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 10),
                    width: MediaQuery.of(context).size.width - 20,
                    child: TextInputField(
                      controller: _captionController,
                      labelText: 'Caption',
                      icon: Icons.closed_caption,
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Real-time hashtag suggestions based on caption
                  Obx(() {
                    if (recController.captionBasedHashtags.isEmpty) {
                      return const SizedBox.shrink();
                    }
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Suggested hashtags:',
                            style: TextStyle(
                                color: Colors.white70, fontSize: 12),
                          ),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: recController.captionBasedHashtags
                                .map((tag) {
                              return GestureDetector(
                                onTap: () {
                                  _captionController.text += ' $tag';
                                  _captionController.selection =
                                      TextSelection.fromPosition(
                                    TextPosition(
                                        offset:
                                            _captionController.text.length),
                                  );
                                },
                                child: Chip(
                                  label: Text(tag,
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 12)),
                                  backgroundColor: Colors.deepPurple,
                                  visualDensity: VisualDensity.compact,
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    );
                  }),
                  const SizedBox(height: 10),
                  ElevatedButton.icon(
                    onPressed: () async {
                      await recController.generateCaptionSuggestions();
                      if (recController.suggestedCaption.value.isNotEmpty) {
                        _captionController.text =
                            recController.suggestedCaption.value;
                      }
                    },
                    icon:
                        const Icon(Icons.auto_awesome, color: Colors.white),
                    label: const Text(
                      'Generate Caption',
                      style: TextStyle(color: Colors.white),
                    ),
                    style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red[400]),
                  ),
                  const SizedBox(height: 10),
                  Obx(() {
                    if (recController.suggestedHashtags.isEmpty) {
                      return const SizedBox.shrink();
                    }
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children:
                            recController.suggestedHashtags.map((tag) {
                          return GestureDetector(
                            onTap: () {
                              _captionController.text += ' $tag';
                            },
                            child: Chip(
                              label: Text(tag,
                                  style:
                                      const TextStyle(color: Colors.white)),
                              backgroundColor: Colors.red[400],
                            ),
                          );
                        }).toList(),
                      ),
                    );
                  }),
                  const SizedBox(height: 10),
                  ElevatedButton(
                      onPressed: _isUploading
                          ? null
                          : () async {
                              setState(() => _isUploading = true);
                              await uploadVideoController.uploadVideo(
                                  _songController.text,
                                  _captionController.text,
                                  widget.videoPath);
                              if (mounted) {
                                setState(() => _isUploading = false);
                              }
                            },
                      child: _isUploading
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Share!',
                              style: TextStyle(
                                fontSize: 20,
                                color: Colors.white,
                              ),
                            ))
                ],
              ),
            )
          ],
        ),
      ),
    );
  }
}
