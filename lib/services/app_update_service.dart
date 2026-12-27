import 'dart:io';

import 'package:dio/dio.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';

class AppUpdateService {
  static const String _releaseApi =
      'https://api.github.com/repos/muhammadharoon303/GYM-App/releases/latest';

  static const String _topic = 'puremove_updates';
  static const String _apkName = 'app-release.apk';

  static final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(minutes: 3),
      headers: {
        'Accept': 'application/vnd.github+json',
        'User-Agent': 'PureMove-Gym-App',
      },
    ),
  );

  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  static GlobalKey<NavigatorState>? _navigatorKey;
  static bool _initialized = false;
  static bool _dialogVisible = false;

  static Future<void> initialize({
    required GlobalKey<NavigatorState> navigatorKey,
  }) async {
    if (_initialized) return;

    _navigatorKey = navigatorKey;

    try {
      const initializationSettings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      );

      await _notifications.initialize(
        settings: initializationSettings,
        onDidReceiveNotificationResponse: (_) {
          checkForUpdate();
        },
      );

      final messaging = FirebaseMessaging.instance;

      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      await messaging.subscribeToTopic(_topic);

      FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

      FirebaseMessaging.onMessageOpenedApp.listen((message) {
        if (message.data['type'] == 'app_update') {
          checkForUpdate();
        }
      });

      _initialized = true;

      debugPrint('PureMove update service initialized.');
      debugPrint('Subscribed to FCM topic: $_topic');
    } catch (error, stackTrace) {
      debugPrint('Update service initialization failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  static Future<void> _handleForegroundMessage(
    RemoteMessage message,
  ) async {
    if (message.data['type'] != 'app_update') return;

    final title =
        message.notification?.title ?? 'PureMove Gym App Update';

    final body = message.notification?.body ??
        'A new version of PureMove is available. Tap to update.';

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'puremove_updates',
        'PureMove App Updates',
        channelDescription: 'Notifications about new PureMove versions',
        importance: Importance.max,
        priority: Priority.high,
      ),
    );

    await _notifications.show(
      id: 1001,
      title: title,
      body: body,
      notificationDetails: details,
      payload: 'app_update',
    );
  }

  static int? _extractBuildNumber(String version) {
    final separator = version.lastIndexOf('+');

    if (separator < 0) return null;

    return int.tryParse(version.substring(separator + 1));
  }

  static Future<void> checkForUpdate() async {
    if (!Platform.isAndroid) return;
    if (_dialogVisible) return;

    try {
      final packageInfo = await PackageInfo.fromPlatform();

      final response = await _dio.get(_releaseApi);

      if (response.data is! Map) {
        debugPrint('GitHub release response is invalid.');
        return;
      }

      final release = Map<String, dynamic>.from(response.data as Map);

      final tag = release['tag_name']?.toString() ?? '';
      final latestVersion = tag.replaceFirst(RegExp(r'^v'), '');

      final latestBuild = _extractBuildNumber(latestVersion);
      final installedBuild = int.tryParse(packageInfo.buildNumber) ?? 0;

      if (latestBuild == null || latestBuild <= installedBuild) {
        debugPrint('PureMove is already up to date.');
        return;
      }

      final rawAssets = release['assets'];

      if (rawAssets is! List) {
        debugPrint('No APK assets found in the GitHub release.');
        return;
      }

      final assets = rawAssets.whereType<Map>().toList();

      final apkAsset = assets.cast<Map>().firstWhere(
        (asset) => asset['name'] == _apkName,
        orElse: () => <String, dynamic>{},
      );

      final apkUrl = apkAsset['browser_download_url']?.toString();

      if (apkUrl == null || apkUrl.isEmpty) {
        debugPrint('APK download URL was not found.');
        return;
      }

      final update = _UpdateInfo(
        version: latestVersion,
        buildNumber: latestBuild,
        apkUrl: apkUrl,
      );

      await _showUpdateDialog(update);
    } catch (error, stackTrace) {
      debugPrint('Update check failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  static Future<void> _showUpdateDialog(_UpdateInfo update) async {
    final context = _navigatorKey?.currentContext;

    if (context == null || !context.mounted || _dialogVisible) return;

    _dialogVisible = true;

    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: true,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('New Update Available'),
            content: Text(
              'PureMove Gym App ${update.version} is available.\n\n'
              'Update now to get the latest improvements.',
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                },
                child: const Text('Later'),
              ),
              FilledButton.icon(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  _downloadAndInstall(update);
                },
                icon: const Icon(Icons.download),
                label: const Text('Download Update'),
              ),
            ],
          );
        },
      );
    } finally {
      _dialogVisible = false;
    }
  }

  static Future<void> _downloadAndInstall(_UpdateInfo update) async {
    final navigator = _navigatorKey?.currentState;

    if (navigator == null || !Platform.isAndroid) return;

    final progressContext = navigator.context;

    showDialog<void>(
      context: progressContext,
      barrierDismissible: false,
      builder: (_) {
        return const AlertDialog(
          content: Row(
            children: [
              CircularProgressIndicator(),
              SizedBox(width: 20),
              Expanded(child: Text('Downloading PureMove update...')),
            ],
          ),
        );
      },
    );

    try {
      final directory = Directory.systemTemp;
      final apkPath =
          '${directory.path}${Platform.pathSeparator}'
          'puremove-update-${update.buildNumber}.apk';

      await _dio.download(
        update.apkUrl,
        apkPath,
        deleteOnError: true,
      );

      final apkFile = File(apkPath);

      if (!await apkFile.exists() || await apkFile.length() == 0) {
        throw Exception('Downloaded APK is missing or empty.');
      }

      if (navigator.mounted) {
        navigator.pop();
      }

      await OpenFilex.open(
        apkPath,
        type: 'application/vnd.android.package-archive',
      );
    } catch (error) {
      if (navigator.mounted) {
        navigator.pop();
      }

      debugPrint('APK download or installation launch failed: $error');

      final context = _navigatorKey?.currentContext;

      if (context != null && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Update download failed: $error'),
          ),
        );
      }
    }
  }
}

class _UpdateInfo {
  final String version;
  final int buildNumber;
  final String apkUrl;

  const _UpdateInfo({
    required this.version,
    required this.buildNumber,
    required this.apkUrl,
  });
}