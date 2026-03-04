import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:zap_app_driver/utils/constants.dart';

mixin ConnectivityMixin<T extends StatefulWidget> on State<T> {
  Timer? _healthCheckTimer;
  AppLifecycleListener? _lifecycleListener;
  bool _hasNetworkError = false;
  bool get hasNetworkError => _hasNetworkError;

  void startHealthCheck() {
    _lifecycleListener?.dispose();
    _lifecycleListener = AppLifecycleListener(
      onResume: _onAppResume,
      onPause: _onAppPause,
      onHide: _onAppPause,
    );
    _runCheck();
    _healthCheckTimer?.cancel();
    _healthCheckTimer = Timer.periodic(
      const Duration(seconds: 60),
      (_) => _runCheck(),
    );
  }

  void _onAppResume() {
    _healthCheckTimer?.cancel();
    _healthCheckTimer = Timer.periodic(
      const Duration(seconds: 60),
      (_) => _runCheck(),
    );
    _runCheck();
  }

  void _onAppPause() {
    _healthCheckTimer?.cancel();
    _healthCheckTimer = null;
    if (_hasNetworkError && mounted) {
      setState(() => _hasNetworkError = false);
    }
  }

  void stopHealthCheck() {
    _healthCheckTimer?.cancel();
    _healthCheckTimer = null;
    _lifecycleListener?.dispose();
    _lifecycleListener = null;
  }

  Future<void> _runCheck() async {
    if (!mounted) return;
    final healthy = await _checkBackendHealth();
    if (!mounted) return;
    if (healthy && _hasNetworkError) {
      setState(() => _hasNetworkError = false);
    } else if (!healthy && !_hasNetworkError) {
      setState(() => _hasNetworkError = true);
    }
  }

  Future<bool> _checkBackendHealth() async {
    try {
      final response = await http
          .get(Uri.parse('${AppConstants.baseUrl}/health'))
          .timeout(const Duration(seconds: 5));
      return response.statusCode == 200;
    } on TimeoutException {
      return false;
    } on SocketException {
      return false;
    } on http.ClientException {
      return false;
    } catch (_) {
      return false;
    }
  }

  Widget wrapWithConnectivityBanner(Widget child) {
    if (!_hasNetworkError) return child;
    return Column(
      children: [
        _ConnectivityBanner(onRetry: _runCheck),
        Expanded(child: child),
      ],
    );
  }
}

class _ConnectivityBanner extends StatelessWidget {
  final VoidCallback onRetry;
  const _ConnectivityBanner({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Container(
        width: double.infinity,
        color: Colors.orange.shade700,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            const Icon(Icons.wifi_off, color: Colors.white, size: 18),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'Connection issue. Unable to connect to server.',
                style: TextStyle(color: Colors.white, fontSize: 13),
              ),
            ),
            GestureDetector(
              onTap: onRetry,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  'Retry',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    decoration: TextDecoration.underline,
                    decorationColor: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String friendlyError(
  Object? error, {
  String fallback = 'Something went wrong. Please try again.',
}) {
  if (error == null) return fallback;
  final msg = error.toString().toLowerCase();
  if (msg.contains('socketexception') ||
      msg.contains('connection refused') ||
      msg.contains('network') ||
      msg.contains('timeout')) {
    return 'Unable to connect. Please check your internet connection.';
  }
  if (msg.contains('auth_expired') ||
      msg.contains('401') ||
      msg.contains('unauthorized')) {
    return 'Your session has expired. Please log in again.';
  }
  if (msg.contains('403') || msg.contains('forbidden')) {
    return 'You don\'t have permission to perform this action.';
  }
  if (msg.contains('404')) {
    return 'The requested resource was not found.';
  }
  if (msg.contains('500') || msg.contains('server')) {
    return 'Server error. Please try again later.';
  }
  return fallback;
}
