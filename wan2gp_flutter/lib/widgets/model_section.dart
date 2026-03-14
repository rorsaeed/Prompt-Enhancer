import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/providers.dart';

class ModelSection extends ConsumerWidget {
  const ModelSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final models = ref.watch(modelsProvider).valueOrNull ?? [];
    final selectedNo = ref.watch(selectedModelNoProvider);
    final backendVisible = ref.watch(backendVisibleProvider);
    final selectedBackend = ref.watch(selectedBackendProvider);
    final loading = ref.watch(loadingProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Model', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),

        // Model dropdown
        DropdownButtonFormField<int>(
          initialValue: models.any((m) => m.no == selectedNo)
              ? selectedNo
              : null,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Enhancer model',
            border: OutlineInputBorder(),
            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          ),
          items: models
              .map(
                (m) => DropdownMenuItem(
                  value: m.no,
                  child: Text(m.label, overflow: TextOverflow.ellipsis),
                ),
              )
              .toList(),
          onChanged: loading.isLoading
              ? null
              : (v) {
                  if (v != null) {
                    ref.read(selectedModelNoProvider.notifier).state = v;
                  }
                },
        ),
        const SizedBox(height: 8),

        // Backend selector (Qwen3.5 only)
        if (backendVisible) ...[
          Text(
            'Quantization backend',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 4),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'quanto_int8', label: Text('quanto_int8')),
              ButtonSegment(value: 'gguf', label: Text('gguf')),
            ],
            selected: {selectedBackend},
            onSelectionChanged: loading.isLoading
                ? null
                : (v) => ref.read(selectedBackendProvider.notifier).state =
                      v.first,
          ),
          const SizedBox(height: 8),
        ],

        // Load / Unload buttons
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: loading.isLoading ? null : () => _loadModel(ref),
                icon: loading.isLoading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.download),
                label: const Text('Load Model'),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton(
              onPressed: loading.isLoading ? null : () => _unloadModel(ref),
              child: const Text('Unload'),
            ),
          ],
        ),
        const SizedBox(height: 4),

        // Auto-unload toggle
        SwitchListTile(
          title: const Text('Auto-unload after response'),
          dense: true,
          contentPadding: EdgeInsets.zero,
          value: ref.watch(autoUnloadProvider),
          onChanged: (v) => ref.read(autoUnloadProvider.notifier).state = v,
        ),

        // Status line
        _StatusLine(),
        const SizedBox(height: 4),

        // Download log (expandable, shown during/after loading)
        if (loading.logLines.isNotEmpty) _DownloadLog(),
      ],
    );
  }

  Future<void> _loadModel(WidgetRef ref) async {
    final api = ref.read(apiClientProvider);
    final notifier = ref.read(loadingProvider.notifier);
    final modelNo = ref.read(selectedModelNoProvider);
    final backend = ref.read(selectedBackendProvider);

    notifier.start();
    try {
      await for (final msg in api.loadModel(modelNo, backend)) {
        notifier.addLine(msg);
      }
      notifier.finish('Done');
    } catch (e) {
      notifier.finish('Error: $e');
    }
    ref.read(serverStatusProvider.notifier).refresh();
  }

  Future<void> _unloadModel(WidgetRef ref) async {
    final api = ref.read(apiClientProvider);
    try {
      await api.unloadModel();
    } catch (_) {}
    ref.read(loadingProvider.notifier).reset();
    ref.read(serverStatusProvider.notifier).refresh();
  }
}

class _StatusLine extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(serverStatusProvider);
    final loading = ref.watch(loadingProvider);
    final theme = Theme.of(context);

    final bool connected = status.hasValue;
    final statusData = status.valueOrNull;

    String text;
    Color color;

    if (loading.isLoading) {
      text = loading.currentStatus;
      color = theme.colorScheme.primary;
    } else if (!connected) {
      text = 'Backend not connected';
      color = theme.colorScheme.error;
    } else if (statusData != null && statusData.loaded) {
      text = 'Loaded: ${statusData.modelLabel}';
      color = Colors.green;
    } else {
      text = 'No model loaded';
      color = theme.colorScheme.outline;
    }

    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: theme.textTheme.bodySmall?.copyWith(color: color),
            overflow: TextOverflow.ellipsis,
            maxLines: 2,
          ),
        ),
      ],
    );
  }
}

class _DownloadLog extends ConsumerStatefulWidget {
  @override
  ConsumerState<_DownloadLog> createState() => _DownloadLogState();
}

class _DownloadLogState extends ConsumerState<_DownloadLog> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final loading = ref.watch(loadingProvider);
    final logText = loading.logLines.join('\n');

    return Column(
      children: [
        InkWell(
          onTap: () => setState(() => _expanded = !_expanded),
          child: Row(
            children: [
              Icon(_expanded ? Icons.expand_less : Icons.expand_more, size: 16),
              const SizedBox(width: 4),
              Text(
                'Load progress',
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ],
          ),
        ),
        if (_expanded)
          Container(
            height: 120,
            width: double.infinity,
            margin: const EdgeInsets.only(top: 4),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(6),
            ),
            child: SingleChildScrollView(
              reverse: true,
              child: Text(
                logText,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontFamily: 'Consolas',
                  fontSize: 11,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
