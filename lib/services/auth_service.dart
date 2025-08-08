import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import '../models/customer.dart';

class AuthService {
  final String _filePath = 'data/customers.json';
  final List<Customer> _customers = [];

  AuthService() {
    _load();
  }

  List<Customer> get customers => _customers;

  void _load() {
    try {
      final file = File(_filePath);
      if (!file.existsSync()) {
        file.createSync(recursive: true);
        file.writeAsStringSync('[]');
      }
      final content = file.readAsStringSync();
      final data = jsonDecode(content) as List<dynamic>;
      _customers.clear();
      for (var c in data) {
        _customers.add(Customer.fromJson(c));
      }
    } catch (e) {
      print('Failed to load customers: $e');
    }
  }

  Future<void> save() async {
    final file = File(_filePath);
    final data = _customers.map((c) => c.toJson()).toList();
    await file.writeAsString(jsonEncode(data));
  }

  String hashPassword(String password) {
    final bytes = utf8.encode(password);
    return sha256.convert(bytes).toString();
  }

  Customer register(
    String name,
    String address,
    String contact,
    String username,
    String password,
  ) {
    if (_customers.any((c) => c.username == username)) {
      throw Exception('Username already taken.');
    }
    final id = _customers.isEmpty ? 1 : _customers.last.customerId + 1;
    final passwordHash = hashPassword(password);
    final customer = Customer(
      customerId: id,
      name: name,
      address: address,
      contact: contact,
      username: username,
      passwordHash: passwordHash,
    );
    _customers.add(customer);
    return customer;
  }

  Customer? authenticate(String username, String password) {
    final hash = hashPassword(password);
    try {
      return _customers.firstWhere(
        (c) => c.username == username && c.passwordHash == hash,
      );
    } catch (e) {
      return null;
    }
  }

  void deleteCustomer(int customerId) {
    _customers.removeWhere((c) => c.customerId == customerId);
  }

  // Admin credentials hardcoded for demo
  bool authenticateAdmin(String username, String password) {
    return username == 'admin' && password == 'admin123';
  }
}
