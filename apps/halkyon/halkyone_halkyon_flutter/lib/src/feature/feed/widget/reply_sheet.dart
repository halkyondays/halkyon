import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/feature/discussion/widget/comment_sheet.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feed/bloc/reply_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feed/model/feed.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feed/widget/feed_texts.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Has the person answer [post], another server's, or with [comment] that
/// reply to it; returns the reply once it is sent, null where they leave it.
/// What they typed stays until then.
Future<FeedReply?> showReplySheet(
  BuildContext context,
  FeedItem post, {
  FeedComment? comment,
}) {
  final feed = PersonDependencies.of(context).feed;
  return showAdaptiveSheet<FeedReply>(
    context,
    builder: (context) => BlocProvider(
      create: (context) => ReplyCubit(feed, post, comment),
      child: const _ReplySheet(),
    ),
  );
}

class const _ReplySheet() extends StatefulWidget {
  @override
  State<_ReplySheet> createState() => _ReplySheetState();
}

class _ReplySheetState() extends State<_ReplySheet> {
  final _text = TextEditingController();

  @override
  void initState() {
    super.initState();
    _text.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = _text.text.trim();
    return BlocConsumer<ReplyCubit, ReplyState>(
      listenWhen: (before, after) => after.sent != null,
      listener: (context, state) => Navigator.of(context).pop(state.sent),
      builder: (context, state) => SheetScaffold(
        title: l10n.feedReply,
        body: TextField(
          controller: _text,
          autofocus: true,
          minLines: 2,
          maxLines: 6,
          maxLength: maxCommentLength,
          buildCounter: nearLimitCounter,
          decoration: InputDecoration(
            border: const OutlineInputBorder(),
            helperText: l10n.feedReplyHelp,
            helperMaxLines: 3,
            errorText: switch (state.problem) {
              final problem? => feedProblemText(l10n, problem),
              null => null,
            },
            errorMaxLines: 3,
          ),
        ),
        footer: Align(
          alignment: AlignmentDirectional.centerEnd,
          child: FilledButton(
            onPressed: text.isEmpty || state.isBusy
                ? null
                : () => unawaited(context.read<ReplyCubit>().send(text)),
            child: Text(l10n.discussionPost),
          ),
        ),
      ),
    );
  }
}
