import 'package:halkyone_halkyon_core/feature/feedback/model/feedback.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/discussion/model/discussion.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feed/model/feed.dart';
import 'package:halkyone_halkyon_flutter/src/feature/news/model/news.dart';

/// Reads what is new for the person now, in words: in their discussions,
/// among the reports and suggestions, and of those they follow with the bell
/// on.
class NewsReader({
  /// The person's inbox: discussions, and reports and suggestions.
  required final Future<List<DiscussionSummary>> Function() _discussions,
  required final Future<List<FeedbackThread>> Function() _feedback,

  /// What those they follow with the bell on posted.
  required final Future<List<FeedItem>> Function() _posts,
}) {
  /// Everything new; throws where the instance doesn't answer.
  Future<List<News>> read(AppLocalizations l10n) async {
    final (discussions, threads, posts) = await (
      _discussions(),
      _feedback(),
      _posts(),
    ).wait;
    return [
      for (final discussion in discussions)
        if (discussion.unseen) _discussion(l10n, discussion),
      for (final thread in threads)
        if (thread.unseen) _thread(l10n, thread),
      for (final post in posts) _post(l10n, post),
    ];
  }

  static News _discussion(AppLocalizations l10n, DiscussionSummary it) => News(
    key: 'discussion/${it.questionId}',
    mark: (it.newsAt ?? it.createdAt).toUtc().toIso8601String(),
    isDated: true,
    title: it.title,
    body: !it.mine && (it.newsAt ?? it.createdAt) == it.createdAt
        ? l10n.newsQuestion(it.studysetTitle)
        : l10n.newsAnswers(it.studysetTitle),
    path: RoutePaths.discussion(it.publicId, it.questionId),
  );

  static News _thread(AppLocalizations l10n, FeedbackThread it) {
    final isReport = it.kind == FeedbackKind.report;
    final theirs = it.messages.where((each) => each.fromAuthor != it.forMe);
    return News(
      key: 'feedback/${it.threadId}',
      mark: '${it.messages.length} ${it.status.name}',
      title: switch (it.status) {
        _ when it.forMe && it.messages.isEmpty =>
          isReport
              ? l10n.newsReport(it.studysetTitle)
              : l10n.newsSuggestion(it.studysetTitle),
        FeedbackStatus.accepted when it.mine => l10n.newsAccepted(
          it.studysetTitle,
        ),
        FeedbackStatus.declined when it.mine => l10n.newsDeclined(
          it.studysetTitle,
        ),
        FeedbackStatus.closed when it.mine => l10n.newsClosed(
          it.studysetTitle,
        ),
        _ =>
          isReport
              ? l10n.newsReportReply(it.studysetTitle)
              : l10n.newsSuggestionReply(it.studysetTitle),
      },
      body: _cut(theirs.lastOrNull?.body ?? it.body),
      path: RoutePaths.inboxAt(it.threadId),
    );
  }

  static News _post(AppLocalizations l10n, FeedItem it) => News(
    key: 'post/${it.id}',
    mark: '',
    title: it.by?.name ?? it.through.firstOrNull ?? it.studysetTitle,
    body: switch (it.kind) {
      FeedItemKind.release => l10n.newsRelease(it.title, it.version ?? 1),
      _ => _cut(
        [
          it.title,
          it.content?.plainText ?? '',
        ].where((text) => text.trim().isNotEmpty).join('\n'),
      ),
    },
    path: switch (it) {
      FeedItem(:final publicId?, :final questionId?) => RoutePaths.discussion(
        publicId,
        questionId,
      ),
      _ => RoutePaths.feed,
    },
  );

  /// As much of [text] as a notification shows opened out.
  static String _cut(String text) {
    final whole = text.trim();
    return whole.runes.length <= 300
        ? whole
        : '${String.fromCharCodes(whole.runes.take(300))}…';
  }
}
