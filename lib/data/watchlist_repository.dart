import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'models/watchlist.dart';
import 'providers.dart';
import 'stocks.dart';

const int kMaxWatchlistName = 24;

final watchlistsProvider =
    NotifierProvider<WatchlistsNotifier, List<Watchlist>>(WatchlistsNotifier.new);

/// Id of the watchlist tab currently open.
final selectedWatchlistProvider =
    NotifierProvider<SelectedWatchlistNotifier, String?>(SelectedWatchlistNotifier.new);

class SelectedWatchlistNotifier extends Notifier<String?> {
  @override
  String? build() {
    final lists = ref.read(watchlistsProvider);
    return lists.isEmpty ? null : lists.first.id;
  }

  void select(String? id) => state = id;
}

class WatchlistsNotifier extends Notifier<List<Watchlist>> {
  static const _storageKey = 'watchlists.v1';

  @override
  List<Watchlist> build() {
    final raw = ref.read(prefsProvider).getString(_storageKey);
    if (raw == null) return [_defaultList()];
    try {
      final decoded = (jsonDecode(raw) as List)
          .map((e) => Watchlist.fromJson(e as Map<String, dynamic>))
          .map((w) => w.copyWith(symbols: w.symbols.where(isKnownSymbol).toSet().toList()))
          .toList();
      return decoded;
    } catch (e) {
      debugPrint('Corrupt watchlist data, resetting: $e');
      return [_defaultList()];
    }
  }

  Watchlist _defaultList() => Watchlist(
        id: _newId(),
        name: 'Watchlist 1',
        symbols: const ['RELIANCE', 'TCS', 'HDFCBANK', 'INFY', 'SBIN'],
      );

  String _newId() => DateTime.now().microsecondsSinceEpoch.toString();

  String? validateName(String name, {String? exceptId}) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'Name cannot be empty';
    if (trimmed.length > kMaxWatchlistName) return 'Keep it under $kMaxWatchlistName characters';
    final clash = state.any((w) => w.id != exceptId && w.name.toLowerCase() == trimmed.toLowerCase());
    if (clash) return 'A watchlist with this name exists';
    return null;
  }

  String create(String name) {
    final list = Watchlist(id: _newId(), name: name.trim(), symbols: const []);
    _set([...state, list]);
    return list.id;
  }

  void rename(String id, String name) => _update(id, (w) => w.copyWith(name: name.trim()));

  void delete(String id) => _set(state.where((w) => w.id != id).toList());

  void addSymbol(String id, String symbol) {
    if (!isKnownSymbol(symbol)) return;
    _update(id, (w) => w.symbols.contains(symbol) ? w : w.copyWith(symbols: [...w.symbols, symbol]));
  }

  void removeSymbol(String id, String symbol) =>
      _update(id, (w) => w.copyWith(symbols: w.symbols.where((s) => s != symbol).toList()));

  void insertSymbol(String id, String symbol, int index) => _update(id, (w) {
        if (w.symbols.contains(symbol)) return w;
        final next = [...w.symbols]..insert(index.clamp(0, w.symbols.length), symbol);
        return w.copyWith(symbols: next);
      });

  /// Moves the symbol at [from] so it ends up at [to] (index after removal).
  void move(String id, int from, int to) => _update(id, (w) {
        if (from < 0 || from >= w.symbols.length) return w;
        final next = [...w.symbols];
        final symbol = next.removeAt(from);
        next.insert(to.clamp(0, next.length), symbol);
        return w.copyWith(symbols: next);
      });

  void _update(String id, Watchlist Function(Watchlist) change) =>
      _set([for (final w in state) w.id == id ? change(w) : w]);

  void _set(List<Watchlist> next) {
    state = next;
    ref.read(prefsProvider).setString(_storageKey, jsonEncode(next.map((w) => w.toJson()).toList()));
  }
}
