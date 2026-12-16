import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../features/auth/presentation/auth_providers.dart';
import '../errors/app_failure.dart';
import '../utils/geohash_util.dart';

/// Abstraksi notifikasi peringatan banjir berat berbasis area geohash.
abstract class NotificationService {
  Stream<String> get foregroundAlertMessages;

  Future<String?> enableAreaAlerts(LatLng location, {String? previousTopic});

  Future<void> disableAreaAlerts(String? currentTopic);
}

class FcmNotificationService implements NotificationService {
  FcmNotificationService({FirebaseMessaging? messaging})
      : _messaging = messaging ?? FirebaseMessaging.instance;

  final FirebaseMessaging _messaging;

  static String topicForLocation(LatLng location) {
    final geohash4 = GeohashUtil.encode(
      location.latitude,
      location.longitude,
      precision: 4,
    );
    return 'flood_alerts_$geohash4';
  }

  @override
  Stream<String> get foregroundAlertMessages =>
      FirebaseMessaging.onMessage.map((message) {
        final title = message.notification?.title ?? 'Peringatan Banjir Berat';
        final body = message.notification?.body ?? '';
        return body.isEmpty ? title : '$title — $body';
      });

  @override
  Future<String?> enableAreaAlerts(
    LatLng location, {
    String? previousTopic,
  }) async {
    try {
      final settings = await _messaging.requestPermission();
      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        throw const PermissionFailure(
          'Izin notifikasi ditolak. Aktifkan izin notifikasi di Pengaturan perangkat.',
          isPermanentlyDenied: true,
        );
      }

      final nextTopic = topicForLocation(location);
      if (previousTopic != null && previousTopic != nextTopic) {
        await _messaging.unsubscribeFromTopic(previousTopic);
      }
      await _messaging.subscribeToTopic(nextTopic);
      return nextTopic;
    } catch (e) {
      throw mapToAppFailure(e);
    }
  }

  @override
  Future<void> disableAreaAlerts(String? currentTopic) async {
    if (currentTopic == null || currentTopic.isEmpty) return;
    try {
      await _messaging.unsubscribeFromTopic(currentTopic);
    } catch (_) {
      // Abaikan kegagalan unsubscribe saat offline.
    }
  }
}

class NoopNotificationService implements NotificationService {
  @override
  Stream<String> get foregroundAlertMessages => const Stream<String>.empty();

  @override
  Future<String?> enableAreaAlerts(
    LatLng location, {
    String? previousTopic,
  }) async {
    return FcmNotificationService.topicForLocation(location);
  }

  @override
  Future<void> disableAreaAlerts(String? currentTopic) async {}
}

final notificationServiceProvider = Provider<NotificationService>((ref) {
  final isMock = ref.watch(isMockBackendProvider);
  if (isMock) {
    return NoopNotificationService();
  }
  return FcmNotificationService();
});

final foregroundAlertsProvider = StreamProvider<String>((ref) {
  return ref.watch(notificationServiceProvider).foregroundAlertMessages;
});
