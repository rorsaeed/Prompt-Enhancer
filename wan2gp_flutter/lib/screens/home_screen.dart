import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/backend_launcher.dart';
import '../widgets/chat_history.dart';
import '../widgets/media_upload.dart';
import '../widgets/model_section.dart';
import '../widgets/parameters_section.dart';
import '../widgets/prompt_input.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final backend = ref.watch(backendLauncherProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Wan2GP Prompt Enhancer'),
        elevation: 1,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: backend.when(
              loading: () => const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: 8),
                  Text('Starting backend…', style: TextStyle(fontSize: 13)),
                ],
              ),
              data: (s) => Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: s.state == BackendState.running
                          ? Colors.green
                          : Colors.red,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(s.message, style: const TextStyle(fontSize: 13)),
                  if (s.state != BackendState.running) ...[
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: () =>
                          ref.read(backendLauncherProvider.notifier).restart(),
                      child: const Text('Retry'),
                    ),
                  ],
                ],
              ),
              error: (e, _) => Text(
                'Backend error: $e',
                style: const TextStyle(color: Colors.red, fontSize: 13),
              ),
            ),
          ),
        ],
      ),
      body: Row(
        children: [
          // ---- Left sidebar ----
          SizedBox(
            width: 320,
            child: Container(
              decoration: BoxDecoration(
                border: Border(
                  right: BorderSide(
                    color: Theme.of(context).colorScheme.outlineVariant,
                  ),
                ),
              ),
              child: const SingleChildScrollView(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ModelSection(),
                    SizedBox(height: 16),
                    Divider(),
                    SizedBox(height: 8),
                    ParametersSection(),
                  ],
                ),
              ),
            ),
          ),

          // ---- Main chat area ----
          Expanded(
            child: Column(
              children: [
                // Chat messages
                const Expanded(child: ChatHistory()),

                // Media upload + prompt input at bottom
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(
                        color: Theme.of(context).colorScheme.outlineVariant,
                      ),
                    ),
                  ),
                  child: const Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      MediaUpload(),
                      SizedBox(height: 8),
                      PromptInput(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
