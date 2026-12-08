import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import 'saved_app_list.dart';

/// Applies a copy to the current draft. Edits to a list never change a rule
/// or session that already used it.
class SavedAppListMenu extends StatelessWidget {
  const SavedAppListMenu({
    super.key,
    required this.lists,
    required this.available,
    required this.onApply,
  });

  final List<SavedAppList> lists;
  final Set<String> available;
  final ValueChanged<Set<String>> onApply;

  @override
  Widget build(BuildContext context) {
    if (lists.isEmpty) return const SizedBox.shrink();
    final words = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PopupMenuButton<SavedAppList>(
          tooltip: words.appListUse,
          onSelected: (entry) => onApply(entry.availableAmong(available)),
          itemBuilder: (_) => [
            for (final entry in lists)
              PopupMenuItem(
                value: entry,
                enabled: entry.availableAmong(available).isNotEmpty,
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(entry.name),
                  subtitle: Text(
                    words.appListAvailable(
                      entry.availableAmong(available).length,
                      entry.apps.length,
                    ),
                  ),
                ),
              ),
          ],
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: [
                const Icon(Icons.playlist_add_check),
                const SizedBox(width: 8),
                Expanded(child: Text(words.appListUse)),
                const Icon(Icons.arrow_drop_down),
              ],
            ),
          ),
        ),
        Text(words.appListReplacesDraft),
      ],
    );
  }
}
