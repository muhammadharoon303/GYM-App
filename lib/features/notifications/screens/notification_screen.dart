import 'package:flutter/material.dart';
import '../../../core/services/notification_firestore_service.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  // App theme colors
  static const Color backgroundColor = Color(0xFF111111);
  static const Color cardColor = Color(0xFF1D1D1D);
  static const Color blueColor = Color(0xFF2196F3);

  @override
  void initState() {
    super.initState();
    NotificationFirestoreService.instance
        .ensureNotificationsInitialized()
        .catchError((_) {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 10),

              // 1. Top Header with Back Button and Title
              buildHeader(context),

              const SizedBox(height: 20),

              // 2. Live Firestore Notification List grouped by section
              Expanded(
                child: StreamBuilder<List<AppNotification>>(
                  stream: NotificationFirestoreService.instance
                      .watchNotifications(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting &&
                        !snapshot.hasData) {
                      return const Center(
                        child: CircularProgressIndicator(color: blueColor),
                      );
                    }

                    if (snapshot.hasError) {
                      return Center(
                        child: Text(
                          'Could not load notifications: ${snapshot.error}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white60,
                            fontSize: 12,
                          ),
                        ),
                      );
                    }

                    final items = snapshot.data ?? const <AppNotification>[];
                    if (items.isEmpty) {
                      return const Center(
                        child: Text(
                          'No notifications yet',
                          style: TextStyle(
                            color: Colors.white54,
                            fontSize: 13,
                          ),
                        ),
                      );
                    }

                    final List<Widget> children = [];
                    String? currentSection;

                    for (final item in items) {
                      final section = item.sectionLabel;
                      if (section != currentSection) {
                        if (currentSection != null) {
                          children.add(const SizedBox(height: 14));
                        }
                        currentSection = section;
                        children.add(buildSectionTitle(section));
                      }
                      children.add(buildNotificationItem(item));
                    }

                    return ListView(
                      physics: const BouncingScrollPhysics(),
                      children: children,
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Header with circular back button and title
  Widget buildHeader(BuildContext context) {
    return Row(
      children: [
        GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            width: 34,
            height: 34,
            decoration: const BoxDecoration(
              color: cardColor,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.chevron_left,
              color: Colors.white,
              size: 20,
            ),
          ),
        ),
        const SizedBox(width: 12),
        const Text(
          'Notification',
          style: TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
            fontFamily: 'Merriweather Sans',
          ),
        ),
        const Spacer(),
        GestureDetector(
          onTap: () {
            NotificationFirestoreService.instance
                .markAllAsRead()
                .catchError((_) {});
          },
          child: const Text(
            'Mark all read',
            style: TextStyle(
              color: blueColor,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              fontFamily: 'Merriweather Sans',
            ),
          ),
        ),
      ],
    );
  }

  // Section Header (Recent, Yesterday, Date)
  Widget buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Text(
        title,
        style: const TextStyle(
          color: Colors.white60,
          fontSize: 11,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  // Single Notification Item
  Widget buildNotificationItem(AppNotification item) {
    return GestureDetector(
      onTap: () {
        if (!item.isRead) {
          NotificationFirestoreService.instance
              .markAsRead(item.id)
              .catchError((_) {});
        }
      },
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 18.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Circular leading indicator
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: cardColor,
                shape: BoxShape.circle,
                border: Border.all(
                  color: item.isRead
                      ? Colors.white.withValues(alpha: 0.05)
                      : blueColor.withValues(alpha: 0.65),
                  width: 1.2,
                ),
              ),
              alignment: Alignment.center,
              child: Icon(
                item.isRead
                    ? Icons.notifications_none
                    : Icons.notifications_active,
                color: item.isRead ? Colors.white54 : blueColor,
                size: 18,
              ),
            ),

            const SizedBox(width: 12),

            // Message and Timestamp
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Highlighted blue prefix + white text
                  RichText(
                    text: TextSpan(
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.4,
                        fontFamily: 'Merriweather Sans',
                      ),
                      children: [
                        TextSpan(
                          text: '${item.prefix} ',
                          style: const TextStyle(
                            color: blueColor,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        TextSpan(
                          text: item.message,
                          style: TextStyle(
                            color: item.isRead ? Colors.white70 : Colors.white,
                            fontWeight: FontWeight.normal,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 4),

                  // Timestamp
                  Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      item.formattedTime,
                      style: const TextStyle(
                        color: Colors.white38,
                        fontSize: 8,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
