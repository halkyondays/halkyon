import 'dart:async';

import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/feature/news/data/news_switch.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Whether this device notifies the person of news (ADR 0054, D13): the
/// switch, off at first, and what still keeps notifications from coming;
/// with [below] after it. Nothing on a device that has none, as in a browser.
class const NewsSettingsCard({
  /// The person's registration for pushes, which wakes the closed app; none
  /// where the app has none.
  final PushRegistrar? push,
  final double below = 0,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final news = Dependencies.of(context).news;
    if (news == null) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: below),
      child: SectionCard(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: ListenableBuilder(
          listenable: Listenable.merge([
            news,
            push?.wake,
            push?.instancePushes,
          ]),
          builder: (context, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionTitle(
                l10n.newsTitle,
                help: [(name: l10n.newsSwitch, text: l10n.newsHelp)],
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.newsSwitch),
                value: news.isOn,
                onChanged: (isOn) => unawaited(news.switchTo(isOn: isOn)),
              ),
              if (news.isOn) ..._missing(context, l10n, news),
            ],
          ),
        ),
      ),
    );
  }

  /// What keeps notifications from coming, or from coming while the app is
  /// closed.
  List<Widget> _missing(
    BuildContext context,
    AppLocalizations l10n,
    NewsSwitch news,
  ) {
    final theme = Theme.of(context);
    Widget text(String text) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
    if (!news.isAllowed) {
      return [
        text(l10n.newsNotAllowed),
        TextButton.icon(
          onPressed: () => unawaited(news.system.openSettings()),
          icon: const Icon(LucideIcons.settings),
          label: Text(l10n.newsOpenSettings),
        ),
      ];
    }
    return switch (push) {
      null => [text(l10n.newsWhileRunning)],
      final push when push.instancePushes.value == false => [
        text(l10n.newsWhileOpen),
      ],
      final push when !push.wake.ready => [
        text(
          l10n.newsNeedsSync(
            HalkyonAppLocalizations.of(context).pushWhileClosed,
          ),
        ),
      ],
      _ => const [],
    };
  }
}
