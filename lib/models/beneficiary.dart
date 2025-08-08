class Beneficiary {
  final int beneficiaryId;
  final int customerId;
  String name;
  String accountNumber;
  String bankDetails;

  Beneficiary({
    required this.beneficiaryId,
    required this.customerId,
    required this.name,
    required this.accountNumber,
    required this.bankDetails,
  });

  Map<String, dynamic> toJson() => {
    'beneficiaryId': beneficiaryId,
    'customerId': customerId,
    'name': name,
    'accountNumber': accountNumber,
    'bankDetails': bankDetails,
  };

  factory Beneficiary.fromJson(Map<String, dynamic> json) => Beneficiary(
    beneficiaryId: json['beneficiaryId'],
    customerId: json['customerId'],
    name: json['name'],
    accountNumber: json['accountNumber'],
    bankDetails: json['bankDetails'],
  );
}
