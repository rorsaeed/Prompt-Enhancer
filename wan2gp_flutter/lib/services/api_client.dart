import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';

import '../models/models.dart';

/// HTTP client for the Wan2GP Python FastAPI backend.
class ApiClient {
  final Dio _dio;
  final String baseUrl;

  ApiClient({this.baseUrl = 'http://127.0.0.1:7860'})
    : _dio = Dio(
        BaseOptions(
          baseUrl: baseUrl,
          connectTimeout: const Duration(seconds: 5),
          receiveTimeout: const Duration(minutes: 10),
        ),
      );

  // ------- Status -------

  Future<ServerStatus> getStatus() async {
    try {
      final res = await _dio.get('/api/status');
      return ServerStatus.fromJson(res.data);
    } on DioException {
      return ServerStatus.disconnected;
    }
  }

  // ------- Models -------

  Future<List<EnhancerModel>> getModels() async {
    final res = await _dio.get('/api/models');
    return (res.data as List)
        .map((e) => EnhancerModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  // ------- Modes -------

  Future<List<EnhancementMode>> getModes() async {
    final res = await _dio.get('/api/modes');
    return (res.data as List)
        .map((e) => EnhancementMode.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  // ------- Load model (SSE stream) -------

  Stream<String> loadModel(int modelNo, String backend) async* {
    final res = await _dio.post<ResponseBody>(
      '/api/load',
      data: {'model_no': modelNo, 'backend': backend},
      options: Options(
        responseType: ResponseType.stream,
        headers: {'Accept': 'text/event-stream'},
      ),
    );

    final stream = res.data!.stream;
    String buffer = '';

    await for (final chunk in stream) {
      buffer += utf8.decode(chunk);
      // Parse SSE lines
      while (buffer.contains('\n\n')) {
        final idx = buffer.indexOf('\n\n');
        final block = buffer.substring(0, idx);
        buffer = buffer.substring(idx + 2);

        for (final line in block.split('\n')) {
          if (line.startsWith('data: ')) {
            final payload = line.substring(6);
            try {
              final json = jsonDecode(payload) as Map<String, dynamic>;
              yield json['status'] as String;
            } catch (_) {
              yield payload;
            }
          }
        }
      }
    }
  }

  // ------- Unload model -------

  Future<String> unloadModel() async {
    final res = await _dio.post('/api/unload');
    return res.data['status'] as String;
  }

  // ------- Enhance prompt -------

  Future<EnhanceResponse> enhance({
    required String prompt,
    required String mode,
    required GenerationParams params,
    String? imagePath,
    String? videoPath,
  }) async {
    final formMap = <String, dynamic>{
      'prompt': prompt,
      'mode': mode,
      'thinking': params.thinking.toString(),
      'max_tokens': params.maxTokens.toString(),
      'temperature': params.temperature.toString(),
      'top_p': params.topP.toString(),
      'seed': params.seed.toString(),
      'custom_system_prompt': params.customSystemPrompt,
    };

    if (imagePath != null) {
      formMap['image'] = await MultipartFile.fromFile(imagePath);
    }
    if (videoPath != null) {
      formMap['video'] = await MultipartFile.fromFile(videoPath);
    }

    final formData = FormData.fromMap(formMap);
    final res = await _dio.post('/api/enhance', data: formData);
    return EnhanceResponse.fromJson(res.data);
  }

  // ------- Connectivity check -------

  Future<bool> isConnected() async {
    try {
      await _dio.get(
        '/api/status',
        options: Options(receiveTimeout: const Duration(seconds: 2)),
      );
      return true;
    } catch (_) {
      return false;
    }
  }
}
