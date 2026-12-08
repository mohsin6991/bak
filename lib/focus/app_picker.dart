import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../rules/opening_rule.dart';
import '../rules/saved_app_list.dart';
import '../rules/saved_app_list_menu.dart';

/// No apps are selected automatically. Cancel leaves the Focus draft untouched.
class FocusAppPicker extends StatefulWidget {
  const FocusAppPicker({
    super.key,
    required this.initial,
    this.savedLists = const [],
    this.forSavedList = false,
  });

  final Set<String> initial;
  final List<SavedAppList> savedLists;
  final bool forSavedList;

  @override
  State<FocusAppPicker> createState() => _FocusAppPickerState();
}

class _FocusAppPickerState extends State<FocusAppPicker> {
  late final Set<String> selected = {...widget.initial};
  late Future<Map<String, String>?> apps = loadApps();
  bool settingsError = false;

  Future<Map<String, String>?> loadApps() =>
      OpeningRule.channel.invokeMapMethod<String, String>('apps');

  Future<void> openSettings() async {
    try {
      await OpeningRule.channel.invokeMethod<void>('settings');
    } on Exception {
      if (mounted) setState(() => settingsError = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context)!;
    return FutureBuilder<Map<String, String>?>(
      future: apps,
      builder: (context, snapshot) {
        final available = snapshot.data ?? const <String, String>{};
        final entries = available.entries.toList()
          ..sort(
            (a, b) => a.value.toLowerCase().compareTo(b.value.toLowerCase()),
          );
        final physicalSelection = selected.intersection(available.keys.toSet());
        return AlertDialog(
          title: Text(
            widget.forSavedList
                ? words.appListChooseApps
                : words.focusBlockPick,
          ),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!widget.forSavedList) ...[
                Text(words.focusBlockConsent),
                TextButton(
                  onPressed: openSettings,
                  child: Text(words.consentRule),
                ),
                if (settingsError) Text(words.focusBlockError),
              ],
              if (snapshot.connectionState != ConnectionState.done)
                Text(words.checking)
              else if (snapshot.hasError || snapshot.data == null)
                TextButton(
                  onPressed: () => setState(() => apps = loadApps()),
                  child: Text(words.retry),
                )
              else if (entries.isEmpty)
                Text(words.noApps)
              else ...[
                if (widget.savedLists.isNotEmpty)
                  SavedAppListMenu(
                    lists: widget.savedLists,
                    available: available.keys.toSet(),
                    onApply: (apps) => setState(() {
                      selected
                        ..clear()
                        ..addAll(apps);
                    }),
                  ),
                for (final app in entries)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(app.value),
                    value: selected.contains(app.key),
                    onChanged: (value) => setState(() {
                      if (value == true) {
                        selected.add(app.key);
                      } else {
                        selected.remove(app.key);
                      }
                    }),
                  ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(words.cancel),
            ),
            FilledButton(
              onPressed:
                  snapshot.data == null ||
                      (widget.forSavedList && physicalSelection.isEmpty)
                  ? null
                  : () => Navigator.pop(context, physicalSelection),
              child: Text(
                widget.forSavedList ? words.appListSave : words.focusBlockDone,
              ),
            ),
          ],
        );
      },
    );
  }
}
