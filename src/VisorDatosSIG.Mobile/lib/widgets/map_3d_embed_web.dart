// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:html' as html;
import 'dart:ui_web' as ui_web;
import 'package:flutter/material.dart';

class Map3DEmbed extends StatefulWidget {
  final String embedUrl;
  final bool isOfflineMode;

  const Map3DEmbed({
    super.key,
    required this.embedUrl,
    required this.isOfflineMode,
  });

  @override
  State<Map3DEmbed> createState() => _Map3DEmbedState();
}

class _Map3DEmbedState extends State<Map3DEmbed> {
  late String _viewType;

  @override
  void initState() {
    super.initState();
    _registerFactory();
  }

  @override
  void didUpdateWidget(covariant Map3DEmbed oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.embedUrl != widget.embedUrl) {
      _registerFactory();
    }
  }

  void _registerFactory() {
    final url = widget.embedUrl;
    _viewType = 'maplibre-3d-${url.hashCode}-${DateTime.now().microsecondsSinceEpoch}';
    ui_web.platformViewRegistry.registerViewFactory(_viewType, (int viewId) {
      final iframe = html.IFrameElement()
        ..src = url
        ..style.border = 'none'
        ..style.width = '100%'
        ..style.height = '100%';
      return iframe;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isOfflineMode) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24.0),
          child: Text(
            'El visor WebGL 3D requiere conexión con el servidor compartido. Cambie a vista 2D para modo local.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFF4F524C), fontSize: 13),
          ),
        ),
      );
    }
    return HtmlElementView(key: ValueKey(_viewType), viewType: _viewType);
  }
}
