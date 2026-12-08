import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'feed/market_feed.dart';

/// Overridden in main() once SharedPreferences has loaded.
final prefsProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('prefsProvider must be overridden'),
);

final marketFeedProvider = Provider<MarketFeed>((ref) {
  final feed = MarketFeed()..start();
  ref.onDispose(feed.dispose);
  return feed;
});
