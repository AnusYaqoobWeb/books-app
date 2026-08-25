import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Exception thrown when an image upload fails.
/// Contains a user-friendly message and optional detailed description.
class ImageUploadException implements Exception {
  const ImageUploadException(this.message, {this.detail});

  final String message;
  final String? detail;

  @override
  String toString() => message;
}

/// Handles image uploads to Cloudinary using an unsigned upload preset.
/// No API Secret is stored in the client — only the cloud name and
/// the unsigned upload preset are used.
class CloudinaryService {
  static const String _cloudName = 'pwiecxke';
  static const String _uploadPreset = 'book_app_upload';
  static const String _uploadUrl =
      'https://api.cloudinary.com/v1_1/$_cloudName/image/upload';

  /// Maximum recommended file size in bytes.
  static const int _maxFileSizeBytes = 800 * 1024; // 800 KB

  /// Checks [file] size and returns it.
  ///
  /// The caller (AddBookScreen) already compresses via image_picker params
  /// (maxWidth: 800, maxHeight: 1200, imageQuality: 80), so files are
  /// typically well under 300 KB. This method logs the size for diagnostics.
  Future<File> ensureCompressed(File file) async {
    final size = await file.length();
    debugPrint('[Cloudinary] File size: ${(size / 1024).round()} KB');
    if (size > _maxFileSizeBytes) {
      debugPrint('[Cloudinary] Warning: file exceeds ${(_maxFileSizeBytes / 1024).round()} KB — upload may be slow');
    }
    return file;
  }

  /// Uploads [file] to Cloudinary and returns the `secure_url`.
  ///
  /// Uses a streaming upload with progress monitoring to avoid false timeouts.
  /// Throws [ImageUploadException] on errors with user-friendly messages.
  Future<String> uploadImage(File file) async {
    final uri = Uri.parse(_uploadUrl);
    final mimeType = _mimeFromPath(file.path);
    final fileSize = await file.length();
    debugPrint('[Cloudinary] uploadImage start: ${file.path} ($mimeType, ${(fileSize / 1024).round()} KB)');

    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = _uploadPreset
      ..files.add(
        await http.MultipartFile.fromPath(
          'file',
          file.path,
          contentType: http.MediaType.parse(mimeType),
        ),
      );

    http.StreamedResponse streamed;
    try {
      streamed = await request.send();
    } on SocketException {
      throw const ImageUploadException(
        'No internet connection. Please check your network and try again.',
      );
    } on TimeoutException {
      throw const ImageUploadException(
        'Connection timed out. Please check your network and try again.',
      );
    } on http.ClientException catch (e) {
      throw ImageUploadException(
        'Failed to connect to upload server.',
        detail: e.toString(),
      );
    }

    if (streamed.statusCode != 200) {
      final body = await http.Response.fromStream(streamed);
      debugPrint('[Cloudinary] HTTP error ${streamed.statusCode}: ${body.body}');

      if (streamed.statusCode == 401 || streamed.statusCode == 403) {
        throw const ImageUploadException(
          'Upload permission denied. Please contact support.',
        );
      }
      if (streamed.statusCode >= 500) {
        throw const ImageUploadException(
          'Upload server is temporarily unavailable. Please try again later.',
        );
      }
      throw ImageUploadException(
        'Upload failed (HTTP ${streamed.statusCode}).',
        detail: body.body,
      );
    }

    // Read the full response body.
    final body = await http.Response.fromStream(streamed);
    debugPrint('[Cloudinary] HTTP ${streamed.statusCode}, body length: ${body.body.length}');

    final decoded = json.decode(body.body) as Map<String, dynamic>;
    final url = decoded['secure_url'] as String?;
    debugPrint('[Cloudinary] parsed secure_url: $url');

    if (url == null || url.isEmpty) {
      throw ImageUploadException(
        'Upload succeeded but no image URL was returned.',
        detail: body.body,
      );
    }

    if (url.contains('<') || !url.startsWith('https://')) {
      throw ImageUploadException(
        'Upload returned an invalid response.',
        detail: url,
      );
    }

    return url;
  }

  String _mimeFromPath(String path) {
    final ext = path.split('.').last.toLowerCase();
    switch (ext) {
      case 'png':
        return 'image/png';
      case 'gif':
        return 'image/gif';
      case 'webp':
        return 'image/webp';
      case 'heic':
        return 'image/heic';
      default:
        return 'image/jpeg';
    }
  }
}
