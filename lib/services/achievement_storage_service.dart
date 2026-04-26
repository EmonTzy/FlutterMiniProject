import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

class AchievementStorageService {
  final _uuid = const Uuid();

  /// Takes a picked image file, copies it to the app's documents directory
  /// with a unique filename, and returns just the filename.
  Future<String> saveImage(File originalImage) async {
    // 1. Get the app's external or documents directory
    final appDir = await getApplicationDocumentsDirectory();

    // 2. Generate a unique filename using UUID and preserve original extension
    final extension = p.extension(originalImage.path); // e.g. '.jpg'
    final ext = extension.isNotEmpty ? extension : '.jpg';
    final filename = 'achievement_${_uuid.v4()}$ext';

    // 3. Construct the full destination path
    final destinationPath = p.join(appDir.path, filename);

    // 4. Copy the original file to the new destination
    await originalImage.copy(destinationPath);

    // 5. Return ONLY the filename (Architectural Constraint)
    return filename;
  }

  /// Takes a stored filename, gets the current getApplicationDocumentsDirectory(),
  /// joins them together, and returns the full [File] object for UI rendering.
  Future<File> getImagePath(String filename) async {
    final appDir = await getApplicationDocumentsDirectory();
    final fullPath = p.join(appDir.path, filename);
    return File(fullPath);
  }

  /// Optional: Deletes the file from local storage
  Future<void> deleteImage(String filename) async {
    try {
      final file = await getImagePath(filename);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // Ignore if file doesn't exist
    }
  }
}
