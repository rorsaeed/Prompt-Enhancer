import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/models.dart';
import '../services/api_client.dart';

// ---------------------------------------------------------------------------
// API client singleton
// ---------------------------------------------------------------------------
final apiClientProvider = Provider<ApiClient>((ref) => ApiClient());

// ---------------------------------------------------------------------------
// Server status — refreshed on demand + periodic polling
// ---------------------------------------------------------------------------
final serverStatusProvider =
    AsyncNotifierProvider<ServerStatusNotifier, ServerStatus>(
      ServerStatusNotifier.new,
    );

class ServerStatusNotifier extends AsyncNotifier<ServerStatus> {
  Timer? _timer;

  @override
  Future<ServerStatus> build() async {
    // Poll every 5 seconds
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => refresh());
    ref.onDispose(() => _timer?.cancel());
    return ref.read(apiClientProvider).getStatus();
  }

  Future<void> refresh() async {
    state = AsyncData(await ref.read(apiClientProvider).getStatus());
  }
}

// ---------------------------------------------------------------------------
// Available models & modes — fetched once
// ---------------------------------------------------------------------------
final modelsProvider = FutureProvider<List<EnhancerModel>>((ref) async {
  try {
    return await ref.read(apiClientProvider).getModels();
  } catch (_) {
    // Fallback when backend is not running
    return const [
      EnhancerModel(
        no: 1,
        label: 'Florence2 + LLaMA 3.2  (mode 1)',
        backends: ['quanto_int8'],
      ),
      EnhancerModel(
        no: 2,
        label: 'Florence2 + LLaMA JoyCaption  (mode 2)',
        backends: ['quanto_int8'],
      ),
      EnhancerModel(
        no: 3,
        label: 'Qwen3.5-4B Abliterated  (mode 3)',
        backends: ['quanto_int8', 'gguf'],
      ),
      EnhancerModel(
        no: 4,
        label: 'Qwen3.5-9B Abliterated  (mode 4)',
        backends: ['quanto_int8', 'gguf'],
      ),
    ];
  }
});

final modesProvider = FutureProvider<List<EnhancementMode>>((ref) async {
  try {
    return await ref.read(apiClientProvider).getModes();
  } catch (_) {
    // Fallback when backend is not running
    return const [
      EnhancementMode(
        key: 'T2V',
        label: 'T2V — Text → Video prompt',
        needsImage: false,
        needsVideo: false,
        videoPrompt: true,
        textPrompt: false,
      ),
      EnhancementMode(
        key: 'T2I',
        label: 'T2I — Text → Image prompt',
        needsImage: false,
        needsVideo: false,
        videoPrompt: false,
        textPrompt: false,
      ),
      EnhancementMode(
        key: 'T2T',
        label: 'T2T — Text → Speech/script',
        needsImage: false,
        needsVideo: false,
        videoPrompt: false,
        textPrompt: true,
      ),
      EnhancementMode(
        key: 'IT2V',
        label: 'IT2V — Image + Text → Video',
        needsImage: true,
        needsVideo: false,
        videoPrompt: true,
        textPrompt: false,
      ),
      EnhancementMode(
        key: 'IT2I',
        label: 'IT2I — Image + Text → Image',
        needsImage: true,
        needsVideo: false,
        videoPrompt: false,
        textPrompt: false,
      ),
      EnhancementMode(
        key: 'I2V',
        label: 'I2V — Image only → Video',
        needsImage: true,
        needsVideo: false,
        videoPrompt: true,
        textPrompt: false,
      ),
      EnhancementMode(
        key: 'I2I',
        label: 'I2I — Image only → Image',
        needsImage: true,
        needsVideo: false,
        videoPrompt: false,
        textPrompt: false,
      ),
      EnhancementMode(
        key: 'VT2V',
        label: 'VT2V — Video + Text → Video',
        needsImage: false,
        needsVideo: true,
        videoPrompt: true,
        textPrompt: false,
      ),
      EnhancementMode(
        key: 'VT2I',
        label: 'VT2I — Video + Text → Image',
        needsImage: false,
        needsVideo: true,
        videoPrompt: false,
        textPrompt: false,
      ),
      EnhancementMode(
        key: 'V2V',
        label: 'V2V — Video only → Video',
        needsImage: false,
        needsVideo: true,
        videoPrompt: true,
        textPrompt: false,
      ),
      EnhancementMode(
        key: 'V2I',
        label: 'V2I — Video only → Image',
        needsImage: false,
        needsVideo: true,
        videoPrompt: false,
        textPrompt: false,
      ),
    ];
  }
});

