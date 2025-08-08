class Customer {
  final int customerId;
  String name;
  String address;
  String contact;
  String username;
  String passwordHash;

  Customer({
    required this.customerId,
    required this.name,
    required this.address,
    required this.contact,
    required this.username,
    required this.passwordHash,
  });

  Map<String, dynamic> toJson() => {
    'customerId': customerId,
    'name': name,
    'address': address,
    'contact': contact,
    'username': username,
    'passwordHash': passwordHash,
  };

  factory Customer.fromJson(Map<String, dynamic> json) => Customer(
    customerId: json['customerId'],
    name: json['name'],
    address: json['address'],
    contact: json['contact'],
    username: json['username'],
    passwordHash: json['passwordHash'],
  );
}
