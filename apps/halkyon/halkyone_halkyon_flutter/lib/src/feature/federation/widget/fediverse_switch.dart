import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/feature/federation/bloc/federation_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/federation/widget/followers_screen.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The switch for being visible in the fediverse, of the [FederationBloc]
/// above it, and while it is on the row leading to their followers; nothing
/// where the instance doesn't offer it. Switching it on asks first: it fixes
/// the person's handle, and what other servers got, nobody here can take
/// back.
class const FediverseSwitch({super.key}) extends StatelessWidget {
  Future<void> _choose(BuildContext context, bool visible) async {
    final l10n = AppLocalizations.of(context);
    final bloc = context.read<FederationBloc>();
    if (visible &&
        !await confirmDestructiveAction(
          context,
          title: l10n.fediverseAskTitle,
          message: l10n.fediverseAsk,
          confirmLabel: l10n.fediverseAskConfirm,
        )) {
      return;
    }
    bloc.add(FederationEventChosen(visible: visible));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocConsumer<FederationBloc, FederationState>(
      listenWhen: (before, after) => !before.hasFailed && after.hasFailed,
      listener: (context, state) => ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.fediverseFailed))),
      builder: (context, state) {
        final visibility = state.visibility;
        if (!visibility.isOffered) {
          return const SizedBox.shrink();
        }
        final address = visibility.address;
        final choice = SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.fediverseVisible),
          subtitle: switch (address) {
            null => Text(l10n.fediverseNeedsProfile),
            final address when visibility.isOn => Text(address),
            _ => null,
          },
          value: visibility.isOn,
          onChanged: state.isBusy || (address == null && !visibility.isOn)
              ? null
              : (visible) => _choose(context, visible),
        );
        return Column(
          children: [
            choice,
            if (visibility.isOn)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.fediverseFollowers),
                trailing: const Icon(LucideIcons.chevronRight),
                onTap: () => unawaited(showFollowersScreen(context)),
              ),
          ],
        );
      },
    );
  }
}
