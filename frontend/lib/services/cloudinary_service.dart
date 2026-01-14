import 'dart:io';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class CloudinaryService {
  // Cloudinary configuration
  // TODO: Replace these with your actual Cloudinary credentials
  // You can get these from your Cloudinary dashboard: https://cloudinary.com/console
  static const String _cloudName = 'dsmdeuxo6';

  // Upload Preset - Create one in Cloudinary Dashboard > Settings > Upload
  // Set it to "Unsigned" for client-side uploads (more secure)
  static const String _uploadPreset = 'XZXyhatj';

  // Cloudinary upload endpoint
  static String get _uploadUrl =>
      'https://api.cloudinary.com/v1_1/$_cloudName/upload';

  /// Upload profile picture to Cloudinary
  /// Returns the secure URL of the uploaded image
  Future<String> uploadProfile(File imageFile) async {
    try {
      if (kDebugMode) {
        print('Starting Cloudinary upload...');
      }

      // Create multipart request
      final request = http.MultipartRequest('POST', Uri.parse(_uploadUrl));

      // Add upload preset (for unsigned uploads - recommended for client-side)
      request.fields['upload_preset'] = _uploadPreset;

      // Add folder to organize images
      // Note: Based on your upload preset, it uses "asset_folder: profile"
      // You can use either 'folder' or 'asset_folder' depending on your preset configuration
      request.fields['folder'] = 'profile';

      // Note: Transformations cannot be passed in unsigned uploads
      // Configure transformations in your Cloudinary upload preset settings instead
      // Or apply transformations via URL when displaying the image

      // Add image file
      request.files.add(
        await http.MultipartFile.fromPath('file', imageFile.path),
      );

      // Send request
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        final secureUrl = responseData['secure_url'] as String?;

        if (secureUrl != null) {
          if (kDebugMode) {
            print('Image uploaded successfully: $secureUrl');
          }
          return secureUrl;
        } else {
          if (kDebugMode) {
            print('Upload response missing secure_url: ${response.body}');
          }
          return '';
        }
      } else {
        if (kDebugMode) {
          print(
            'Upload failed with status ${response.statusCode}: ${response.body}',
          );
        }
        return '';
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error uploading image to Cloudinary: $e');
      }
      return '';
    }
  }
}
