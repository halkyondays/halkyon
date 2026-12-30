import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/feature/news/data/system_notifications.dart';

/// Opens in [router] what each notification of news tapped leads to, over the
/// screen in view; the one that started the app too. One of another person or
/// instance than the one in use opens nothing. On a desktop the window comes
/// to the front, hidden or not.
class const OpensTappedNews({
  required final GoRouter router,
  required final Widget child,
  super.key,
}) extends StatefulWidget {
  @override
  State<OpensTappedNews> createState() => _OpensTappedNewsState();
}

class _OpensTappedNewsState() extends State<OpensTappedNews> {
  StreamSubscription<NewsTap>? _taps;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final person = PersonDependencies.of(context).news?.person;
    if (person != null) {
      final background = Dependencies.of(context).background;
      _taps ??= Dependencies.of(context).news?.system.taps.listen((tap) {
        unawaited(background?.host.open());
        if (tap.person == person) {
          unawaited(widget.router.push(tap.path));
        }
      });
    }
  }

  @override
  void dispose() {
    unawaited(_taps?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
