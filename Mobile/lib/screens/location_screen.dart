// Live Location: shows current coordinates and opens Google Maps.
// DESIGN.md flags full map-tile styling as out of scope, so per the original
// spec ("Open Map" / map_url) we deep-link to Google Maps via url_launcher.

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/info_card.dart';

class LocationScreen extends StatefulWidget {
  final ApiService api;
  const LocationScreen({super.key, required this.api});

  @override
  State<LocationScreen> createState() => _LocationScreenState();
}

class _LocationScreenState extends State<LocationScreen> {
  Timer? _timer;
  double? _lat;
  double? _lng;
  String? _mapUrl;
  String? _error;

  @override
  void initState() {
    super.initState();
    _refresh();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => _refresh());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    try {
      final j = await widget.api.fetchLocation();
      if (!mounted) return;
      setState(() {
        _lat = (j['latitude'] as num?)?.toDouble();
        _lng = (j['longitude'] as num?)?.toDouble();
        _mapUrl = j['map_url'] as String?;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Cannot reach server');
    }
  }

  Future<void> _openMap() async {
    if (_mapUrl == null) return;
    final uri = Uri.parse(_mapUrl!);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open map')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasFix = _lat != null && _lng != null;
    return Scaffold(
      appBar: AppBar(
        title: Text('Live Location', style: AppTheme.displaySm(AppColors.ink)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.base),
        children: [
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.base),
              child: Text(_error!, style: AppTheme.bodySm(AppColors.muted)),
            ),
          // Map placeholder block (soft surface, rounded) — DESIGN.md leaves
          // live tile styling as a known gap, so we show a coordinate pin card.
          Container(
            height: 220,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.surfaceSoft,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: AppColors.hairline),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  hasFix ? Icons.location_on : Icons.location_searching,
                  size: 48,
                  color: hasFix ? AppColors.primary : AppColors.muted,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  hasFix ? 'Luggage located' : 'Waiting for GPS fix…',
                  style: AppTheme.titleMd(AppColors.ink),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.base),
          InfoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('COORDINATES',
                    style: AppTheme.uppercaseTag(AppColors.muted)),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  hasFix
                      ? '${_lat!.toStringAsFixed(6)}, ${_lng!.toStringAsFixed(6)}'
                      : 'No fix yet',
                  style: AppTheme.bodyMd(AppColors.ink),
                ),
                const SizedBox(height: AppSpacing.lg),
                ElevatedButton.icon(
                  onPressed: hasFix ? _openMap : null,
                  icon: const Icon(Icons.map_outlined, size: 20),
                  label: const Text('Open in Google Maps'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
