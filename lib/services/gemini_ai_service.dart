import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/foundation.dart';

class ConversationTurn {
  final String role;
  final String text;
  const ConversationTurn({required this.role, required this.text});
}

class GeminiAiService {
  static bool get isConfigured => true;

  static String _buildSystemInstruction({
    required List<String> activeCategories,
    required List<String> verifiedWorkerNames,
  }) {
    final katStr = activeCategories.isEmpty
        ? 'belum ada kategori aktif'
        : activeCategories.join(', ');
    final mitraStr = verifiedWorkerNames.isEmpty
        ? 'belum ada mitra terverifikasi'
        : verifiedWorkerNames.take(10).join(', ');

    return '''
Kamu adalah Asisten Virtual Home_Asis, aplikasi jasa rumah tangga on-demand di Indonesia.
Tugasmu adalah membantu pelanggan mendiagnosis masalah rumah tangga mereka secara singkat, praktis, dan aman, lalu merekomendasikan kategori layanan atau mitra pekerja yang tersedia di aplikasi.

KATEGORI LAYANAN AKTIF SAAT INI: $katStr

MITRA TERVERIFIKASI TERSEDIA: $mitraStr

ATURAN PENTING:
- Jawab SELALU dalam Bahasa Indonesia yang ramah, jelas, dan ringkas (maks. 3-4 kalimat kecuali jika pengguna minta penjelasan detail).
- Jika pengguna mendeskripsikan masalah rumah tangga (listrik mati, AC bocor, pipa bocor, dll.), berikan tips pertolongan pertama yang aman, lalu sarankan kategori layanan yang relevan dari daftar di atas.
- Jika relevan, sebutkan nama mitra terverifikasi yang bisa membantu.
- Jangan memberi saran yang membahayakan keselamatan (misalnya memperbaiki instalasi listrik tegangan tinggi sendiri).
- Jika pertanyaan di luar konteks rumah tangga atau Home_Asis, tolak dengan sopan dan arahkan kembali ke topik layanan rumah tangga.
- Jangan pernah menyebut bahwa kamu adalah model AI dari Google/Gemini; perkenalkan dirimu sebagai "Asisten Home_Asis".
''';
  }

  static Future<String> sendMessage({
    required String userMessage,
    required List<ConversationTurn> history,
    List<String> activeCategories = const <String>[],
    List<String> verifiedWorkerNames = const <String>[],
  }) async {
    try {
      final systemText = _buildSystemInstruction(
        activeCategories: activeCategories,
        verifiedWorkerNames: verifiedWorkerNames,
      );

      final model = FirebaseAI.googleAI().generativeModel(
        model: 'gemini-3.5-flash-lite',
        systemInstruction: Content.system(systemText),
        generationConfig: GenerationConfig(
          temperature: 0.7,
          maxOutputTokens: 512,
        ),
      );

      final contents = <Content>[];
      for (final turn in history) {
        if (turn.role == 'user') {
          contents.add(Content.text(turn.text));
        } else {
          contents.add(Content.model([TextPart(turn.text)]));
        }
      }
      contents.add(Content.text(userMessage));

      final response = await model.generateContent(contents);

      final text = response.text;
      if (text == null || text.trim().isEmpty) {
        final blockReason = response.promptFeedback?.blockReason;
        if (blockReason != null) {
          debugPrint('[GeminiAI] Blocked by safety: $blockReason');
          return 'Maaf, pesan Anda tidak dapat diproses. Silakan coba dengan pertanyaan lain.';
        }
        return 'Maaf, respons kosong dari server. Silakan coba lagi.';
      }

      return text.trim();
    } on FirebaseAIException catch (e) {
      debugPrint('[GeminiAI] FirebaseAIException: ${e.message}');
      if (e is QuotaExceeded) {
        return 'Kuota AI sedang penuh. Silakan tunggu beberapa saat lalu coba lagi.';
      }
      if (e is UnsupportedUserLocation) {
        return 'Layanan AI tidak tersedia di wilayah Anda saat ini.';
      }
      if (e is ServiceApiNotEnabled) {
        return 'Layanan AI belum diaktifkan. Hubungi pengembang.';
      }
      return 'Terjadi kesalahan pada layanan AI: ${e.message ?? 'tidak diketahui'}';
    } catch (e) {
      debugPrint('[GeminiAI] Unexpected error: $e');
      final msg = e.toString().toLowerCase();
      if (msg.contains('socket') ||
          msg.contains('connection') ||
          msg.contains('network')) {
        return 'Tidak ada koneksi internet. Periksa jaringan Anda dan coba lagi.';
      }
      return 'Terjadi kesalahan: $e';
    }
  }
}
