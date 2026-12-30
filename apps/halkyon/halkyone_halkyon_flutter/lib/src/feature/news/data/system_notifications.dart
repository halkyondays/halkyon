import 'package:halkyone_halkyon_flutter/src/feature/news/model/news.dart';

/// A notification tapped: whose it was, and where in the app it leads.
typedef NewsTap = ({String person, String path});

/// The system's notifications of news. Tests replace it with a fake.
abstract interface class SystemNotifications() {
  /// Shows [news] of [person], in place of what was shown of the same;
  /// [channel] names their kind where the system lists it.
  Future<void> show(
    News news, {
    required String person,
    required String channel,
  });

  /// Takes back the notification [id], if it still shows.
  Future<void> cancel(int id);

  /// The notifications tapped: the one that started the app first, to
  /// whoever listens first.
  Stream<NewsTap> get taps;

  /// Whether the app may show any now.
  Future<bool> isAllowed();

  /// Asks the person to let it, where the system asks; whether it may.
  Future<bool> ask();

  /// Opens the system's notification settings of the app, where it has any.
  Future<void> openSettings();
}
