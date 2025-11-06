class Order {
  final String orderNo;
  final double total;
  final String status;
  final String note;
  final int itemCount;

  Order({
    required this.orderNo,
    required this.total,
    required this.status,
    required this.note,
    required this.itemCount,
  });
}
