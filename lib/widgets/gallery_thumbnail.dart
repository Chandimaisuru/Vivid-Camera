import 'dart:io';

import 'package:flutter/material.dart';

class GalleryThumbnail extends StatelessWidget {
  final String? latestPath;
  final VoidCallback? onTap;

  const GalleryThumbnail({
    super.key,
    required this.latestPath,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final Widget child = latestPath == null
        ? Container(
            color: Theme.of(context).colorScheme.surfaceVariant,
            child: Icon(
              Icons.photo_outlined,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          )
        : ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.file(
              File(latestPath!),
              fit: BoxFit.cover,
            ),
          );

    return InkWell(
      onTap: latestPath == null ? null : onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
        child: child,
      ),
    );
  }
}

