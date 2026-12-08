import 'package:flutter/material.dart';

import '../focus/app_picker.dart';
import '../focus/book.dart';
import '../l10n/app_localizations.dart';
import 'saved_app_list.dart';

class SavedAppListsPage extends StatefulWidget {
  const SavedAppListsPage({super.key, required this.book});

  final FocusBook book;

  @override
  State<SavedAppListsPage> createState() => _SavedAppListsPageState();
}

class _SavedAppListsPageState extends State<SavedAppListsPage> {
  bool busy = false;

  Future<void> edit([SavedAppList? list]) async {
    if (busy) return;
    setState(() => busy = true);
    final words = AppLocalizations.of(context)!;
    try {
      final form = GlobalKey<FormState>();
      var name = list?.name ?? '';
      final entered = await showDialog<String>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: Text(list == null ? words.appListNew : words.appListEdit),
          content: Form(
            key: form,
            child: TextFormField(
              initialValue: name,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              maxLength: 40,
              decoration: InputDecoration(labelText: words.appListName),
              onChanged: (value) => name = value,
              validator: (value) {
                final trimmed = value?.trim() ?? '';
                if (trimmed.isEmpty) return words.appListNameRequired;
                if (!widget.book.canNameAppList(trimmed, except: list?.id)) {
                  return words.appListNameUsed;
                }
                return null;
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: Text(words.cancel),
            ),
            FilledButton(
              onPressed: () {
                if (form.currentState?.validate() == true) {
                  Navigator.pop(dialog, name.trim());
                }
              },
              child: Text(words.appListChooseApps),
            ),
          ],
        ),
      );
      if (!mounted || entered == null) return;
      final apps = await showDialog<Set<String>>(
        context: context,
        builder: (_) =>
            FocusAppPicker(initial: list?.apps ?? const {}, forSavedList: true),
      );
      if (mounted && apps != null) {
        setState(() => widget.book.saveAppList(entered, apps, id: list?.id));
      }
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(words.appListWriteError)));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> delete(SavedAppList list) async {
    if (busy) return;
    setState(() => busy = true);
    final words = AppLocalizations.of(context)!;
    try {
      final yes = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: Text(words.appListDeleteTitle(list.name)),
          content: Text(words.appListNoChanges),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: Text(words.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: Text(words.appListDelete),
            ),
          ],
        ),
      );
      if (mounted && yes == true) {
        setState(() => widget.book.deleteAppList(list.id));
      }
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(words.appListWriteError)));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context)!;
    final lists = widget.book.savedAppLists;
    return Scaffold(
      appBar: AppBar(title: Text(words.appListsTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(words.appListNoChanges),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: busy || lists.length >= FocusBook.savedAppListLimit
                  ? null
                  : () => edit(),
              icon: const Icon(Icons.add),
              label: Text(words.appListNew),
            ),
            if (lists.length >= FocusBook.savedAppListLimit)
              Text(words.appListLimit(FocusBook.savedAppListLimit)),
            if (lists.isEmpty) Text(words.appListEmpty),
            for (final list in lists)
              Card(
                child: ListTile(
                  title: Text(list.name),
                  subtitle: Text(words.appListCount(list.apps.length)),
                  onTap: busy ? null : () => edit(list),
                  trailing: IconButton(
                    tooltip: words.appListDeleteNamed(list.name),
                    onPressed: busy ? null : () => delete(list),
                    icon: const Icon(Icons.delete_outline),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
