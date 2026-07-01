import 'dart:async';
import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:mini_portal_edge/config.dart';

import 'package:mini_portal_edge/home_page.dart';
import 'package:mini_portal_edge/services/rfid_storm.dart';
import 'package:mini_portal_edge/services/update_service.dart';




final ThingMagicRfidService rfid = ThingMagicRfidService();
final UpdateService update = UpdateService();

const AndroidNotificationChannel channel = AndroidNotificationChannel(
  'my_foreground',
  'Serviço em Segundo Plano',
  description: 'Este canal mantém o app rodando em background.',
  importance: Importance.low,
);

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();



Future<void> initializeService() async {
  final service = FlutterBackgroundService();

  await service.configure(
    androidConfiguration: AndroidConfiguration(
      onStart: onStart,
      autoStart: true,
      autoStartOnBoot: false,
      isForegroundMode: true,
      notificationChannelId: 'my_foreground',
      initialNotificationTitle: 'Portal Ativo',
      initialNotificationContent: 'Iniciando serviço...',
      foregroundServiceNotificationId: 888,
      foregroundServiceTypes: [AndroidForegroundType.dataSync],
    ),
    iosConfiguration: IosConfiguration(),
  );

  await service.startService();
}

@pragma('vm:entry-point')
void onStart(ServiceInstance service) async {
  DartPluginRegistrant.ensureInitialized();

  if (service is AndroidServiceInstance) {

    service.setAsForegroundService();

    Timer.periodic(const Duration(seconds: 5), (timer) async {
      if (await service.isForegroundService()) {
        service.setForegroundNotificationInfo(
          title: "PORTAL RFID Fácil",
          content: "App em execução"
        );
      }
    });
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();


  if (Platform.isAndroid) {
    const AndroidInitializationSettings initializationSettingsAndroid =
     AndroidInitializationSettings('ic_bg_service_small');

    await flutterLocalNotificationsPlugin.initialize(settings: 
      InitializationSettings(android: initializationSettingsAndroid),
    );

    final androidImpl = flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

    if (androidImpl != null) {
      await androidImpl.requestNotificationsPermission();
      
      // Create channel
      await androidImpl.createNotificationChannel(channel);
      
      // Extra delay to ensure channel is registered
      await Future.delayed(const Duration(seconds: 1));
    }
  }

  await initializeService();

  runApp(const MaterialApp(
    debugShowCheckedModeBanner: false,
    home: HomePage()));
}