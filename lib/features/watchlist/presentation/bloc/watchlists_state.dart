import 'package:zto_trade_clone/features/watchlist/domain/entity/watchlist.dart';

typedef ListState = ({
  List<Watchlist> lists,
  bool busy,
  String? error,
  int selected,
});
