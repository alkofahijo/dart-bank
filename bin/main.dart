import 'dart:io';
import 'dart:math';

import 'package:dartbank/dartbank.dart';

final auth = AuthService();
final bank = BankService();

void main() async {
  print('Welcome to DartBank CLI');
  while (true) {
    print('\n=== Main Menu ===');
    print('1. Register');
    print('2. Login');
    print('3. Admin Login');
    print('0. Exit');
    stdout.write('Choose: ');
    final choice = stdin.readLineSync();

    switch (choice) {
      case '1':
        await _register();
        break;
      case '2':
        await _login();
        break;
      case '3':
        await _adminMenu();
        break;
      case '0':
        print('Goodbye!');
        exit(0);
      default:
        print('Invalid choice.');
    }
  }
}

Future<void> _register() async {
  print('\n=== Register ===');

  String readNonEmpty(String prompt) {
    while (true) {
      stdout.write(prompt);
      final input = stdin.readLineSync();
      if (input != null && input.trim().isNotEmpty) {
        return input.trim();
      }
      print('Input cannot be empty.');
    }
  }

  final name = readNonEmpty('Name: ');
  final address = readNonEmpty('Address: ');
  final contact = readNonEmpty('Contact: ');
  final username = readNonEmpty('Username: ');

  String password;
  while (true) {
    stdout.write('Password (min 6 chars): ');
    password = stdin.readLineSync() ?? '';
    if (password.length >= 6) break;
    print('Password too short.');
  }

  // Generate OTP
  final otp = (Random().nextInt(900000) + 100000).toString(); // 6-digit OTP
  print('** OTP sent: $otp ** (simulated)');
  stdout.write('Enter the OTP to verify registration: ');
  final otpInput = stdin.readLineSync();

  if (otpInput != otp) {
    print('Incorrect OTP. Registration failed.');
    return;
  }

  try {
    final newCustomer = auth.register(
      name,
      address,
      contact,
      username,
      password,
    );
    await bank.createAccount(
      newCustomer.customerId,
      AccountType.savings,
      0,
    ); // await here

    await auth.save();
    await bank.save();

    print('Registration successful! Your account is pending admin approval.');
  } catch (e) {
    print('Registration error: $e');
  }
}

Future<void> _login() async {
  print('\n=== User Login ===');

  stdout.write('Username: ');
  final username = stdin.readLineSync();
  stdout.write('Password: ');
  final password = stdin.readLineSync();

  if (username == null || password == null) {
    print('Invalid input.');
    return;
  }

  final customer = auth.authenticate(username, password);
  if (customer == null) {
    print('Invalid username or password.');
    return;
  }

  final account = bank.getAccountByCustomerId(customer.customerId);
  if (account == null) {
    print(
      'No account found or account not approved yet. Please wait for admin approval.',
    );
    return;
  }

  if (account.status != AccountStatus.approved) {
    print('Account status is ${account.status}. Please wait for approval.');
    return;
  }

  print('Login successful. Welcome, ${customer.name}!');
  await _customerMenu(customer, account);
}

Future<void> _customerMenu(Customer customer, Account account) async {
  while (true) {
    print('\n=== Customer Menu ===');
    print('1. Check Balance');
    print('2. Deposit');
    print('3. Withdraw');
    print('4. Send Money');
    print('5. Add Beneficiary');
    print('6. View Beneficiaries');
    print('7. Transaction History');
    print('8. Delete Account');
    print('0. Logout');

    stdout.write('Choose: ');
    final choice = stdin.readLineSync();

    switch (choice) {
      case '1':
        print('Your balance is: \$${account.balance.toStringAsFixed(2)}');
        break;
      case '2':
        await _deposit(account);
        break;
      case '3':
        await _withdraw(account);
        break;
      case '4':
        await _sendMoney(account);
        break;
      case '5':
        await _addBeneficiary(customer);
        break;
      case '6':
        _viewBeneficiaries(customer);
        break;
      case '7':
        _transactionHistory(account);
        break;
      case '8':
        final confirm = _readLine(
          'Are you sure you want to delete your account? (yes/no): ',
        );
        if (confirm.toLowerCase() == 'yes') {
          bank.deleteAccount(account.accountId);
          auth.deleteCustomer(customer.customerId);
          await auth.save();
          await bank.save();
          print('Account and user deleted. Logging out...');
          return;
        }
        break;
      case '0':
        print('Logging out...');
        return;
      default:
        print('Invalid choice.');
    }
  }
}

Future<void> _deposit(Account account) async {
  final amountStr = _readLine('Enter deposit amount: ');
  final amount = double.tryParse(amountStr);
  if (amount == null || amount <= 0) {
    print('Invalid amount.');
    return;
  }
  try {
    bank.deposit(account.accountId, amount);
    print('Deposited \$${amount.toStringAsFixed(2)} successfully.');
  } catch (e) {
    print('Error during deposit: $e');
  }
}

