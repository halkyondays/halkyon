import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/federation/bloc/federation_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The way to what those the person follows posted; nothing where the
/// instance doesn't federate.
class const FeedButton({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) =>
        FederationBloc(PersonDependencies.of(context).federation)
          ..add(const FederationEventStarted()),
    child: BlocBuilder<FederationBloc, FederationState>(
      builder: (context, state) => state.visibility.isOffered
          ? IconButton(
              tooltip: AppLocalizations.of(context).feedTitle,
              icon: const Icon(LucideIcons.rss),
              onPressed: () => unawaited(context.push(RoutePaths.feed)),
            )
          : const SizedBox.shrink(),
    ),
  );
}
