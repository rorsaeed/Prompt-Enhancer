import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/providers.dart';

class MediaUpload extends ConsumerWidget {
  const MediaUpload({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final showImage = ref.watch(imageVisibleProvider);
    final showVideo = ref.watch(videoVisibleProvider);

    if (showVideo) {
      return const _VideoUpload();
    }
    if (showImage) {
      return const _ImageUpload();
    }
    return const SizedBox.shrink();
  }
}

class _ImageUpload extends ConsumerWidget {
  const _ImageUpload();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final path = ref.watch(selectedImagePathProvider);

    return _UploadContainer(
      hasFile: path != null,
      label: 'Input image (optional — required for I2V / I2I / IT2V / IT2I)',
      icon: Icons.image_outlined,
      child: path != null
          ? Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.file(
                    File(path),
                    height: 140,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (ctx, err, stack) =>
                        const Center(child: Icon(Icons.broken_image, size: 40)),
                  ),
                ),
                Positioned(
                  top: 4,
                  right: 4,
                  child: IconButton.filledTonal(
                    onPressed: () =>
                        ref.read(selectedImagePathProvider.notifier).state =
                            null,
                    icon: const Icon(Icons.close, size: 16),
                    style: IconButton.styleFrom(
                      minimumSize: const Size(28, 28),
                      padding: EdgeInsets.zero,
                    ),
                  ),
                ),
              ],
            )
          : null,
      onTap: () async {
        final result = await FilePicker.platform.pickFiles(
          type: FileType.image,
          dialogTitle: 'Select an image',
        );
        if (result != null && result.files.single.path != null) {
          ref.read(selectedImagePathProvider.notifier).state =
              result.files.single.path;
        }
      },
    );
  }
}

class _VideoUpload extends ConsumerWidget {
  const _VideoUpload();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final path = ref.watch(selectedVideoPathProvider);

    return _UploadContainer(
      hasFile: path != null,
      label:
          'Input video (required for VT2V / VT2I / V2V / V2I — Qwen3.5 only)',
      icon: Icons.videocam_outlined,
      child: path != null
          ? Row(
              children: [
                const Icon(Icons.videocam, size: 24),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    path.split(Platform.pathSeparator).last,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  onPressed: () =>
                      ref.read(selectedVideoPathProvider.notifier).state = null,
                  icon: const Icon(Icons.close, size: 16),
                ),
              ],
            )
          : null,
      onTap: () async {
        final result = await FilePicker.platform.pickFiles(
          type: FileType.video,
          dialogTitle: 'Select a video',
        );
        if (result != null && result.files.single.path != null) {
          ref.read(selectedVideoPathProvider.notifier).state =
              result.files.single.path;
        }
      },
    );
  }
}

class _UploadContainer extends StatelessWidget {
  final bool hasFile;
  final String label;
  final IconData icon;
  final Widget? child;
  final VoidCallback onTap;

  const _UploadContainer({
    required this.hasFile,
    required this.label,
    required this.icon,
    required this.onTap,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.labelMedium),
        const SizedBox(height: 4),
        if (hasFile && child != null)
          child!
        else
          InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(8),
            child: Container(
              height: 80,
              width: double.infinity,
              decoration: BoxDecoration(
                border: Border.all(color: theme.colorScheme.outlineVariant),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 28, color: theme.colorScheme.outline),
                  const SizedBox(height: 4),
                  Text(
                    'Click to browse',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.outline,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
