// Dashboard: the hero screen. Polls /api/status every 3s and shows the
// luggage security state, GPS, location, distance, and last update.

import 'dart:async';
import 'package:flutter/material.dart';

import '../models/device_status.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/info_card.dart';
import 'settings_screen.dart';

class DashboardScreen extends StatefulWidget {
  final ApiService api;
  const DashboardScreen({super.key, required this.api});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Timer? _timer;
  DeviceStatus? _status;
  String? _error;
  DateTime? _lastUpdate;

  @override
  void initState() {
    super.initState();
    _refresh();
    _timer = Timer.periodic(const Duration(seconds: 3), (_) => _refresh());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    try {
      final s = await widget.api.fetchStatus();
      if (!mounted) return;
      setState(() {
        _status = s;
        _lastUpdate = DateTime.now();
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Cannot reach server');
    }
  }

  String _fmtTime(DateTime? t) {
    if (t == null) return '—';
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  @override
  Widget build(BuildContext context) {
    final s = _status;
    return Scaffold(
      appBar: AppBar(
        title: Text('Smart Luggage', style: AppTheme.displayXl(AppColors.ink)),
        actions: [
          IconButton(
            tooltip: 'Server settings',
            icon: const Icon(Icons.settings_outlined, color: AppColors.ink),
            onPressed: () async {
              await Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => SettingsScreen(api: widget.api),
                ),
              );
              // Re-fetch immediately so a new URL takes effect right away.
              _refresh();
            },
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        color: AppColors.primary,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.base),
          children: [
            if (_error != null) _banner(_error!),
            _heroStatusCard(s),
            const SizedBox(height: AppSpacing.base),
            _detailsCard(s),
          ],
        ),
      ),
    );
  }

  Widget _banner(String msg) => Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.base),
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.surfaceSoft,
          borderRadius: BorderRadius.circular(AppRadius.sm),
          border: Border.all(color: AppColors.hairline),
        ),
        child: Row(
          children: [
            const Icon(Icons.cloud_off, size: 18, color: AppColors.muted),
            const SizedBox(width: AppSpacing.sm),
            Text(msg, style: AppTheme.bodySm(AppColors.muted)),
          ],
        ),
      );

  Widget _heroStatusCard(DeviceStatus? s) {
    final tamper = s?.tamper ?? false;
    final color = tamper ? AppColors.alert : AppColors.secure;
    final label = s == null
        ? 'CONNECTING'
        : tamper
            ? 'TAMPER DETECTED'
            : 'SECURE';
    final icon = s == null
        ? Icons.hourglass_empty
        : tamper
            ? Icons.warning_amber_rounded
            : Icons.verified_user;

    return InfoCard(
      padding: const EdgeInsets.symmetric(
          vertical: AppSpacing.xl, horizontal: AppSpacing.lg),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.10),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 38, color: color),
          ),
          const SizedBox(height: AppSpacing.base),
          Text(label, style: AppTheme.displaySm(color)),
          const SizedBox(height: AppSpacing.xs),
          Text(
            s == null
                ? 'Reaching the device…'
                : s.isConnected
                    ? 'Device connected'
                    : 'Device offline',
            style: AppTheme.bodySm(AppColors.muted),
          ),
        ],
      ),
    );
  }

  Widget _detailsCard(DeviceStatus? s) {
    final loc = (s?.latitude != null && s?.longitude != null)
        ? '${s!.latitude!.toStringAsFixed(4)}, ${s.longitude!.toStringAsFixed(4)}'
        : 'No fix yet';
    return InfoCard(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
      child: Column(
        children: [
          StatRow(
            icon: Icons.satellite_alt,
            label: 'GPS',
            value: s == null
                ? '—'
                : s.hasFix
                    ? 'Active · ${s.satellites} sats'
                    : 'Searching',
            valueColor: s?.hasFix == true ? AppColors.secure : AppColors.muted,
          ),
          const Divider(height: 1, color: AppColors.hairlineSoft),
          StatRow(icon: Icons.place_outlined, label: 'Location', value: loc),
          const Divider(height: 1, color: AppColors.hairlineSoft),
          StatRow(
            icon: Icons.straighten,
            label: 'Distance',
            value: s?.distance != null ? '${s!.distance} cm' : '—',
          ),
          const Divider(height: 1, color: AppColors.hairlineSoft),
          StatRow(
            icon: Icons.schedule,
            label: 'Last update',
            value: _fmtTime(_lastUpdate),
          ),
        ],
      ),
    );
  }
}
