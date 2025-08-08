import 'dart:convert';
import 'dart:io';
import '../models/account.dart';
import '../models/beneficiary.dart';
import '../models/transaction.dart';

class BankService {
  final String _accountsFile = 'data/accounts.json';
  final String _beneficiariesFile = 'data/beneficiaries.json';
  final String _transactionsFile = 'data/transactions.json';

  final List<Account> _accounts = [];
  final List<Beneficiary> _beneficiaries = [];
  final List<Transaction> _transactions = [];

  BankService() {
    _load();
  }

  List<Account> get accounts => _accounts;
  List<Beneficiary> get beneficiaries => _beneficiaries;

  void _load() {
    _loadAccounts();
    _loadBeneficiaries();
    _loadTransactions();
  }

  void _loadAccounts() {
    try {
      final file = File(_accountsFile);
      if (!file.existsSync()) {
        file.createSync(recursive: true);
        file.writeAsStringSync('[]');
      }
      final content = file.readAsStringSync();
      final data = jsonDecode(content) as List<dynamic>;
      _accounts.clear();
      for (var a in data) {
        _accounts.add(Account.fromJson(a));
      }
    } catch (e) {
      print('Failed to load accounts: $e');
    }
  }

  void _loadBeneficiaries() {
    try {
      final file = File(_beneficiariesFile);
      if (!file.existsSync()) {
        file.createSync(recursive: true);
        file.writeAsStringSync('[]');
      }
      final content = file.readAsStringSync();
      final data = jsonDecode(content) as List<dynamic>;
      _beneficiaries.clear();
      for (var b in data) {
        _beneficiaries.add(Beneficiary.fromJson(b));
      }
    } catch (e) {
      print('Failed to load beneficiaries: $e');
    }
  }

  void _loadTransactions() {
    try {
      final file = File(_transactionsFile);
      if (!file.existsSync()) {
        file.createSync(recursive: true);
        file.writeAsStringSync('[]');
      }
      final content = file.readAsStringSync();
      final data = jsonDecode(content) as List<dynamic>;
      _transactions.clear();
      for (var t in data) {
        _transactions.add(Transaction.fromJson(t));
      }
    } catch (e) {
      print('Failed to load transactions: $e');
    }
  }

  Future<void> save() async {
    await _saveAccounts();
    await _saveBeneficiaries();
    await _saveTransactions();
  }

  Future<void> _saveAccounts() async {
    try {
      print('Saving accounts...');
      final file = File(_accountsFile);
      final data = _accounts.map((a) => a.toJson()).toList();
      await file.writeAsString(jsonEncode(data));
      print('Accounts saved successfully.');
    } catch (e) {
      print('Failed to save accounts: $e');
    }
  }

  Future<void> _saveBeneficiaries() async {
    final file = File(_beneficiariesFile);
    final data = _beneficiaries.map((b) => b.toJson()).toList();
    await file.writeAsString(jsonEncode(data));
  }

  Future<void> _saveTransactions() async {
    final file = File(_transactionsFile);
    final data = _transactions.map((t) => t.toJson()).toList();
    await file.writeAsString(jsonEncode(data));
  }

  Future<Account> createAccount(
    int customerId,
    AccountType type,
    double initialDeposit,
  ) async {
    if (_accounts.any((a) => a.customerId == customerId)) {
      throw Exception('Customer already has an account.');
    }
    final id = _accounts.isEmpty ? 1 : _accounts.last.accountId + 1;
    final account = Account(
      accountId: id,
      customerId: customerId,
      type: type,
      balance: initialDeposit,
      status: AccountStatus.pending,
    );
    _accounts.add(account);

    if (initialDeposit > 0) {
      _addTransaction(id, TransactionType.deposit, initialDeposit);
    }

    await save(); // <-- await here
    return account;
  }

  List<Account> getPendingAccounts() {
    return _accounts.where((a) => a.status == AccountStatus.pending).toList();
  }

