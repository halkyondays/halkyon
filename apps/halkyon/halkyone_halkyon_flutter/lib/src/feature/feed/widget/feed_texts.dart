import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feed/model/feed.dart';

/// Why somebody can't be followed, in words.
String feedProblemText(AppLocalizations l10n, FeedProblem problem) =>
    switch (problem) {
      FeedProblem.failed => l10n.fediverseFailed,
      FeedProblem.notVisible => l10n.feedNotVisible,
      FeedProblem.notFound => l10n.feedNotFound,
      FeedProblem.notReached => l10n.feedNotReached,
      FeedProblem.own => l10n.feedOwn,
      FeedProblem.tooMany => l10n.feedTooMany,
      FeedProblem.tooOften => l10n.feedTooOften,
    };
