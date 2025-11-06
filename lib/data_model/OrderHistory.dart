class OrderHistory {
  final String nobukti;
  final String tanggal;
  final int total;
  final String customer;
  final String salesman;
  final bool status;
  final String noDocument;

  OrderHistory({
    required this.nobukti,
    required this.tanggal,
    required this.total,
    required this.customer,
    required this.salesman,
    required this.status,
    required this.noDocument,
  });

  factory OrderHistory.fromJson(Map<String, dynamic> json) {
    return OrderHistory(
      nobukti: json['nobukti'],
      tanggal: json['tanggal'],
      total: json['total'],
      customer: json['customer'],
      salesman: json['salesman'],
      status: json['status'],
      noDocument: json['no_document'],
    );
  }
}
