import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:zto_trade_clone/core/presentation/design_system/design_system.dart';
import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';
import 'package:zto_trade_clone/features/market/presentation/widgets/stock_row.dart';
import 'package:zto_trade_clone/features/watchlist/domain/entity/watchlist.dart';
import 'package:zto_trade_clone/core/domain/result.dart';
import 'package:zto_trade_clone/features/watchlist/domain/entity/watchlist_edit.dart';
import 'package:zto_trade_clone/features/watchlist/domain/entity/watchlist_failure.dart';
import 'package:zto_trade_clone/features/watchlist/domain/entity/watchlist_name.dart';
import 'package:zto_trade_clone/features/watchlist/domain/usecase/edit_watchlist.dart';
import 'package:zto_trade_clone/features/watchlist/presentation/bloc/watchlists_bloc.dart';
import 'package:zto_trade_clone/features/watchlist/presentation/bloc/watchlists_event.dart';
import 'package:zto_trade_clone/features/watchlist/presentation/bloc/watchlists_state.dart';

import '../widgets/stock_picker.dart';

class WatchlistsPage extends StatefulWidget {
  const WatchlistsPage({super.key});
  @override
  State<WatchlistsPage> createState() => _WatchlistsPageState();
}

class _WatchlistsPageState extends State<WatchlistsPage> {
  int? editingId;
  final tabs = ScrollController();
  @override
  void dispose() {
    tabs.dispose();
    super.dispose();
  }

