import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../data/models/watchlist.dart';
import '../../data/watchlist_repository.dart';
import '../common/empty_state.dart';
import '../common/quote_row.dart';
import '../ticket/order_ticket_screen.dart';
import 'name_dialog.dart';
import 'stock_picker.dart';

class WatchlistScreen extends ConsumerWidget {
  const WatchlistScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lists = ref.watch(watchlistsProvider);
    final selectedId = ref.watch(selectedWatchlistProvider);
    final selected = lists.where((w) => w.id == selectedId).firstOrNull ?? lists.firstOrNull;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Watchlist'),
        actions: [
          if (selected != null)
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert),
              onSelected: (v) => switch (v) {
                'new' => _create(context, ref),
                'rename' => _rename(context, ref, selected),
                'delete' => _delete(context, ref, selected),
                _ => null,
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'new', child: Text('New watchlist')),
                PopupMenuItem(value: 'rename', child: Text('Rename')),
                PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
            ),
        ],
        bottom: lists.isEmpty
            ? null
            : PreferredSize(
                preferredSize: const Size.fromHeight(40),
                child: _ListTabs(
                  lists: lists,
                  selectedId: selected?.id,
                  onSelect: (id) => ref.read(selectedWatchlistProvider.notifier).select(id),
                  onAdd: () => _create(context, ref),
                  onLongPress: (w) => _showListActions(context, ref, w),
                ),
              ),
      ),
      body: selected == null
          ? EmptyState(
              icon: Icons.list_alt_outlined,
              title: 'No watchlists',
              message: 'Create a watchlist to track stocks you care about.',
              action: OutlinedButton(onPressed: () => _create(context, ref), child: const Text('Create watchlist')),
            )
          : _WatchlistBody(list: selected),
    );
  }

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    final notifier = ref.read(watchlistsProvider.notifier);
    final name = await showNameDialog(
      context,
      title: 'New watchlist',
      initial: 'Watchlist ${ref.read(watchlistsProvider).length + 1}',
      validate: notifier.validateName,
    );
    if (name == null) return;
    final id = notifier.create(name);
    ref.read(selectedWatchlistProvider.notifier).select(id);
  }

  Future<void> _rename(BuildContext context, WidgetRef ref, Watchlist list) async {
    final notifier = ref.read(watchlistsProvider.notifier);
    final name = await showNameDialog(
      context,
      title: 'Rename watchlist',
      initial: list.name,
      validate: (v) => notifier.validateName(v, exceptId: list.id),
    );
    if (name != null) notifier.rename(list.id, name);
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, Watchlist list) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete "${list.name}"?'),
        content: Text(list.symbols.isEmpty
            ? 'This watchlist is empty.'
            : 'It has ${list.symbols.length} stock${list.symbols.length == 1 ? '' : 's'}. This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.sell),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final lists = ref.read(watchlistsProvider);
    final index = lists.indexWhere((w) => w.id == list.id);
    ref.read(watchlistsProvider.notifier).delete(list.id);
    final remaining = ref.read(watchlistsProvider);
    ref
        .read(selectedWatchlistProvider.notifier)
        .select(remaining.isEmpty ? null : remaining[(index - 1).clamp(0, remaining.length - 1)].id);
  }

  void _showListActions(BuildContext context, WidgetRef ref, Watchlist list) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(list.name, style: const TextStyle(fontWeight: FontWeight.w500)),
              subtitle: Text('${list.symbols.length} stocks'),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Rename'),
              onTap: () {
                Navigator.pop(sheet);
                _rename(context, ref, list);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: AppColors.sell),
              title: const Text('Delete', style: TextStyle(color: AppColors.sell)),
              onTap: () {
                Navigator.pop(sheet);
                _delete(context, ref, list);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ListTabs extends StatelessWidget {
  const _ListTabs({
    required this.lists,
    required this.selectedId,
    required this.onSelect,
    required this.onAdd,
    required this.onLongPress,
  });

  final List<Watchlist> lists;
  final String? selectedId;
  final ValueChanged<String> onSelect;
  final VoidCallback onAdd;
  final ValueChanged<Watchlist> onLongPress;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.divider))),
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        children: [
          for (final w in lists)
            InkWell(
              onTap: () => onSelect(w.id),
              onLongPress: () => onLongPress(w),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: w.id == selectedId ? AppColors.accent : Colors.transparent,
                      width: 2,
                    ),
                  ),
                ),
                child: Text(
                  w.name,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: w.id == selectedId ? AppColors.accent : AppColors.muted,
                    fontWeight: w.id == selectedId ? FontWeight.w500 : FontWeight.w400,
                  ),
                ),
              ),
            ),
          IconButton(
            tooltip: 'New watchlist',
            onPressed: onAdd,
            icon: const Icon(Icons.add, size: 20, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

class _WatchlistBody extends ConsumerWidget {
  const _WatchlistBody({required this.list});
  final Watchlist list;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(watchlistsProvider.notifier);
    return Column(
      children: [
        _SearchBar(
          count: list.symbols.length,
          onTap: () => showStockPicker(context, watchlistId: list.id),
        ),
        const Divider(),
        Expanded(
          child: list.symbols.isEmpty
              ? EmptyState(
                  icon: Icons.bookmark_border,
                  title: 'Nothing here yet',
                  message: 'Use the search bar above to add stocks to "${list.name}".',
                )
              : ReorderableListView.builder(
                  buildDefaultDragHandles: false,
                  itemCount: list.symbols.length,
                  onReorderItem: (from, to) => notifier.move(list.id, from, to),
                  footer: const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'Hold and drag to reorder · swipe left to remove',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 11.5, color: AppColors.muted),
                    ),
                  ),
                  itemBuilder: (context, i) {
                    final symbol = list.symbols[i];
                    // Keyed by watchlist+symbol so row state (and its price
                    // subscription) moves with the symbol when reordered.
                    return _WatchlistItem(
                      key: ValueKey('${list.id}/$symbol'),
                      index: i,
                      symbol: symbol,
                      onRemove: () {
                        notifier.removeSymbol(list.id, symbol);
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(SnackBar(
                            content: Text('$symbol removed'),
                            duration: const Duration(seconds: 3),
                            action: SnackBarAction(
                              label: 'Undo',
                              onPressed: () => notifier.insertSymbol(list.id, symbol, i),
                            ),
                          ));
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _WatchlistItem extends StatelessWidget {
  const _WatchlistItem({super.key, required this.index, required this.symbol, required this.onRemove});

  final int index;
  final String symbol;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return ReorderableDelayedDragStartListener(
      index: index,
      child: Dismissible(
        key: ValueKey('dismiss/$symbol'),
        direction: DismissDirection.endToStart,
        onDismissed: (_) => onRemove(),
        background: Container(
          color: AppColors.sell,
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 20),
          child: const Text('Remove', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w500)),
        ),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(bottom: BorderSide(color: AppColors.divider)),
          ),
          child: QuoteRow(symbol: symbol, onTap: () => openOrderTicket(context, symbol)),
        ),
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({required this.count, required this.onTap});
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              const Icon(Icons.search, size: 18, color: AppColors.muted),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Search & add stocks',
                  style: TextStyle(color: AppColors.muted, fontSize: 13.5),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  '$count/10',
                  style: numStyle.copyWith(color: AppColors.secondary, fontSize: 11, fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
