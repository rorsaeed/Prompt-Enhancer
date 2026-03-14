/// Data models for the Wan2GP Prompt Enhancer Flutter client.
library;

/// Available enhancer model configuration.
class EnhancerModel {
  final int no;
  final String label;
  final List<String> backends;

  const EnhancerModel({
    required this.no,
    required this.label,
    required this.backends,
  });

  factory EnhancerModel.fromJson(Map<String, dynamic> json) => EnhancerModel(
    no: json['no'] as int,
    label: json['label'] as String,
    backends: (json['backends'] as List).cast<String>(),
  );
}

/// Enhancement mode descriptor.
class EnhancementMode {
  final String key;
  final String label;
  final bool needsImage;
  final bool needsVideo;
  final bool videoPrompt;
  final bool textPrompt;

  const EnhancementMode({
    required this.key,
    required this.label,
    required this.needsImage,
    required this.needsVideo,
    required this.videoPrompt,
    required this.textPrompt,
  });

  factory EnhancementMode.fromJson(Map<String, dynamic> json) =>
      EnhancementMode(
        key: json['key'] as String,
        label: json['label'] as String,
        needsImage: json['needs_image'] as bool,
        needsVideo: json['needs_video'] as bool,
        videoPrompt: json['video_prompt'] as bool,
        textPrompt: json['text_prompt'] as bool,
      );
}

/// Current backend server status.
class ServerStatus {
  final bool loaded;
  final int modelNo;
  final String backend;
  final String modelLabel;

  const ServerStatus({
    required this.loaded,
    required this.modelNo,
    required this.backend,
    required this.modelLabel,
  });

  factory ServerStatus.fromJson(Map<String, dynamic> json) => ServerStatus(
    loaded: json['loaded'] as bool,
    modelNo: json['model_no'] as int,
    backend: json['backend'] as String,
    modelLabel: json['model_label'] as String,
  );

  static const disconnected = ServerStatus(
    loaded: false,
    modelNo: 0,
    backend: '',
    modelLabel: '',
  );
}

/// Response from the /api/enhance endpoint.
class EnhanceResponse {
  final String enhancedText;
  final String error;

  const EnhanceResponse({required this.enhancedText, required this.error});

  factory EnhanceResponse.fromJson(Map<String, dynamic> json) =>
      EnhanceResponse(
        enhancedText: json['enhanced_text'] as String? ?? '',
        error: json['error'] as String? ?? '',
      );

  bool get hasError => error.isNotEmpty;
}

/// Single chat message in the enhancement history.
class ChatMessage {
  final String role; // 'user' or 'assistant'
  final String content;
  final DateTime timestamp;

  const ChatMessage({
    required this.role,
    required this.content,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
    'role': role,
    'content': content,
    'timestamp': timestamp.toIso8601String(),
  };

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
    role: json['role'] as String,
    content: json['content'] as String,
    timestamp: DateTime.parse(json['timestamp'] as String),
  );
}

/// Grouped generation parameters.
class GenerationParams {
  final bool thinking;
  final int maxTokens;
  final double temperature;
  final double topP;
  final int seed;
  final String customSystemPrompt;

  const GenerationParams({
    this.thinking = false,
    this.maxTokens = 512,
    this.temperature = 0.6,
    this.topP = 0.9,
    this.seed = -1,
    this.customSystemPrompt = '',
  });

  GenerationParams copyWith({
    bool? thinking,
    int? maxTokens,
    double? temperature,
    double? topP,
    int? seed,
    String? customSystemPrompt,
  }) => GenerationParams(
    thinking: thinking ?? this.thinking,
    maxTokens: maxTokens ?? this.maxTokens,
    temperature: temperature ?? this.temperature,
    topP: topP ?? this.topP,
    seed: seed ?? this.seed,
    customSystemPrompt: customSystemPrompt ?? this.customSystemPrompt,
  );
}