  Future<void> _name(BuildContext context, [Watchlist? list]) async {
    final bloc = context.read<WatchlistsBloc>();
    var value = list?.name.value ?? '';
    final result = await showDialog<WatchlistName>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, refresh) {
          final checked = checkWatchlistName(
            value,
            bloc.state.lists,
            renaming: list?.id,
          );
          final name = switch (checked) {
            Ok(value: final name) => name,
            Err() => null,
          };
          // An empty field only disables Save; it is not an error yet.
          final problem = switch (checked) {
            Err(failure: WatchlistFailure.emptyName) => null,
            Err(:final failure) => failure.message,
            Ok() => null,
          };
          return AlertDialog(
            title: Text(list == null ? 'New watchlist' : 'Rename watchlist'),
            content: TextFormField(
              autofocus: true,
              initialValue: list?.name.value,
              maxLength: WatchlistName.maxLength,
              onChanged: (v) => refresh(() => value = v),
              decoration: InputDecoration(
                labelText: 'Watchlist name',
                errorText: problem,
              ),
              onFieldSubmitted: (_) {
                if (name != null) Navigator.pop(c, name);
              },
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: name == null ? null : () => Navigator.pop(c, name),
                child: const Text('Save'),
              ),
            ],
          );
        },
      ),
    );
    if (result != null && !bloc.isClosed) {
      bloc.add(
        WatchlistEdited(
          list == null
              ? CreateWatchlist(result)
              : RenameWatchlist(list.id, result),
        ),
      );
    }
  }

  Future<void> _pick(BuildContext context, Watchlist list) async {
    final result = await pickStocks(context, list.stocks);
    if (result != null && context.mounted) {
      context.read<WatchlistsBloc>().add(
        WatchlistEdited(SetWatchlistStocks(list.id, result)),
      );
    }
  }

  void _remove(BuildContext context, Watchlist list, Stock s) {
    final bloc = context.read<WatchlistsBloc>();
    final index = list.stocks.indexOf(s);
    bloc.add(
      WatchlistEdited(SetWatchlistStocks(list.id, [...list.stocks]..remove(s))),
    );
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          persist: false,
          content: Text('${s.symbol} removed'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () {
              final current = bloc.state.lists
                  .where((l) => l.id == list.id)
                  .firstOrNull;
              if (current == null || current.stocks.contains(s)) return;
              bloc.add(
                WatchlistEdited(
                  SetWatchlistStocks(
                    list.id,
                    [...current.stocks]
                      ..insert(index.clamp(0, current.stocks.length), s),
                  ),
                ),
              );
            },
          ),
        ),
      );
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<WatchlistsBloc, WatchlistsState>(
    listener: (context, state) {
      if (editingId != null &&
          (state.selectedId != editingId ||
              state.lists
                      .where((l) => l.id == editingId)
                      .firstOrNull
                      ?.stocks
                      .isEmpty ==
                  true)) {
        setState(() => editingId = null);
      }
      if (state.lists.isNotEmpty &&
          state.lists.last.id == state.selectedId &&
          !state.creating) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (tabs.hasClients && tabs.position.maxScrollExtent > 0) {
            tabs.animateTo(
              tabs.position.maxScrollExtent,
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
            );
          }
        });
      }
      if (state.failure case final failure?) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(SnackBar(content: Text(failure.message)));
      }
    },
    builder: (context, state) {
      final bloc = context.read<WatchlistsBloc>();
      final list = state.selected;
      if (list == null) {
        return EmptyState(
          Icons.bookmarks_outlined,
          'Your watchlists',
          'Group stocks to follow them together.',
          action: FilledButton(
            onPressed: state.creating ? null : () => _name(context),
            child: const Text('New watchlist'),
          ),
        );
      }
      final editing = editingId == list.id;
      return IgnorePointer(
        ignoring: state.creating,
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    controller: tabs,
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.only(left: 16),
                    child: Row(
                      children: [
                        for (final item in state.lists)
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              showCheckmark: false,
                              label: Text(
                                item.name.value,
                                style: TextStyle(
                                  color: item.id == list.id
                                      ? context.colors.onPrimary
                                      : context.colors.onSurfaceVariant,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              selected: item.id == list.id,
                              onSelected: (_) =>
                                  bloc.add(WatchlistSelected(item.id)),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'New watchlist',
                  onPressed: () => _name(context),
                  icon: const Icon(Icons.add_circle_outline_rounded),
                ),
                PopupMenuButton<String>(
                  onSelected: (v) async {
                    if (v == 'rename') {
                      _name(context, list);
                      return;
                    }
                    if (await confirm(
                          context,
                          'Delete ${list.name.value}?',
                          'This will remove the list and its stocks. Your holdings are unaffected.',
                          'Delete',
                        ) &&
                        !bloc.isClosed) {
                      bloc.add(WatchlistEdited(DeleteWatchlist(list.id)));
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'rename', child: Text('Rename')),
                    PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      editing
                          ? 'Drag to reorder'
                          : '${list.stocks.length} ${list.stocks.length == 1 ? 'stock' : 'stocks'}',
                      style: title.copyWith(fontSize: 16),
                    ),
                  ),
                  if (list.stocks.isNotEmpty) ...[
                    if (!editing)
                      TextButton.icon(
                        onPressed: () => _pick(context, list),
                        icon: const Icon(Icons.add_rounded, size: 19),
                        label: const Text('Stocks'),
                      ),
                    TextButton(
                      onPressed: () =>
                          setState(() => editingId = editing ? null : list.id),
                      child: Text(editing ? 'Done' : 'Edit'),
                    ),
                  ],
                ],
              ),
            ),
            const Divider(),
            Expanded(
              child: list.stocks.isEmpty
                  ? EmptyState(
                      Icons.playlist_add,
                      'Nothing here yet',
                      'Choose stocks to follow their live prices.',
                      action: FilledButton(
                        onPressed: () => _pick(context, list),
                        child: const Text('Add stocks'),
                      ),
                    )
                  : !editing
                  ? ListView.builder(
                      key: PageStorageKey('watch-${list.id}'),
                      itemCount: list.stocks.length,
                      itemBuilder: (_, i) => StockRow(
                        list.stocks[i],
                        key: ValueKey((list.id, list.stocks[i])),
                      ),
                    )
                  : ReorderableListView.builder(
                      key: ValueKey(list.id),
                      buildDefaultDragHandles: false,
                      itemCount: list.stocks.length,
                      onReorderStart: (_) => HapticFeedback.selectionClick(),
                      onReorderItem: (from, to) {
                        final stocks = [...list.stocks];
                        final moved = stocks.removeAt(from);
                        stocks.insert(to, moved);
                        bloc.add(
                          WatchlistEdited(SetWatchlistStocks(list.id, stocks)),
                        );
                      },
                      itemBuilder: (c, index) {
                        final s = list.stocks[index];
                        return StockRow(
                          s,
                          key: ValueKey((list.id, s)),
                          leading: ReorderableDragStartListener(
                            index: index,
                            child: const SizedBox(
                              width: 48,
                              height: 48,
                              child: Icon(Icons.drag_indicator, size: 20),
                            ),
                          ),
                          trailing: IconButton(
                            tooltip: 'Remove ${s.symbol}',
                            icon: Icon(
                              Icons.remove_circle_outline,
                              size: 21,
                              color: context.colors.error,
                            ),
                            onPressed: () => _remove(context, list, s),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      );
    },
  );
}