// ---------------------------------------------------------------------------
// Selection state
// ---------------------------------------------------------------------------
final selectedModelNoProvider = StateProvider<int>((ref) => 3);
final selectedBackendProvider = StateProvider<String>((ref) => 'gguf');
final selectedModeIndexProvider = StateProvider<int>((ref) => 0);

/// Whether the backend selector should be visible (Qwen3.5 models only).
final backendVisibleProvider = Provider<bool>((ref) {
  return ref.watch(selectedModelNoProvider) >= 3;
});

/// The currently selected EnhancementMode object.
final selectedModeProvider = Provider<EnhancementMode?>((ref) {
  final modes = ref.watch(modesProvider).valueOrNull;
  final idx = ref.watch(selectedModeIndexProvider);
  if (modes == null || idx >= modes.length) return null;
  return modes[idx];
});

/// Whether image upload should be visible.
final imageVisibleProvider = Provider<bool>((ref) {
  final mode = ref.watch(selectedModeProvider);
  if (mode == null) return true;
  return !mode.needsVideo; // show image upload when not a video mode
});

/// Whether video upload should be visible.
final videoVisibleProvider = Provider<bool>((ref) {
  final mode = ref.watch(selectedModeProvider);
  if (mode == null) return false;
  return mode.needsVideo;
});

// ---------------------------------------------------------------------------
// Generation parameters
// ---------------------------------------------------------------------------
final paramsProvider = StateNotifierProvider<ParamsNotifier, GenerationParams>(
  (ref) => ParamsNotifier(),
);

class ParamsNotifier extends StateNotifier<GenerationParams> {
  ParamsNotifier() : super(const GenerationParams());

  void setThinking(bool v) => state = state.copyWith(thinking: v);
  void setMaxTokens(int v) => state = state.copyWith(maxTokens: v);
  void setTemperature(double v) => state = state.copyWith(temperature: v);
  void setTopP(double v) => state = state.copyWith(topP: v);
  void setSeed(int v) => state = state.copyWith(seed: v);
  void setCustomSystemPrompt(String v) =>
      state = state.copyWith(customSystemPrompt: v);
}

// ---------------------------------------------------------------------------
// Chat history
// ---------------------------------------------------------------------------
final chatHistoryProvider =
    StateNotifierProvider<ChatHistoryNotifier, List<ChatMessage>>(
      (ref) => ChatHistoryNotifier(),
    );

class ChatHistoryNotifier extends StateNotifier<List<ChatMessage>> {
  ChatHistoryNotifier() : super([]);

  void add(ChatMessage msg) => state = [...state, msg];

  void addPair(String userContent, String assistantContent) {
    final now = DateTime.now();
    state = [
      ...state,
      ChatMessage(role: 'user', content: userContent, timestamp: now),
      ChatMessage(role: 'assistant', content: assistantContent, timestamp: now),
    ];
  }

  void clear() => state = [];
}

// ---------------------------------------------------------------------------
// Media selection (file paths)
// ---------------------------------------------------------------------------
final selectedImagePathProvider = StateProvider<String?>((ref) => null);
final selectedVideoPathProvider = StateProvider<String?>((ref) => null);

// ---------------------------------------------------------------------------
// Loading progress (during model load)
// ---------------------------------------------------------------------------
final loadingProvider = StateNotifierProvider<LoadingNotifier, LoadingState>(
  (ref) => LoadingNotifier(),
);

class LoadingState {
  final bool isLoading;
  final List<String> logLines;
  final String currentStatus;

  const LoadingState({
    this.isLoading = false,
    this.logLines = const [],
    this.currentStatus = '',
  });
}

class LoadingNotifier extends StateNotifier<LoadingState> {
  LoadingNotifier() : super(const LoadingState());

  void start() => state = const LoadingState(isLoading: true);

  void addLine(String line) {
    final lines = [...state.logLines, line];
    final trimmed = lines.length > 50
        ? lines.sublist(lines.length - 50)
        : lines;
    state = LoadingState(
      isLoading: true,
      logLines: trimmed,
      currentStatus: line,
    );
  }

  void finish(String finalStatus) {
    state = LoadingState(
      isLoading: false,
      logLines: [...state.logLines, finalStatus],
      currentStatus: finalStatus,
    );
  }

  void reset() => state = const LoadingState();
}

// ---------------------------------------------------------------------------
// Enhancement in-progress flag
// ---------------------------------------------------------------------------
final enhancingProvider = StateProvider<bool>((ref) => false);

// ---------------------------------------------------------------------------
// Auto-unload model after each enhance response
// ---------------------------------------------------------------------------
final autoUnloadProvider = StateProvider<bool>((ref) => false);
