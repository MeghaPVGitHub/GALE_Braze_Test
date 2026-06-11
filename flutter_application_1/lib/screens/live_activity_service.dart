import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';

/// LiveActivityService
///
/// Flutter-side bridge to native iOS Live Activity code via MethodChannel.
/// Call [startOrderActivity] right after checkout completes.
/// The native Swift side (AppDelegate + LiveActivityManager) handles the rest.
///
/// On Android this is a no-op — the channel simply returns null.
class LiveActivityService {
  static const _channel = MethodChannel('com.brazeapp/live_activity');

  /// Start a Live Activity for an order.
  ///
  /// [orderId]   — e.g. "ORD-12345"  (shown on lock screen)
  /// [itemCount] — number of items purchased
  /// [total]     — order total as a formatted string, e.g. "\$79.99"
  static Future<void> startOrderActivity({
    required String orderId,
    required int itemCount,
    required String total,
  }) async {
    try {
      await _channel.invokeMethod('startOrderActivity', {
        'orderId': orderId,
        'itemCount': itemCount,
        'total': total,
        // Initial status — maps to ContentState.statusText in Swift
        'statusText': 'Order confirmed',
        // Initial progress 0–100 — maps to ContentState.progressValue in Swift
        'progress': 10,
      });
      debugPrint('✅ LiveActivity: startOrderActivity called for $orderId');
    } on PlatformException catch (e) {
      debugPrint('❌ LiveActivity: startOrderActivity failed — ${e.message}');
    }
  }

  /// Update an existing Live Activity.
  /// Call this if you manage activity IDs locally (advanced use).
  static Future<void> updateOrderActivity({
    required String activityId,
    required String statusText,
    required int progress,
  }) async {
    try {
      await _channel.invokeMethod('updateOrderActivity', {
        'activityId': activityId,
        'statusText': statusText,
        'progress': progress,
      });
      debugPrint('✅ LiveActivity: updateOrderActivity called for $activityId');
    } on PlatformException catch (e) {
      debugPrint('❌ LiveActivity: updateOrderActivity failed — ${e.message}');
    }
  }

  /// End a Live Activity.
  static Future<void> endOrderActivity({required String activityId}) async {
    try {
      await _channel.invokeMethod('endOrderActivity', {
        'activityId': activityId,
      });
      debugPrint('✅ LiveActivity: endOrderActivity called for $activityId');
    } on PlatformException catch (e) {
      debugPrint('❌ LiveActivity: endOrderActivity failed — ${e.message}');
    }
  }
}