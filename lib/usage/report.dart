import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../l10n/app_localizations.dart';

class UsageReport extends StatefulWidget {
  const UsageReport({super.key});
  @override
  State<UsageReport> createState() => _UsageReportState();
}

class _UsageReportState extends State<UsageReport> with WidgetsBindingObserver {
  static const channel = MethodChannel('bak/usage');
  bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  String status = 'loading';
  int? count;
  int request = 0;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (supported) refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (supported && state == AppLifecycleState.resumed) refresh();
  }

  Future<void> refresh() async {
    final id = ++request;
    String next = 'unavailable';
    int? value;
    try {
      final data = await channel.invokeMapMethod<String, dynamic>('summary');
      next = data?['status'] as String? ?? next;
      value = data?['count'] as int?;
    } on PlatformException {
      next = 'unavailable';
    } on MissingPluginException {
      next = 'unavailable';
    }
    if (mounted && id == request)
      setState(() {
        status = next;
        count = value;
      });
  }

  Future<void> settings() async {
    try {
      await channel.invokeMethod<void>('settings');
    } on PlatformException {
      if (mounted) setState(() => status = 'unavailable');
    } on MissingPluginException {
      if (mounted) setState(() => status = 'unavailable');
    }
  }

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context)!;
    if (!supported) return Text(words.usageUnsupported);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(words.usageTitle, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Text(words.usageExplain),
        const SizedBox(height: 12),
        if (status == 'loading')
          const LinearProgressIndicator()
        else
          Text(switch (status) {
            'required' => words.usageRequired,
            'granted' => words.usageGranted,
            _ => words.usageUnavailable,
          }),
        if (status == 'granted')
          Text(
            count == null ? words.usageMissing : '${words.usageCount}: $count',
          ),
        if (status != 'loading')
          Wrap(
            children: [
              TextButton(onPressed: settings, child: Text(words.usageSettings)),
              TextButton(onPressed: refresh, child: Text(words.refresh)),
            ],
          ),
      ],
    );
  }
}
