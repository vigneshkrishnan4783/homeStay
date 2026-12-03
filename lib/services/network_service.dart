import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

enum NetworkQuality { online, weak, offline }

class NetworkService extends ChangeNotifier {
  static final NetworkService instance = NetworkService._();
  NetworkService._();

  NetworkQuality _quality = NetworkQuality.online;
  int _lastLatencyMs = 0;
  Timer? _timer;

  NetworkQuality get quality => _quality;
  int get lastLatencyMs => _lastLatencyMs;

  void Function(NetworkQuality quality, String message)? onQualityAlert;

  void startMonitoring() {
    _checkNow();
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 15), (_) => _checkNow());
  }

  void stopMonitoring() {
    _timer?.cancel();
    _timer = null;
  }

  /// Manually simulate or test network state (also helpful for live demo).
  void setManualQuality(NetworkQuality q) {
    _updateQuality(q, latencyMs: q == NetworkQuality.weak ? 2400 : 0);
  }

  Future<void> _checkNow() async {
    final sw = Stopwatch()..start();
    try {
      final uri = kIsWeb
          ? Uri.base.resolve('manifest.json')
          : Uri.parse('https://firestore.googleapis.com/');
      final resp = await http.get(uri).timeout(const Duration(seconds: 4));
      sw.stop();
      _lastLatencyMs = sw.elapsedMilliseconds;

      if (resp.statusCode >= 200 && resp.statusCode < 500) {
        if (_lastLatencyMs > 1500) {
          _updateQuality(NetworkQuality.weak, latencyMs: _lastLatencyMs);
        } else {
          _updateQuality(NetworkQuality.online, latencyMs: _lastLatencyMs);
        }
      } else {
        _updateQuality(NetworkQuality.weak, latencyMs: _lastLatencyMs);
      }
    } catch (_) {
      sw.stop();
      _updateQuality(NetworkQuality.offline, latencyMs: 0);
    }
  }

  void _updateQuality(NetworkQuality next, {required int latencyMs}) {
    final changed = _quality != next;
    _quality = next;
    _lastLatencyMs = latencyMs;
    notifyListeners();

    if (changed) {
      if (next == NetworkQuality.weak) {
        onQualityAlert?.call(
          next,
          'Weak / Slow network detected (${latencyMs}ms). Using local offline cache.',
        );
      } else if (next == NetworkQuality.offline) {
        onQualityAlert?.call(
          next,
          'You are Offline. Nakshatra Homestay is running in Offline Mode.',
        );
      }
    }
  }
}
