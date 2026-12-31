import 'dart:convert';
import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:workmanager/workmanager.dart';

import 'config.dart';

// إشعار قبول الطلب دون خادم إشعارات: أندرويد يشغّل فحصاً دورياً في الخلفية
// (كل 15 دقيقة على الأقل) إلى أن يُقبل الحساب أو يُرفض

final _notifications = FlutterLocalNotificationsPlugin();

Future<void> _initNotifications() => _notifications.initialize(
  settings: const InitializationSettings(
    android: AndroidInitializationSettings('@mipmap/ic_launcher'),
  ),
);

@pragma('vm:entry-point')
void approvalDispatcher() {
  Workmanager().executeTask((task, input) async {
    final uid = input?['uid'] as String?;
    if (uid == null) return true;
    final (answered, approved) = await _approvalStatus(uid);
    if (!answered || approved == false) return true; // نعيد المحاولة في الدورة التالية
    if (approved == true) {
      await _initNotifications();
      await _notifications.show(
        id: 1,
        title: 'تطبيق الكلية',
        body: 'تم قبول طلبك، يمكنك الدخول الآن',
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'approval',
            'حالة الحساب',
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
      );
    }
    await stopApprovalWatch(uid);
    return true;
  });
}

/// (هل وصل الرد، حالة القبول): null تعني أن الحساب حُذف
Future<(bool, bool?)> _approvalStatus(String uid) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
  try {
    final request = await client.postUrl(Uri.parse('$supabaseUrl/rest/v1/rpc/approval_status'));
    request.headers
      ..set('apikey', supabaseKey)
      ..contentType = ContentType.json;
    request.write(jsonEncode({'target': uid}));
    final response = await request.close();
    final body = await response.transform(utf8.decoder).join();
    if (response.statusCode != 200) return (false, null);
    return (true, jsonDecode(body) as bool?);
  } catch (_) {
    return (false, null);
  } finally {
    client.close();
  }
}

Future<void> initApprovalWatch() => Workmanager().initialize(approvalDispatcher);

Future<void> startApprovalWatch(String uid) async {
  await _initNotifications();
  await _notifications
      .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
      ?.requestNotificationsPermission();
  await Workmanager().registerPeriodicTask(
    'approval-$uid',
    'approval',
    frequency: const Duration(minutes: 15),
    inputData: {'uid': uid},
    constraints: Constraints(networkType: NetworkType.connected),
    existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
  );
}

Future<void> stopApprovalWatch(String uid) => Workmanager().cancelByUniqueName('approval-$uid');