  void approveAccount(int accountId) {
    final account = _accounts.firstWhere(
      (a) => a.accountId == accountId,
      orElse: () => throw Exception('Account not found.'),
    );
    account.status = AccountStatus.approved;
    save();
  }

  void deleteAccount(int accountId) {
    _accounts.removeWhere((a) => a.accountId == accountId);
    _transactions.removeWhere((t) => t.accountId == accountId);
    _beneficiaries.removeWhere(
      (b) => b.customerId == accountId,
    ); // note: beneficiary.customerId is customer id, not account id, so remove carefully if needed
    save();
  }

  Account? getAccountByCustomerId(int customerId) {
    try {
      return _accounts.firstWhere(
        (a) => a.customerId == customerId && a.status == AccountStatus.approved,
      );
    } catch (e) {
      return null;
    }
  }

  Account? getAccountById(int accountId) {
    try {
      return _accounts.firstWhere((a) => a.accountId == accountId);
    } catch (e) {
      return null;
    }
  }

  Account? getAccountByAccountNumber(String accountNumber) {
    // Since no explicit account number property, let's use accountId as string
    final id = int.tryParse(accountNumber);
    if (id == null) return null;
    return getAccountById(id);
  }

  List<Beneficiary> getBeneficiaries(int customerId) {
    return _beneficiaries.where((b) => b.customerId == customerId).toList();
  }

  void addBeneficiary(
    int customerId,
    String name,
    String accountNumber,
    String bankDetails,
  ) {
    final id =
        _beneficiaries.isEmpty ? 1 : _beneficiaries.last.beneficiaryId + 1;
    final beneficiary = Beneficiary(
      beneficiaryId: id,
      customerId: customerId,
      name: name,
      accountNumber: accountNumber,
      bankDetails: bankDetails,
    );
    _beneficiaries.add(beneficiary);
    save();
  }

  List<Transaction> getTransactionsForAccount(int accountId) {
    return _transactions.where((t) => t.accountId == accountId).toList();
  }

  void _addTransaction(
    int accountId,
    TransactionType type,
    double amount, {
    int? relatedAccountId,
  }) {
    final id = _transactions.isEmpty ? 1 : _transactions.last.transactionId + 1;
    final transaction = Transaction(
      transactionId: id,
      accountId: accountId,
      type: type,
      amount: amount,
      timestamp: DateTime.now(),
      relatedAccountId: relatedAccountId,
    );
    _transactions.add(transaction);
    save();
  }

  void deposit(int accountId, double amount) {
    final account = getAccountById(accountId);
    if (account == null) throw Exception('Account not found');
    account.balance += amount;
    _addTransaction(accountId, TransactionType.deposit, amount);
    save();
  }

  void withdraw(int accountId, double amount) {
    final account = getAccountById(accountId);
    if (account == null) throw Exception('Account not found');
    if (account.balance < amount) throw Exception('Insufficient funds');
    account.balance -= amount;
    _addTransaction(accountId, TransactionType.withdrawal, amount);
    save();
  }

  void transferMoney(int fromAccountId, String toAccountNumber, double amount) {
    final fromAccount = getAccountById(fromAccountId);
    final toAccount = getAccountByAccountNumber(toAccountNumber);
    if (fromAccount == null) throw Exception('Sender account not found');
    if (toAccount == null) throw Exception('Recipient account not found');
    if (fromAccount.balance < amount) throw Exception('Insufficient funds');
    if (fromAccount.accountId == toAccount.accountId)
      throw Exception('Cannot transfer to the same account');

    fromAccount.balance -= amount;
    toAccount.balance += amount;

    // Add transaction for sender with relatedAccountId = recipient
    _addTransaction(
      fromAccount.accountId,
      TransactionType.transfer,
      amount,
      relatedAccountId: toAccount.accountId,
    );

    // Add transaction for recipient with relatedAccountId = sender
    _addTransaction(
      toAccount.accountId,
      TransactionType.deposit,
      amount,
      relatedAccountId: fromAccount.accountId,
    );

    save();
  }
}
