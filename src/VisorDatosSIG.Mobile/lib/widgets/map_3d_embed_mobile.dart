import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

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
  WebViewController? _controller;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    if (!widget.isOfflineMode) {
      _initController(widget.embedUrl);
    }
  }

  @override
  void didUpdateWidget(covariant Map3DEmbed oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.isOfflineMode && oldWidget.embedUrl != widget.embedUrl) {
      _controller?.loadRequest(Uri.parse(widget.embedUrl));
    }
  }

  void _initController(String url) {
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            if (mounted) setState(() => _loading = false);
          },
        ),
      )
      ..loadRequest(Uri.parse(url));
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isOfflineMode || _controller == null) {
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
    return Stack(
      children: [
        WebViewWidget(controller: _controller!),
        if (_loading)
          const Center(
            child: CircularProgressIndicator(color: Color(0xFF2E4636)),
          ),
      ],
    );
  }
}
