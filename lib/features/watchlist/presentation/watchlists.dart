import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/ui.dart';
import '../../market/domain/market.dart';
import '../../market/presentation/market_page.dart';
import '../domain/watchlist.dart';

typedef ListState = ({
  List<Watchlist> lists,
  bool busy,
  String? error,
  int selected,
});

class ListsBloc extends Bloc<ListEvent, ListState> {
  ListsBloc(WatchlistRepository repo, List<Watchlist> initial)
    : super((
        lists: initial,
        busy: false,
        error: null,
        selected: initial.firstOrNull?.id ?? 0,
      )) {
    on<ListEvent>((event, emit) async {
      final before = state;
      if (event is! Edit) {
        emit((
          lists: before.lists,
          busy: false,
          error: null,
          selected: (event as SelectList).id,
        ));
        return;
      }
      emit((
        lists: before.lists,
        busy: true,
        error: null,
        selected: before.selected,
      ));
      try {
        final lists = await repo.apply(event);
        final selected = event is NameList && event.id == 0
            ? lists.last.id
            : lists.any((l) => l.id == before.selected)
            ? before.selected
            : lists.firstOrNull?.id ?? 0;
        emit((lists: lists, busy: false, error: null, selected: selected));
      } catch (_) {
        emit((
          lists: before.lists,
          busy: false,
          error: 'Changes could not be saved. Try again.',
          selected: before.selected,
        ));
      }
    }, transformer: sequential());
  }
}

class Watchlists extends StatelessWidget {
  const Watchlists({super.key});

  Future<void> _name(BuildContext context, [Watchlist? list]) async {
    final bloc = context.read<ListsBloc>();
    var value = list?.name ?? '';
    final result = await showDialog<String>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, refresh) {
          final duplicate = bloc.state.lists.any(
            (l) =>
                l.id != list?.id &&
                l.name.toLowerCase() == value.trim().toLowerCase(),
          );
          final valid = value.trim().isNotEmpty && !duplicate;
          return AlertDialog(
            title: Text(list == null ? 'New watchlist' : 'Rename watchlist'),
            content: TextFormField(
              autofocus: true,
              initialValue: list?.name,
              maxLength: 30,
              onChanged: (v) => refresh(() => value = v),
              decoration: InputDecoration(
                labelText: 'Watchlist name',
                errorText: duplicate ? 'Name already in use' : null,
              ),
              onFieldSubmitted: (_) {
                if (valid) Navigator.pop(c, value.trim());
              },
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: valid ? () => Navigator.pop(c, value.trim()) : null,
                child: const Text('Save'),
              ),
            ],
          );
        },
      ),
    );
    if (result != null && !bloc.isClosed) {
      bloc.add(NameList(list?.id ?? 0, result));
    }
  }

  Future<void> _pick(BuildContext context, Watchlist list) async {
    final selected = [...list.stocks];
    final result = await showModalBottomSheet<List<Stock>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (c) => StatefulBuilder(
        builder: (c, refresh) => SafeArea(
          child: SizedBox(
            height: MediaQuery.sizeOf(c).height * .82,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 12, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Edit stocks · ${selected.length}',
                          style: title,
                        ),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(c, selected),
                        child: const Text('Apply'),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    children: [
                      for (final s in Stock.values)
                        CheckboxListTile(
                          title: Text(s.symbol),
                          subtitle: Text(s.company),
                          value: selected.contains(s),
                          onChanged: (v) => refresh(() {
                            if (v == true) {
                              selected.add(s);
                            } else {
                              selected.remove(s);
                            }
                          }),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (result != null && context.mounted) {
      context.read<ListsBloc>().add(SetStocks(list.id, result));
    }
  }

  void _remove(BuildContext context, Watchlist list, Stock s) {
    final bloc = context.read<ListsBloc>();
    final index = list.stocks.indexOf(s);
    bloc.add(SetStocks(list.id, [...list.stocks]..remove(s)));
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
                SetStocks(
                  list.id,
                  [...current.stocks]
                    ..insert(index.clamp(0, current.stocks.length), s),
                ),
              );
            },
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<ListsBloc, ListState>(
    listener: (context, state) {
      if (state.error != null) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(SnackBar(content: Text(state.error!)));
      }
    },
    builder: (context, state) {
      final bloc = context.read<ListsBloc>();
      final list = state.lists.where((l) => l.id == state.selected).firstOrNull;
      if (list == null) {
        return Empty(
          Icons.bookmarks_outlined,
          'Your watchlists',
          'Group stocks to follow them together.',
          action: FilledButton(
            onPressed: state.busy ? null : () => _name(context),
            child: const Text('New watchlist'),
          ),
        );
      }
      return IgnorePointer(
        ignoring: state.busy,
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.only(left: 16),
                    child: Row(
                      children: [
                        for (final item in state.lists)
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              showCheckmark: false,
                              label: Text(item.name),
                              selected: item.id == list.id,
                              onSelected: (_) => bloc.add(SelectList(item.id)),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'New watchlist',
                  onPressed: () => _name(context),
                  icon: const Icon(Icons.add),
                ),
                PopupMenuButton<String>(
                  onSelected: (v) async {
                    if (v == 'rename') {
                      _name(context, list);
                      return;
                    }
                    if (await confirm(
                          context,
                          'Delete ${list.name}?',
                          'This will remove the list and its stocks. Your holdings are unaffected.',
                          'Delete',
                        ) &&
                        !bloc.isClosed) {
                      bloc.add(DeleteList(list.id));
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'rename', child: Text('Rename')),
                    PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: Text('${list.stocks.length} stocks', style: title),
                  ),
                  TextButton.icon(
                    onPressed: () => _pick(context, list),
                    icon: const Icon(Icons.add),
                    label: const Text('Edit stocks'),
                  ),
                ],
              ),
            ),
            const Divider(),
            Expanded(
              child: list.stocks.isEmpty
                  ? Empty(
                      Icons.playlist_add,
                      'Nothing here yet',
                      'Choose stocks to follow their live prices.',
                      action: FilledButton(
                        onPressed: () => _pick(context, list),
                        child: const Text('Add stocks'),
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
                        bloc.add(SetStocks(list.id, stocks));
                      },
                      itemBuilder: (c, index) {
                        final s = list.stocks[index];
                        return StockRow(
                          s,
                          key: ValueKey((list.id, s)),
                          leading: ReorderableDragStartListener(
                            index: index,
                            child: const SizedBox(
                              width: 36,
                              height: 48,
                              child: Icon(Icons.drag_indicator, size: 20),
                            ),
                          ),
                          trailing: IconButton(
                            tooltip: 'Remove ${s.symbol}',
                            icon: const Icon(
                              Icons.remove_circle_outline,
                              size: 19,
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
