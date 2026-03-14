import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/providers.dart';

class ParametersSection extends ConsumerWidget {
  const ParametersSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final modes = ref.watch(modesProvider).valueOrNull ?? [];
    final selectedIdx = ref.watch(selectedModeIndexProvider);
    final params = ref.watch(paramsProvider);
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Parameters', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),

        // Enhancement mode dropdown
        DropdownButtonFormField<int>(
          initialValue: selectedIdx < modes.length ? selectedIdx : 0,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Enhancement mode',
            border: OutlineInputBorder(),
            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          ),
          items: [
            for (int i = 0; i < modes.length; i++)
              DropdownMenuItem(
                value: i,
                child: Text(modes[i].label, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: (v) {
            if (v != null) {
              ref.read(selectedModeIndexProvider.notifier).state = v;
            }
          },
        ),
        const SizedBox(height: 8),

        // Thinking mode
        SwitchListTile(
          title: const Text('Thinking mode'),
          subtitle: const Text('Qwen3.5 only'),
          dense: true,
          contentPadding: EdgeInsets.zero,
          value: params.thinking,
          onChanged: (v) => ref.read(paramsProvider.notifier).setThinking(v),
        ),

        // Max tokens
        _SliderTile(
          label: 'Max new tokens',
          value: params.maxTokens.toDouble(),
          min: 64,
          max: 1024,
          divisions: (1024 - 64) ~/ 32,
          displayValue: params.maxTokens.toString(),
          onChanged: (v) =>
              ref.read(paramsProvider.notifier).setMaxTokens(v.round()),
        ),

        // Temperature
        _SliderTile(
          label: 'Temperature',
          value: params.temperature,
          min: 0.1,
          max: 2.0,
          divisions: ((2.0 - 0.1) / 0.05).round(),
          displayValue: params.temperature.toStringAsFixed(2),
          onChanged: (v) => ref.read(paramsProvider.notifier).setTemperature(v),
        ),

        // Top-p
        _SliderTile(
          label: 'Top-p',
          value: params.topP,
          min: 0.1,
          max: 1.0,
          divisions: ((1.0 - 0.1) / 0.05).round(),
          displayValue: params.topP.toStringAsFixed(2),
          onChanged: (v) => ref.read(paramsProvider.notifier).setTopP(v),
        ),

        // Seed
        const SizedBox(height: 4),
        TextFormField(
          initialValue: params.seed.toString(),
          decoration: const InputDecoration(
            labelText: 'Seed (-1 = random)',
            border: OutlineInputBorder(),
            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          ),
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'^-?\d*')),
          ],
          onChanged: (v) {
            final parsed = int.tryParse(v);
            if (parsed != null) {
              ref.read(paramsProvider.notifier).setSeed(parsed);
            }
          },
        ),

        // Custom system prompt
        const SizedBox(height: 8),
        TextFormField(
          initialValue: params.customSystemPrompt,
          decoration: const InputDecoration(
            labelText: 'Custom system prompt (optional)',
            hintText: 'Leave empty to use the mode\'s default prompt',
            border: OutlineInputBorder(),
            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          ),
          maxLines: 4,
          onChanged: (v) =>
              ref.read(paramsProvider.notifier).setCustomSystemPrompt(v),
        ),
      ],
    );
  }
}

class _SliderTile extends StatelessWidget {
  final String label;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final String displayValue;
  final ValueChanged<double> onChanged;

  const _SliderTile({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.displayValue,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: Theme.of(context).textTheme.bodySmall),
            Text(displayValue, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackShape: const RoundedRectSliderTrackShape(),
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
          ),
          child: Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            divisions: divisions,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}
