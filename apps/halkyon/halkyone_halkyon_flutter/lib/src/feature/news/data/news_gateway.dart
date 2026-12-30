import 'package:halkyone_halkyon_client/halkyone_halkyon_client.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feed/data/feed_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feed/model/feed.dart'
    as model;

/// What the instance does for notifications. Tests replace it with a fake.
abstract interface class NewsGateway() {
  /// Has this device woken when there is news, or not.
  Future<void> wake({required bool isOn});

  /// What those the person switched the bell on for posted lately, the latest
  /// first.
  Future<List<model.FeedItem>> posts();
}

/// [NewsGateway] on the instance's `news` endpoint.
class ServerpodNewsGateway(final Client _client) implements NewsGateway {
  @override
  Future<void> wake({required bool isOn}) => _client.news.wake(on: isOn);

  @override
  Future<List<model.FeedItem>> posts() async => [
    for (final item in await _client.news.posts())
      ?ServerpodFeedGateway.itemOf(item),
  ];
}
