import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/providers.dart';

class PromptInput extends ConsumerStatefulWidget {
  const PromptInput({super.key});

  @override
  ConsumerState<PromptInput> createState() => _PromptInputState();
}

class _PromptInputState extends ConsumerState<PromptInput> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _enhance() async {
    final mode = ref.read(selectedModeProvider);
    if (mode == null) return;

    final prompt = _controller.text;
    final imagePath = ref.read(selectedImagePathProvider);
    final videoPath = ref.read(selectedVideoPathProvider);

    // Validation
    if (prompt.trim().isEmpty && !mode.needsImage && !mode.needsVideo) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a prompt before enhancing.'),
        ),
      );
      return;
    }

    // ---- Auto-load the selected model if it is not already loaded ----
    final status = ref.read(serverStatusProvider).valueOrNull;
    final selectedNo = ref.read(selectedModelNoProvider);
    final selectedBackend = ref.read(selectedBackendProvider);
    final needsLoad =
        status == null ||
        !status.loaded ||
        status.modelNo != selectedNo ||
        status.backend != selectedBackend;

    if (needsLoad) {
      final loadNotifier = ref.read(loadingProvider.notifier);
      loadNotifier.start();
      try {
        await for (final msg
            in ref
                .read(apiClientProvider)
                .loadModel(selectedNo, selectedBackend)) {
          loadNotifier.addLine(msg);
        }
        loadNotifier.finish('Done');
      } catch (e) {
        loadNotifier.finish('Error: $e');
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Failed to load model: $e')));
        }
        return;
      }
      ref.read(serverStatusProvider.notifier).refresh();
    }

    // ---- Run enhancement ----
    ref.read(enhancingProvider.notifier).state = true;
    try {
      final api = ref.read(apiClientProvider);
      final params = ref.read(paramsProvider);
      final response = await api.enhance(
        prompt: prompt,
        mode: mode.label,
        params: params,
        imagePath: imagePath,
        videoPath: videoPath,
      );

      if (response.hasError) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(response.error)));
        }
        return;
      }

      // Build user message
      final modeKey = mode.key;
      final media = videoPath != null
          ? ' 🎥'
          : (imagePath != null ? ' 🖼' : '');
      final userContent = prompt.trim().isNotEmpty
          ? '**[$modeKey]**$media  ${prompt.trim()}'
          : '**[$modeKey]**$media';

      ref
          .read(chatHistoryProvider.notifier)
          .addPair(userContent, response.enhancedText);

      // Put enhanced text in the prompt box for further refinement
      _controller.text = response.enhancedText;

      // ---- Auto-unload if requested ----
      if (ref.read(autoUnloadProvider)) {
        try {
          await ref.read(apiClientProvider).unloadModel();
        } catch (_) {}
        ref.read(loadingProvider.notifier).reset();
        ref.read(serverStatusProvider.notifier).refresh();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      ref.read(enhancingProvider.notifier).state = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final enhancing = ref.watch(enhancingProvider);
    final loading = ref.watch(loadingProvider);
    final isBackendConnected = ref.watch(serverStatusProvider).hasValue;
    final busy = enhancing || loading.isLoading;

    return Column(
      children: [
        // Text field with Enter-to-submit
        KeyboardListener(
          focusNode: FocusNode(),
          onKeyEvent: (event) {
            if (event is KeyDownEvent &&
                event.logicalKey == LogicalKeyboardKey.enter &&
                !HardwareKeyboard.instance.isShiftPressed &&
                !busy) {
              _enhance();
            }
          },
          child: TextField(
            controller: _controller,
            focusNode: _focusNode,
            maxLines: 3,
            enabled: !enhancing,
            decoration: const InputDecoration(
              labelText: 'Your prompt',
              hintText: 'Type your prompt here…',
              border: OutlineInputBorder(),
              contentPadding: EdgeInsets.all(12),
            ),
          ),
        ),
        const SizedBox(height: 8),

        // Action buttons
        Row(
          children: [
            Expanded(
              flex: 3,
              child: FilledButton.icon(
                onPressed: busy || !isBackendConnected ? null : _enhance,
                icon: busy
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.auto_awesome),
                label: Text(
                  loading.isLoading
                      ? 'Loading model…'
                      : (enhancing ? 'Enhancing…' : 'Enhance'),
                ),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: () => ref.read(chatHistoryProvider.notifier).clear(),
              icon: const Icon(Icons.delete_outline, size: 18),
              label: const Text('Clear chat'),
            ),
          ],
        ),
      ],
    );
  }
}
