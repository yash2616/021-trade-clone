import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';

sealed class Edit {
  const Edit(this.id);
  final int id;
}

class NameList extends Edit {
  const NameList(super.id, this.name);
  final String name;
}

class DeleteList extends Edit {
  const DeleteList(super.id);
}

class SetStocks extends Edit {
  const SetStocks(super.id, this.stocks);
  final List<Stock> stocks;
}
