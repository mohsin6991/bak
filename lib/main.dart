import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'focus/book.dart';
import 'shell.dart';
import 'l10n/app_localizations.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BakApp());
}

Future<FocusBook> openBook() async {
  final directory = await getApplicationSupportDirectory();
  final file = File('${directory.path}/sessions-v1.json');
  final pending = File('${file.path}.tmp');
  final origin = DateTime.now().millisecondsSinceEpoch;
  final clock = Stopwatch()..start();
  return FocusBook(
    (value) {
      pending.writeAsStringSync(value, flush: true);
      pending.renameSync(file.path);
    },
    now: () => origin + clock.elapsedMilliseconds,
    stored: await file.exists() ? await file.readAsString() : null,
  );
}

class BakApp extends StatefulWidget {
  const BakApp({super.key, this.book});
  final FocusBook? book;
  @override
  State<BakApp> createState() => _BakAppState();
}

class _BakAppState extends State<BakApp> {
  late Future<FocusBook> source = widget.book == null
      ? openBook()
      : Future.value(widget.book);
  ThemeData theme(Brightness brightness) => ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xff397657),
      brightness: brightness,
    ),
    useMaterial3: true,
  );
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'BAK',
    theme: theme(Brightness.light),
    darkTheme: theme(Brightness.dark),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: FutureBuilder<FocusBook>(
      future: source,
      builder: (context, snapshot) {
        final labels = AppLocalizations.of(context)!;
        if (snapshot.hasError)
          return Scaffold(
            body: SafeArea(
              child: Column(
                children: [
                  Text(labels.error),
                  TextButton(
                    onPressed: () => setState(() => source = openBook()),
                    child: Text(labels.retry),
                  ),
                ],
              ),
            ),
          );
        if (!snapshot.hasData)
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        return BakShell(book: snapshot.requireData);
      },
    ),
  );
}