Future<void> _withdraw(Account account) async {
  final amountStr = _readLine('Enter withdrawal amount: ');
  final amount = double.tryParse(amountStr);
  if (amount == null || amount <= 0) {
    print('Invalid amount.');
    return;
  }
  try {
    bank.withdraw(account.accountId, amount);
    print('Withdrew \$${amount.toStringAsFixed(2)} successfully.');
  } catch (e) {
    print('Error during withdrawal: $e');
  }
}

Future<void> _sendMoney(Account account) async {
  final beneficiaries = bank.getBeneficiaries(account.customerId);
  if (beneficiaries.isEmpty) {
    print('No beneficiaries found. Add beneficiaries first.');
    return;
  }
  print('Select a beneficiary:');
  for (var i = 0; i < beneficiaries.length; i++) {
    final b = beneficiaries[i];
    print('${i + 1}. ${b.name} (Account #: ${b.accountNumber})');
  }
  final choiceStr = _readLine('Choose beneficiary number: ');
  final choice = int.tryParse(choiceStr);
  if (choice == null || choice < 1 || choice > beneficiaries.length) {
    print('Invalid choice.');
    return;
  }
  final beneficiary = beneficiaries[choice - 1];
  final amountStr = _readLine('Enter amount to send: ');
  final amount = double.tryParse(amountStr);
  if (amount == null || amount <= 0) {
    print('Invalid amount.');
    return;
  }

  try {
    bank.transferMoney(account.accountId, beneficiary.accountNumber, amount);
    print(
      'Sent \$${amount.toStringAsFixed(2)} to ${beneficiary.name} successfully.',
    );
  } catch (e) {
    print('Error sending money: $e');
  }
}

Future<void> _addBeneficiary(Customer customer) async {
  final name = _readLine('Beneficiary Name: ');
  final accountNumber = _readLine('Beneficiary Account Number: ');
  final bankDetails = _readLine('Bank Details: ');

  try {
    bank.addBeneficiary(customer.customerId, name, accountNumber, bankDetails);
    print('Beneficiary added successfully.');
  } catch (e) {
    print('Error adding beneficiary: $e');
  }
}

void _viewBeneficiaries(Customer customer) {
  final beneficiaries = bank.getBeneficiaries(customer.customerId);
  if (beneficiaries.isEmpty) {
    print('No beneficiaries found.');
    return;
  }
  print('Your Beneficiaries:');
  for (var b in beneficiaries) {
    print('- ${b.name}, Account: ${b.accountNumber}, Bank: ${b.bankDetails}');
  }
}

void _transactionHistory(Account account) {
  final transactions = bank.getTransactionsForAccount(account.accountId);
  if (transactions.isEmpty) {
    print('No transactions found.');
    return;
  }
  print('Transaction History:');
  for (var t in transactions) {
    final relatedAcc =
        t.relatedAccountId != null
            ? ' Related Account: ${t.relatedAccountId}'
            : '';
    print(
      '[${t.timestamp.toLocal()}] ${t.type.toString().split('.').last} \$${t.amount.toStringAsFixed(2)}$relatedAcc',
    );
  }
}

Future<void> _adminMenu() async {
  stdout.write('Admin Username: ');
  final username = stdin.readLineSync();
  stdout.write('Admin Password: ');
  final password = stdin.readLineSync();

  if (username == null ||
      password == null ||
      !auth.authenticateAdmin(username, password)) {
    print('Invalid admin credentials.');
    return;
  }
  print('Admin logged in successfully.');

  while (true) {
    print('\n=== Admin Menu ===');
    print('1. View Pending Accounts');
    print('2. Approve Account');
    print('3. Reject Account');
    print('0. Logout');
    stdout.write('Choose: ');
    final choice = stdin.readLineSync();

    switch (choice) {
      case '1':
        final pending = bank.getPendingAccounts();
        if (pending.isEmpty) {
          print('No pending accounts.');
        } else {
          print('Pending accounts:');
          for (var a in pending) {
            print(
              'Account ID: ${a.accountId} | Customer ID: ${a.customerId} | Type: ${a.type.toString().split('.').last} | Balance: ${a.balance}',
            );
          }
        }
        break;
      case '2':
        final idStr = _readLine('Enter account ID to approve: ');
        final id = int.tryParse(idStr);
        if (id == null) {
          print('Invalid account ID.');
          break;
        }
        try {
          bank.approveAccount(id);
          print('Account approved.');
        } catch (e) {
          print('Error approving account: $e');
        }
        break;
      case '3':
        final idStr = _readLine('Enter account ID to reject: ');
        final id = int.tryParse(idStr);
        if (id == null) {
          print('Invalid account ID.');
          break;
        }
        try {
          bank.deleteAccount(id);
          print('Account rejected and deleted.');
        } catch (e) {
          print('Error deleting account: $e');
        }
        break;
      case '0':
        print('Admin logged out.');
        return;
      default:
        print('Invalid choice.');
    }
  }
}

String _readLine(String prompt) {
  stdout.write(prompt);
  return stdin.readLineSync() ?? '';
}
