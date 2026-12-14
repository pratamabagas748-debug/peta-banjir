import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import 'app_skeleton.dart';

/// Menampilkan gambar dari URL jaringan (`CachedNetworkImage`), Data URI base64,
/// file lokal, atau placeholder aman saat dalam mode mock/offline.
class AppNetworkImage extends StatelessWidget {
  const AppNetworkImage({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius = 12,
    this.semanticLabel = 'Foto kondisi banjir',
  });

  final String url;
  final double? width;
  final double? height;
  final BoxFit fit;
  final double borderRadius;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      image: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: SizedBox(
          width: width,
          height: height,
          child: _buildContent(context),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context) {
    if (url.startsWith('mock://')) {
      return _MockFloodPhoto(label: url.replaceFirst('mock://', ''));
    }

    if (url.startsWith('data:image/')) {
      return _Base64MemoryImage(dataUri: url, fit: fit);
    }

    if (url.startsWith('file://') || !url.startsWith('http')) {
      final path = url.replaceFirst('file://', '');
      final file = File(path);
      if (file.existsSync()) {
        return Image.file(file, fit: fit);
      }
      return const _ImageFallback();
    }

    return CachedNetworkImage(
      imageUrl: url,
      fit: fit,
      placeholder: (context, _) => const AppSkeletonBox(borderRadius: 0),
      errorWidget: (context, _, _) => const _ImageFallback(),
    );
  }
}

class _Base64MemoryImage extends StatefulWidget {
  const _Base64MemoryImage({required this.dataUri, required this.fit});

  final String dataUri;
  final BoxFit fit;

  @override
  State<_Base64MemoryImage> createState() => _Base64MemoryImageState();
}

class _Base64MemoryImageState extends State<_Base64MemoryImage> {
  Uint8List? _bytes;

  @override
  void initState() {
    super.initState();
    _decode();
  }

  @override
  void didUpdateWidget(covariant _Base64MemoryImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.dataUri != widget.dataUri) {
      _decode();
    }
  }

  void _decode() {
    try {
      final commaIndex = widget.dataUri.indexOf(',');
      if (commaIndex == -1) {
        _bytes = null;
        return;
      }
      _bytes = base64Decode(widget.dataUri.substring(commaIndex + 1));
    } catch (_) {
      _bytes = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bytes = _bytes;
    if (bytes == null || bytes.isEmpty) {
      return const _ImageFallback();
    }
    return Image.memory(
      bytes,
      fit: widget.fit,
      errorBuilder: (context, _, _) => const _ImageFallback(),
    );
  }
}

class _ImageFallback extends StatelessWidget {
  const _ImageFallback();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return ColoredBox(
      color: colorScheme.surfaceContainerHighest,
      child: Center(
        child: Icon(
          Icons.broken_image_outlined,
          color: colorScheme.onSurfaceVariant,
          size: 32,
        ),
      ),
    );
  }
}

class _MockFloodPhoto extends StatelessWidget {
  const _MockFloodPhoto({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Stack(
        children: [
          Positioned(
            top: 6,
            left: 6,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: colorScheme.surface,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: colorScheme.outlineVariant),
              ),
              child: Text(
                'SAMPEL',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                  color: colorScheme.primary,
                ),
              ),
            ),
          ),
          Center(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 18, 8, 6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.photo_camera_back_outlined,
                    size: 22,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    label.isEmpty ? 'Foto Lapangan' : label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
