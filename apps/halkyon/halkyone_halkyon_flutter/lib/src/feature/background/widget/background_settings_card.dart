import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Whether Halkyon goes on running once its window is closed, and whether it
/// starts with the computer (ADR 0054, D13), both off at first; with [below]
/// after it. Nothing but on a desktop.
class const BackgroundSettingsCard({
  final double below = 0,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final background = Dependencies.of(context).background;
    if (background == null) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: below),
      child: SectionCard(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: ListenableBuilder(
          listenable: background,
          builder: (context, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionTitle(
                l10n.backgroundTitle,
                help: [
                  (name: l10n.backgroundSwitch, text: l10n.backgroundHelp),
                ],
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.backgroundSwitch),
                value: background.isOn,
                onChanged: (isOn) => unawaited(background.switchTo(isOn: isOn)),
              ),
              if (background.isOn && !background.hasIcon)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    defaultTargetPlatform == TargetPlatform.linux
                        ? l10n.backgroundNoIconLinux
                        : l10n.backgroundNoIcon,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              if (background.isOn)
                if (background.startsAtLogin case final starts?)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.backgroundAtLogin),
                    // Without its icon the window would have to show.
                    value: starts,
                    onChanged: background.hasIcon || starts
                        ? (starts) => unawaited(
                            background.startAtLogin(starts: starts),
                          )
                        : null,
                  ),
            ],
          ),
        ),
      ),
    );
  }
}
