enum AccountStatus { pending, approved, rejected }

enum AccountType { savings, current }

class Account {
  final int accountId;
  final int customerId;
  final AccountType type;
  double balance;
  AccountStatus status;

  Account({
    required this.accountId,
    required this.customerId,
    required this.type,
    required this.balance,
    this.status = AccountStatus.pending,
  });

  Map<String, dynamic> toJson() => {
    'accountId': accountId,
    'customerId': customerId,
    'type': type.toString().split('.').last,
    'balance': balance,
    'status': status.toString().split('.').last,
  };

  factory Account.fromJson(Map<String, dynamic> json) => Account(
    accountId: json['accountId'],
    customerId: json['customerId'],
    type: AccountType.values.firstWhere(
      (e) => e.toString().split('.').last == json['type'],
    ),
    balance: (json['balance'] as num).toDouble(),
    status: AccountStatus.values.firstWhere(
      (e) => e.toString().split('.').last == json['status'],
    ),
  );
}
