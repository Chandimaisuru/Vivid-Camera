import 'dart:io';

import 'package:flutter/material.dart';

class GalleryScreen extends StatefulWidget {
  final List<String> paths;

  const GalleryScreen({super.key, required this.paths});

  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  final PageController _controller = PageController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gallery'),
      ),
      body: PageView.builder(
        controller: _controller,
        itemCount: widget.paths.length,
        itemBuilder: (BuildContext context, int index) {
          final String path = widget.paths[index];
          return InteractiveViewer(
            child: Container(
              color: Colors.black,
              alignment: Alignment.center,
              child: Image.file(
                File(path),
                fit: BoxFit.contain,
              ),
            ),
          );
        },
      ),
    );
  }
}

