// Notifications: lists recent tamper alerts from /api/notifications.

import 'dart:async';
import 'package:flutter/material.dart';

import '../models/device_status.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/info_card.dart';

class NotificationsScreen extends StatefulWidget {
  final ApiService api;
  const NotificationsScreen({super.key, required this.api});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  Timer? _timer;
  List<LuggageNotification> _items = [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _refresh();
    _timer = Timer.periodic(const Duration(seconds: 4), (_) => _refresh());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    try {
      final list = await widget.api.fetchNotifications();
      if (!mounted) return;
      setState(() {
        _items = list;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Cannot reach server');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Alerts', style: AppTheme.displaySm(AppColors.ink)),
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        color: AppColors.primary,
        child: _items.isEmpty
            ? _empty()
            : ListView.separated(
                padding: const EdgeInsets.all(AppSpacing.base),
                itemCount: _items.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: AppSpacing.md),
                itemBuilder: (_, i) => _alertCard(_items[i]),
              ),
      ),
    );
  }

  Widget _empty() => ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(height: MediaQuery.of(context).size.height * 0.3),
          Center(
            child: Column(
              children: [
                const Icon(Icons.notifications_none,
                    size: 56, color: AppColors.muted),
                const SizedBox(height: AppSpacing.md),
                Text(
                  _error ?? 'No alerts yet',
                  style: AppTheme.titleMd(AppColors.muted),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Your luggage is being monitored',
                  style: AppTheme.bodySm(AppColors.mutedSoft),
                ),
              ],
            ),
          ),
        ],
      );

  Widget _alertCard(LuggageNotification n) => InfoCard(
        padding: const EdgeInsets.all(AppSpacing.base),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.10),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.warning_amber_rounded,
                  color: AppColors.primary),
            ),
            const SizedBox(width: AppSpacing.base),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(n.message, style: AppTheme.titleMd(AppColors.ink)),
                  const SizedBox(height: AppSpacing.xxs),
                  Text('Tamper · ${n.time}',
                      style: AppTheme.bodySm(AppColors.muted)),
                ],
              ),
            ),
          ],
        ),
      );
}
