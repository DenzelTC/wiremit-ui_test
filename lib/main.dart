import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

void main() => runApp(const MaterialApp(home: TransfersPage()));

class TransfersPage extends StatefulWidget {
  const TransfersPage({super.key});
  @override
  State<TransfersPage> createState() => _TransfersPageState();
}

class _TransfersPageState extends State<TransfersPage> {
  final api = 'http://localhost:8000';
  final amtCtrl = TextEditingController(text: '100');
  int customerId = 1, recipientId = 1;
  String statusFilter = 'ALL', msg = '';
  List items = [];

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final q = statusFilter == 'ALL' ? '' : '?status=$statusFilter';
    final res = await http.get(Uri.parse('$api/customers/$customerId/transfers$q'));
    if (res.statusCode == 200) setState(() => items = jsonDecode(res.body));
  }

  Future<void> send() async {
    final res = await http.post(
      Uri.parse('$api/transfers'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'customerId': customerId, 'recipientId': recipientId, 'amount': double.tryParse(amtCtrl.text) ?? 0}),
    );
    setState(() => msg = '${res.statusCode}: ${res.body}');
    if (res.statusCode == 201) load();
  }

  Future<void> cancel(int id) async {
    final res = await http.patch(Uri.parse('$api/transfers/$id/cancel'));
    setState(() => msg = '${res.statusCode}: ${res.body}');
    if (res.statusCode == 200) load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Wiremit Transfer')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          Row(children: [
            DropdownButton<int>(
              value: customerId,
              items: [1, 2, 3, 4].map((i) => DropdownMenuItem(value: i, child: Text('Customer $i'))).toList(),
              onChanged: (v) { setState(() => customerId = v!); load(); },
            ),
            const SizedBox(width: 12),
            DropdownButton<int>(
              value: recipientId,
              items: [1, 2, 3, 4].map((i) => DropdownMenuItem(value: i, child: Text('Recipient $i'))).toList(),
              onChanged: (v) => setState(() => recipientId = v!),
            ),
            const SizedBox(width: 12),
            Expanded(child: TextField(controller: amtCtrl, decoration: const InputDecoration(labelText: 'USD Amount'))),
            ElevatedButton(onPressed: send, child: const Text('Send')),
          ]),
          if (msg.isNotEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text(msg)),
          DropdownButton<String>(
            value: statusFilter,
            items: ['ALL', 'PENDING', 'PAID', 'FAILED', 'CANCELLED'].map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
            onChanged: (v) { setState(() => statusFilter = v!); load(); },
          ),
          Expanded(
            child: ListView.builder(
              itemCount: items.length,
              itemBuilder: (_, i) {
                final t = items[i];
                return ListTile(
                  title: Text('#${t['id']} • \$${t['amount']} (Fee \$${t['fee']}) • ${t['status']}'),
                  trailing: t['status'] == 'PENDING'
                      ? TextButton(onPressed: () => cancel(t['id']), child: const Text('Cancel'))
                      : null,
                );
              },
            ),
          ),
        ]),
      ),
    );
  }
}