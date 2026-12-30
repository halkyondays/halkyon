import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_companion/sent_passage.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/companion/data/sent_passages.dart';
import 'package:halkyone_halkyon_flutter/src/companion/data/web_app_address.dart';
import 'package:halkyone_halkyon_flutter/src/companion/widget/companion_panel.dart';
import 'package:halkyone_halkyon_flutter/src/companion/widget/companion_settings_screen.dart';
import 'package:halkyone_halkyon_flutter/src/companion/widget/reading_place.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// The reading companion's page (Halkyon's ADR 0047, D13): what is written
/// beside the page text is sent from, for the studyset the person reads for
/// ([ReadingPlace], step 4a); Settings behind the cogs.
class const CompanionHome({super.key}) extends StatefulWidget {
  @override
  State<CompanionHome> createState() => _CompanionHomeState();
}

class _CompanionHomeState() extends State<CompanionHome> {
  final _clips = SentClips();
  StreamSubscription<SentPassage>? _sent;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sent ??= context.read<SentPassages>().sent.listen(_clips.add);
  }

  @override
  void dispose() {
    unawaited(_sent?.cancel());
    _clips.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.appTitle),
        actions: [
          const _OpenInWebApp(),
          IconButton(
            tooltip: l10n.settingsTitle,
            icon: const Icon(LucideIcons.settings),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (context) => const CompanionSettingsScreen(),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _FirstSyncLine(),
          Expanded(child: ReadingPlace(clips: _clips, showsPosts: true)),
        ],
      ),
    );
  }
}

/// While this browser's first sync still runs, a line saying more is on its
/// way, so that the studysets shown so far don't look like all there are
/// (Halkyon's ADR 0047, D18, P6).
class const _FirstSyncLine() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final sync = PersonDependencies.of(context).sync;
    return StreamBuilder(
      stream: sync.statusChanges,
      initialData: sync.status,
      builder: (context, snapshot) {
        if (snapshot.requireData.syncedHere) {
          return const SizedBox.shrink();
        }
        final theme = Theme.of(context);
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Text(
            AppLocalizations.of(context).companionStillArriving,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        );
      },
    );
  }
}

/// *Open in the web app*: the chosen studyset there, or its library, in a
/// tab of its own, for all the companion doesn't keep (Halkyon's ADR 0047,
/// D18, P4). Shown only where the instance serves a web app.
class const _OpenInWebApp() extends StatefulWidget {
  @override
  State<_OpenInWebApp> createState() => _OpenInWebAppState();
}

class _OpenInWebAppState() extends State<_OpenInWebApp> {
  late final _address = Dependencies.of(context).webAppAddress.address;

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _address,
    builder: (context, snapshot) {
      final app = snapshot.data;
      if (app == null) {
        return const SizedBox.shrink();
      }
      return IconButton(
        tooltip: AppLocalizations.of(context).companionOpenInWebApp,
        icon: const Icon(LucideIcons.externalLink),
        onPressed: () => unawaited(
          launchUrl(
            WebAppAddress.linkOf(
              app,
              studysetId: PersonDependencies.of(context).chosenStudyset.id,
            ),
            webOnlyWindowName: '_blank',
          ),
        ),
      );
    },
  );
}
