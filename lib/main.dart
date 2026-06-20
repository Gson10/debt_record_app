import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';

void main() {
  runApp(const DebtRecordApp());
}

class DebtRecordApp extends StatelessWidget {
  const DebtRecordApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ImagePicker picker = ImagePicker();

  final TextEditingController nameController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController amountController = TextEditingController();
  final TextEditingController paymentController = TextEditingController();
  final TextEditingController searchController = TextEditingController();

  List<Map<String, dynamic>> debtors = [];
  List<String> transactions = [];

  double totalPaid = 0;
  String searchText = '';

  String formatAmount(double amount) => amount.toStringAsFixed(0);

  String currentDateTime() {
    return DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now());
  }

  double getTotalDebt() {
    double total = 0;
    for (var debtor in debtors) {
      total += debtor['amount'];
    }
    return total;
  }

  List<Map<String, dynamic>> get filteredDebtors {
    if (searchText.isEmpty) return debtors;

    return debtors.where((debtor) {
      String name = debtor['name'].toString().toLowerCase();
      String phone = debtor['phone'].toString().toLowerCase();
      String search = searchText.toLowerCase();

      return name.contains(search) || phone.contains(search);
    }).toList();
  }

  Future<void> pickPhoto(int index) async {
    int realIndex = debtors.indexOf(filteredDebtors[index]);

    final XFile? image = await picker.pickImage(source: ImageSource.gallery);

    if (image == null) return;

    setState(() {
      debtors[realIndex]['photo'] = image.path;
    });
  }

  Widget buildAvatar(Map<String, dynamic> debtor, int index) {
    String name = debtor['name'];
    String firstLetter = name.isNotEmpty ? name[0].toUpperCase() : '?';
    String photoPath = debtor['photo'] ?? '';

    return GestureDetector(
      onTap: () => pickPhoto(index),
      child: CircleAvatar(
        radius: 25,
        backgroundImage: photoPath.isNotEmpty
            ? FileImage(File(photoPath))
            : null,
        child: photoPath.isEmpty ? Text(firstLetter) : null,
      ),
    );
  }

  Widget dashboardCard(String title, String value) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Text(title),
            const SizedBox(height: 5),
            Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
          ],
        ),
      ),
    );
  }

  void showAddDebtorDialog() {
    nameController.clear();
    phoneController.clear();
    amountController.clear();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Add Debtor'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Name'),
              ),
              TextField(
                controller: phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Phone Number'),
              ),
              TextField(
                controller: amountController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Amount'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                String name = nameController.text.trim();
                String phone = phoneController.text.trim();
                double? amount = double.tryParse(amountController.text.trim());

                if (name.isEmpty || amount == null) return;

                String record =
                    '${currentDateTime()}\n$name borrowed TZS ${formatAmount(amount)}';

                setState(() {
                  debtors.add({
                    'name': name,
                    'phone': phone,
                    'amount': amount,
                    'photo': '',
                    'history': [record],
                  });
                  transactions.add(record);
                });

                Navigator.pop(context);
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  void showPaymentDialog(int index) {
    paymentController.clear();
    int realIndex = debtors.indexOf(filteredDebtors[index]);

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Record Payment for ${debtors[realIndex]['name']}'),
          content: TextField(
            controller: paymentController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Amount Paid'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                double? payment = double.tryParse(
                  paymentController.text.trim(),
                );
                if (payment == null) return;

                double currentAmount = debtors[realIndex]['amount'];
                double actualPayment = payment > currentAmount
                    ? currentAmount
                    : payment;
                double newAmount = currentAmount - actualPayment;
                String name = debtors[realIndex]['name'];

                String record =
                    '${currentDateTime()}\n$name paid TZS ${formatAmount(actualPayment)}. Balance: TZS ${formatAmount(newAmount)}';

                setState(() {
                  debtors[realIndex]['amount'] = newAmount;
                  debtors[realIndex]['history'].add(record);
                  transactions.add(record);
                  totalPaid += actualPayment;
                });

                Navigator.pop(context);
              },
              child: const Text('Save Payment'),
            ),
          ],
        );
      },
    );
  }

  void showDebtorHistory(int index) {
    int realIndex = debtors.indexOf(filteredDebtors[index]);
    List history = debtors[realIndex]['history'];

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('${debtors[realIndex]['name']} History'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: history.length,
              itemBuilder: (context, historyIndex) {
                return ListTile(
                  leading: const Icon(Icons.history),
                  title: Text(history[historyIndex]),
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  void showEditDebtorDialog(int index) {
    int realIndex = debtors.indexOf(filteredDebtors[index]);

    nameController.text = debtors[realIndex]['name'];
    phoneController.text = debtors[realIndex]['phone'];
    amountController.text = formatAmount(debtors[realIndex]['amount']);

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Edit Debtor'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Name'),
              ),
              TextField(
                controller: phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Phone Number'),
              ),
              TextField(
                controller: amountController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Debt Amount'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                String newName = nameController.text.trim();
                String newPhone = phoneController.text.trim();
                double? newAmount = double.tryParse(
                  amountController.text.trim(),
                );

                if (newName.isEmpty || newAmount == null) return;

                String oldName = debtors[realIndex]['name'];
                double oldAmount = debtors[realIndex]['amount'];

                String record =
                    '${currentDateTime()}\n$oldName edited. Debt changed from TZS ${formatAmount(oldAmount)} to TZS ${formatAmount(newAmount)}';

                setState(() {
                  debtors[realIndex]['name'] = newName;
                  debtors[realIndex]['phone'] = newPhone;
                  debtors[realIndex]['amount'] = newAmount;
                  debtors[realIndex]['history'].add(record);
                  transactions.add(record);
                });

                Navigator.pop(context);
              },
              child: const Text('Update'),
            ),
          ],
        );
      },
    );
  }

  void showDeleteDialog(int index) {
    int realIndex = debtors.indexOf(filteredDebtors[index]);

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete Debtor'),
          content: Text(
            'Are you sure you want to delete ${debtors[realIndex]['name']}?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                String name = debtors[realIndex]['name'];
                String record =
                    '${currentDateTime()}\n$name was deleted from records';

                setState(() {
                  transactions.add(record);
                  debtors.removeAt(realIndex);
                });

                Navigator.pop(context);
              },
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
  }

  void showTransactionHistory() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('All Transaction History'),
          content: SizedBox(
            width: double.maxFinite,
            child: transactions.isEmpty
                ? const Text('No transactions yet')
                : ListView.builder(
                    shrinkWrap: true,
                    itemCount: transactions.length,
                    itemBuilder: (context, index) {
                      return ListTile(
                        leading: const Icon(Icons.receipt),
                        title: Text(transactions[index]),
                      );
                    },
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    double totalDebt = getTotalDebt();
    List<Map<String, dynamic>> displayedDebtors = filteredDebtors;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Debt Record App'),
        actions: [
          IconButton(
            onPressed: showTransactionHistory,
            icon: const Icon(Icons.history),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(child: dashboardCard('Debtors', '${debtors.length}')),
                Expanded(
                  child: dashboardCard(
                    'Debt',
                    'TZS ${formatAmount(totalDebt)}',
                  ),
                ),
                Expanded(
                  child: dashboardCard(
                    'Paid',
                    'TZS ${formatAmount(totalPaid)}',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 15),
            TextField(
              controller: searchController,
              decoration: const InputDecoration(
                labelText: 'Search debtor by name or phone',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (value) {
                setState(() {
                  searchText = value;
                });
              },
            ),
            const SizedBox(height: 15),
            ElevatedButton(
              onPressed: showAddDebtorDialog,
              child: const Text('Add Debtor'),
            ),
            const SizedBox(height: 20),
            if (displayedDebtors.isEmpty)
              const Text('No debtors found', style: TextStyle(fontSize: 18)),
            Expanded(
              child: ListView.builder(
                itemCount: displayedDebtors.length,
                itemBuilder: (context, index) {
                  return Card(
                    child: ListTile(
                      leading: buildAvatar(displayedDebtors[index], index),
                      title: Text(displayedDebtors[index]['name']),
                      subtitle: Text(
                        '${displayedDebtors[index]['phone']}\nDebt: TZS ${formatAmount(displayedDebtors[index]['amount'])}',
                      ),
                      isThreeLine: true,
                      trailing: PopupMenuButton<String>(
                        onSelected: (value) {
                          if (value == 'history') showDebtorHistory(index);
                          if (value == 'edit') showEditDebtorDialog(index);
                          if (value == 'pay') showPaymentDialog(index);
                          if (value == 'delete') showDeleteDialog(index);
                        },
                        itemBuilder: (context) => const [
                          PopupMenuItem(
                            value: 'history',
                            child: Text('History'),
                          ),
                          PopupMenuItem(value: 'edit', child: Text('Edit')),
                          PopupMenuItem(value: 'pay', child: Text('Pay')),
                          PopupMenuItem(value: 'delete', child: Text('Delete')),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
