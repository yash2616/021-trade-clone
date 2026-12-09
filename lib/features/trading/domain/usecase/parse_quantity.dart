// Together with the quote bound, keeps the ten-stock total inside signed int64.
const maxQuantity = 1000000000;
int? parseQuantity(String raw) {
  if (!RegExp(r'^[0-9]+$').hasMatch(raw)) return null;
  final q = int.tryParse(raw);
  return q != null && q > 0 && q <= maxQuantity ? q : null;
}
