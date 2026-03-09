import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloudinary_public/cloudinary_public.dart';
import 'package:flutter/material.dart';
import 'package:tiktok_tutorial/controllers/auth_controller.dart';
import 'package:tiktok_tutorial/views/screens/add_video_screen.dart';
import 'package:tiktok_tutorial/views/screens/messages_screen.dart';
import 'package:tiktok_tutorial/views/screens/profile_screen.dart';
import 'package:tiktok_tutorial/views/screens/search_screen.dart';
import 'package:tiktok_tutorial/views/screens/video_screen.dart';

List pages(String uid) => [
  VideoScreen(),
  SearchScreen(),
  const AddVideoScreen(),
  MessagesScreen(),
  ProfileScreen(uid: uid),
];

// COLORS
const backgroundColor = Colors.black;
var buttonColor = Colors.red[400];
const borderColor = Colors.grey;

// FIREBASE
var firebaseAuth = FirebaseAuth.instance;
var firestore = FirebaseFirestore.instance;

// CLOUDINARY - Replace with your Cloudinary cloud name and unsigned upload preset
var cloudinary = CloudinaryPublic('dnu3sao3g', 'tik_tok', cache: false);

// CONTROLLER
var authController = AuthController.instance;
