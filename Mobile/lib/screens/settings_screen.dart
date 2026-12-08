// Server Settings: edit the backend URL, test the connection, and save.
// Opened from the gear icon in the dashboard app bar.

import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/info_card.dart';

class SettingsScreen extends StatefulWidget {
  final ApiService api;
  const SettingsScreen({super.key, required this.api});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _controller =
      TextEditingController(text: ApiService.baseUrl);

  bool _testing = false;
  String? _result; // null = untested
  bool _ok = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _test() async {
    setState(() {
      _testing = true;
      _result = null;
    });
    final error = await widget.api.testConnection(url: _controller.text);
    if (!mounted) return;
    setState(() {
      _testing = false;
      _ok = error == null;
      _result = error ?? 'Connected — server is reachable';
    });
  }

  Future<void> _save() async {
    await ApiService.saveBaseUrl(_controller.text);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Server URL saved')),
    );
    Navigator.of(context).pop();
  }

  void _useDefault() =>
      setState(() => _controller.text = ApiService.defaultUrl);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title:
            Text('Server Settings', style: AppTheme.displaySm(AppColors.ink)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.base),
        children: [
          InfoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('BACKEND URL',
                    style: AppTheme.uppercaseTag(AppColors.muted)),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: _controller,
                  keyboardType: TextInputType.url,
                  autocorrect: false,
                  style: AppTheme.bodyMd(AppColors.ink),
                  decoration: InputDecoration(
                    hintText: 'http://192.168.18.92:5000',
                    filled: true,
                    fillColor: AppColors.surfaceSoft,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                      borderSide: const BorderSide(color: AppColors.hairline),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                      borderSide: const BorderSide(color: AppColors.hairline),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                      borderSide:
                          const BorderSide(color: AppColors.ink, width: 2),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextButton(
                  onPressed: _useDefault,
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(0, 0),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text('Use emulator default (10.0.2.2)',
                      style: AppTheme.bodySm(AppColors.primary)),
                ),
                const SizedBox(height: AppSpacing.base),
                OutlinedButton.icon(
                  onPressed: _testing ? null : _test,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    foregroundColor: AppColors.ink,
                    side: const BorderSide(color: AppColors.ink),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                  ),
                  icon: _testing
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.wifi_tethering, size: 20),
                  label: Text(_testing ? 'Testing…' : 'Test connection'),
                ),
                if (_result != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Icon(
                        _ok ? Icons.check_circle : Icons.error_outline,
                        size: 18,
                        color: _ok ? AppColors.secure : AppColors.errorText,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          _result!,
                          style: AppTheme.bodySm(
                              _ok ? AppColors.secure : AppColors.errorText),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.base),
          ElevatedButton(
            onPressed: _save,
            child: const Text('Save'),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'On a physical phone, use your PC\'s LAN IP and port 5000 — make '
            'sure the phone and PC are on the same Wi-Fi.',
            style: AppTheme.bodySm(AppColors.muted),
          ),
        ],
      ),
    );
  }
}
