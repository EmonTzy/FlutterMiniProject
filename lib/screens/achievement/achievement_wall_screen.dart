import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../models/achievement.dart';
import '../../services/isar_service.dart';
import '../../services/achievement_storage_service.dart';

class AchievementWallScreen extends StatefulWidget {
  final String uid;

  const AchievementWallScreen({super.key, required this.uid});

  @override
  State<AchievementWallScreen> createState() => _AchievementWallScreenState();
}

class _AchievementWallScreenState extends State<AchievementWallScreen> {
  final _isarService = IsarService();
  final _storageService = AchievementStorageService();
  final _imagePicker = ImagePicker();
  
  bool _isProcessing = false;

  Future<void> _takePhoto() async {
    final status = await Permission.camera.request();
    if (!status.isGranted) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Camera permission is required'),
            backgroundColor: Colors.redAccent,
            action: SnackBarAction(
              label: 'Settings',
              textColor: Colors.white,
              onPressed: openAppSettings,
            ),
          ),
        );
      }
      return;
    }

    final xFile = await _imagePicker.pickImage(
      source: ImageSource.camera,
      imageQuality: 85,
      maxWidth: 1080,
    );
    if (xFile == null) return;
    await _saveLocalPhoto(File(xFile.path));
  }

  Future<void> _pickFromGallery() async {
    final xFile = await _imagePicker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      maxWidth: 1080,
    );
    if (xFile == null) return;
    await _saveLocalPhoto(File(xFile.path));
  }

  Future<void> _saveLocalPhoto(File originalFile) async {
    setState(() => _isProcessing = true);
    try {
      // 1. Copy to the app's document directory, getting just the filename
      final filename = await _storageService.saveImage(originalFile);

      // 2. Hash UID to map to Int profileId as specified by Isar constraints
      final profileId = _isarService.fastHash(widget.uid);

      // 3. Create the Isar model
      final achievement = Achievement()
        ..profileId = profileId
        ..title = 'My Lucky Pull' // Can be enhanced later to add custom text
        ..imageFilename = filename
        ..timestamp = DateTime.now();

      // 4. Save to local Isar database
      await _isarService.saveAchievement(achievement);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('🎉 Photo added to Achievement Wall locally!'),
            backgroundColor: Color(0xFF7C3AED),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save photo: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _showPhotoOptions() async {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF12102A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text('Add to Achievement Wall',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600)),
              const SizedBox(height: 16),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF7C3AED).withOpacity(0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.camera_alt_outlined,
                      color: Color(0xFFA78BFA)),
                ),
                title: const Text('Take Photo',
                    style: TextStyle(color: Colors.white, fontSize: 14)),
                subtitle: Text('Capture your gacha moment',
                    style: TextStyle(
                        color: Colors.white.withOpacity(0.4), fontSize: 12)),
                onTap: () {
                  Navigator.pop(ctx);
                  _takePhoto();
                },
              ),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF4F46E5).withOpacity(0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.photo_library_outlined,
                      color: Color(0xFF818CF8)),
                ),
                title: const Text('Choose from Gallery',
                    style: TextStyle(color: Colors.white, fontSize: 14)),
                subtitle: Text('Pick an existing screenshot',
                    style: TextStyle(
                        color: Colors.white.withOpacity(0.4), fontSize: 12)),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickFromGallery();
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  void _viewPhoto(Achievement achievement) {
    Navigator.push(
      context,
      PageRouteBuilder(
        opaque: false,
        barrierColor: Colors.black.withOpacity(0.9),
        pageBuilder: (context, animation, secondaryAnimation) {
          return Scaffold(
            backgroundColor: Colors.transparent,
            extendBodyBehindAppBar: true,
            appBar: AppBar(
              backgroundColor: Colors.transparent,
              elevation: 0,
              iconTheme: const IconThemeData(color: Colors.white),
            ),
            body: Center(
              child: InteractiveViewer(
                clipBehavior: Clip.none,
                minScale: 1.0,
                maxScale: 4.0,
                child: Hero(
                  tag: 'photo_${achievement.id}',
                  child: FutureBuilder<File>(
                    future: _storageService.getImagePath(achievement.imageFilename),
                    builder: (context, fileSnap) {
                      if (fileSnap.hasData) {
                        return Image.file(fileSnap.data!, fit: BoxFit.contain);
                      }
                      return const Center(
                        child: CircularProgressIndicator(color: Color(0xFF7C3AED)),
                      );
                    },
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _deletePhoto(Achievement achievement) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A1035),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Photo',
            style: TextStyle(color: Colors.white)),
        content: const Text('Remove this photo from your Achievement Wall?',
            style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel',
                style: TextStyle(color: Color(0xFFA78BFA))),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete',
                style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
    
    if (ok == true) {
      // Delete locally from file system
      await _storageService.deleteImage(achievement.imageFilename);
      // Delete from Isar
      await _isarService.deleteAchievement(achievement.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isProcessing ? null : _showPhotoOptions,
        backgroundColor: const Color(0xFF7C3AED),
        foregroundColor: Colors.white,
        icon: _isProcessing
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                    color: Colors.white, strokeWidth: 2),
              )
            : const Icon(Icons.add_a_photo_outlined),
        label: Text(_isProcessing ? 'Saving...' : 'Add Photo',
            style: const TextStyle(fontWeight: FontWeight.w600)),
      ),
      body: StreamBuilder<List<Achievement>>(
        // Listen to the Isar DB stream live!
        stream: _isarService.listenToAchievements(widget.uid),
        builder: (context, snap) {
          final achievements = snap.data ?? [];

          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '🏆 Achievement Wall',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Saved privately on your device',
                        style: TextStyle(
                            color: Colors.white.withOpacity(0.4),
                            fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ),
              if (achievements.isEmpty)
                SliverFillRemaining(
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.05),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.photo_camera_outlined,
                              size: 36, color: Colors.white24),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'No local achievements',
                          style: TextStyle(
                              color: Colors.white38,
                              fontSize: 16,
                              fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Save a photo of your latest drop!',
                          style: TextStyle(
                              color: Colors.white.withOpacity(0.25),
                              fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                  sliver: SliverGrid(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final achievement = achievements[index];

                        return GestureDetector(
                          onTap: () => _viewPhoto(achievement),
                          onLongPress: () => _deletePhoto(achievement),
                          child: Hero(
                            tag: 'photo_${achievement.id}',
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  // Fetch the actual File by querying the UI-only Storage Service
                                  FutureBuilder<File>(
                                    future: _storageService.getImagePath(achievement.imageFilename),
                                    builder: (context, fileSnap) {
                                      if (fileSnap.hasData) {
                                        return Image.file(
                                          fileSnap.data!,
                                          fit: BoxFit.cover,
                                          errorBuilder: (ctx, err, _) {
                                            return LayoutBuilder(
                                              builder: (ctx, constraints) {
                                                return Container(
                                                  color: Colors.white.withOpacity(0.05),
                                                  child: Column(
                                                    mainAxisAlignment: MainAxisAlignment.center,
                                                    children: [
                                                      const Icon(Icons.broken_image, color: Colors.white54, size: 30),
                                                      const SizedBox(height: 8),
                                                      Text(
                                                        'Missing image file',
                                                        style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 10),
                                                      ),
                                                    ]
                                                  ),
                                                );
                                              }
                                            );
                                          },
                                        );
                                      }
                                      return Container(
                                        color: Colors.white.withOpacity(0.05),
                                        child: const Center(
                                          child: CircularProgressIndicator(
                                            color: Color(0xFF7C3AED),
                                            strokeWidth: 2,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                  // Subtle gradient overlay
                                  Positioned(
                                    bottom: 0,
                                    left: 0,
                                    right: 0,
                                    child: Container(
                                      height: 40,
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.bottomCenter,
                                          end: Alignment.topCenter,
                                          colors: [
                                            Colors.black.withOpacity(0.5),
                                            Colors.transparent,
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                      childCount: achievements.length,
                    ),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      childAspectRatio: 1.0,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
