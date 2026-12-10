import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class CloudinaryService {
  static const String _cloudName = 'dgzutb2nc';
  static const String _uploadPreset = 'homeasis_preset';

  static bool get isConfigured =>
      _cloudName != 'GANTI_CLOUD_NAME_KAMU' && _cloudName.isNotEmpty;

  static Future<String?> uploadKtpImage(File imageFile) async {
    if (!isConfigured) {
      debugPrint('[CloudinaryService] ⚠️  _cloudName belum diisi!');
      return null;
    }

    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/$_cloudName/image/upload',
    );

    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = _uploadPreset
      ..fields['folder'] = 'home_asis_ktp'
      ..files.add(await http.MultipartFile.fromPath('file', imageFile.path));

    try {
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final url = data['secure_url'] as String?;
        debugPrint('[CloudinaryService] ✅ Upload berhasil: $url');
        return url;
      } else {
        debugPrint(
          '[CloudinaryService] ❌ Upload gagal (HTTP ${response.statusCode}):\n${response.body}',
        );
        return null;
      }
    } on SocketException catch (e) {
      debugPrint('[CloudinaryService] ❌ Tidak ada koneksi internet: $e');
      return null;
    } catch (e) {
      debugPrint('[CloudinaryService] ❌ Error tidak terduga: $e');
      return null;
    }
  }
}
