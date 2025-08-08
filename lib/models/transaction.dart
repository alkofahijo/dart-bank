enum TransactionType { deposit, withdrawal, transfer }

class Transaction {
  final int transactionId;
  final int accountId;
  final TransactionType type;
  final double amount;
  final DateTime timestamp;
  final int? relatedAccountId;

  Transaction({
    required this.transactionId,
    required this.accountId,
    required this.type,
    required this.amount,
    required this.timestamp,
    this.relatedAccountId,
  });

  Map<String, dynamic> toJson() => {
    'transactionId': transactionId,
    'accountId': accountId,
    'type': type.toString().split('.').last,
    'amount': amount,
    'timestamp': timestamp.toIso8601String(),
    'relatedAccountId': relatedAccountId,
  };

  factory Transaction.fromJson(Map<String, dynamic> json) => Transaction(
    transactionId: json['transactionId'],
    accountId: json['accountId'],
    type: TransactionType.values.firstWhere(
      (e) => e.toString() == 'TransactionType.' + json['type'],
    ),
    amount: json['amount']?.toDouble() ?? 0,
    timestamp: DateTime.parse(json['timestamp']),
    relatedAccountId: json['relatedAccountId'],
  );
}
