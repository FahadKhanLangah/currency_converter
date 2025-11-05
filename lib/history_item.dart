class ConversionHistoryItem {
  final String fromCurrency;
  final String toCurrency;
  final double amount;
  final String result;
  final DateTime date;

  ConversionHistoryItem({
    required this.fromCurrency,
    required this.toCurrency,
    required this.amount,
    required this.result,
    required this.date,
  });

  // Methods to convert to/from JSON for storage
  Map<String, dynamic> toJson() => {
    'from': fromCurrency,
    'to': toCurrency,
    'amount': amount,
    'result': result,
    'date': date.toIso8601String(),
  };

  factory ConversionHistoryItem.fromJson(Map<String, dynamic> json) =>
      ConversionHistoryItem(
        fromCurrency: json['from'],
        toCurrency: json['to'],
        amount: json['amount'],
        result: json['result'],
        date: DateTime.parse(json['date']),
      );
}
