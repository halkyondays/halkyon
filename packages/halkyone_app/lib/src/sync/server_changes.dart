import 'package:halkyone_app/src/sync/sync_service.dart';
import 'package:halkyone_base_client/halkyone_base_client.dart' as protocol;

/// The module's stream of changes elsewhere (Halkyon's ADR 0054, D12), as
/// [SyncService] takes it. [onNews] hears of what is nothing to sync: news
/// the instance has for the person (D13), and that it connected, as some may
/// have come before.
ChangeFeed serverChangesOf(
  protocol.Caller base, {
  void Function()? onNews,
}) =>
    () => base.push
        .changes()
        .where((notice) {
          if (notice.news || notice.opened) {
            onNews?.call();
          }
          return !notice.news;
        })
        .map((notice) => notice.opened);
