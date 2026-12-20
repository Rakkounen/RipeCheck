import 'dart:async';

import 'package:flutter/material.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';

class InternetStatusBanner extends StatefulWidget {
  const InternetStatusBanner({
    super.key,
    required this.child,
    this.statusStream,
  });

  final Widget child;
  final Stream<InternetStatus>? statusStream;

  @override
  State<InternetStatusBanner> createState() => _InternetStatusBannerState();
}

class _InternetStatusBannerState extends State<InternetStatusBanner> {
  StreamSubscription<InternetStatus>? _subscription;
  bool _isConnected = true;

  @override
  void initState() {
    super.initState();
    _listenForConnectivity();
  }

  @override
  void didUpdateWidget(covariant InternetStatusBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.statusStream != widget.statusStream) {
      _subscription?.cancel();
      _listenForConnectivity();
    }
  }

  void _listenForConnectivity() {
    final stream = widget.statusStream ?? InternetConnection().onStatusChange;
    _subscription = stream.listen((status) {
      if (!mounted) return;
      setState(() {
        _isConnected = status == InternetStatus.connected;
      });
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          child: _isConnected
              ? const SizedBox(width: double.infinity)
              : const _OfflineBanner(),
        ),
        Expanded(child: widget.child),
      ],
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 28),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        color: const Color.fromARGB(255, 0, 0, 0),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.wifi_off, color: Colors.white, size: 14),
            SizedBox(width: 6),
            Flexible(
              child: Text(
                'Tidak ada koneksi internet',
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  height: 1,
                  decoration: TextDecoration.none,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
