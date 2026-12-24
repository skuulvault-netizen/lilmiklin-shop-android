import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final _db = Supabase.instance.client;

class AdminOperationsPage extends StatefulWidget {
  const AdminOperationsPage({super.key});
  @override
  State<AdminOperationsPage> createState() => _AdminOperationsPageState();
}

class _AdminOperationsPageState extends State<AdminOperationsPage> {
  DateTime selectedDay = DateTime.now();
  bool loading = true;
  String? error;
  List<Map<String, dynamic>> sales = [];
  List<Map<String, dynamic>> expenses = [];
  List<Map<String, dynamic>> movements = [];
  List<Map<String, dynamic>> sessions = [];
  List<Map<String, dynamic>> logs = [];

  DateTime get _start => DateTime(selectedDay.year, selectedDay.month, selectedDay.day);
  DateTime get _end => _start.add(const Duration(days: 1));
  String get _startUtc => _start.toUtc().toIso8601String();
  String get _endUtc => _end.toUtc().toIso8601String();

  @override
  void initState() { super.initState(); load(); }

  Future<void> load() async {
    setState(() { loading = true; error = null; });
    try {
      final results = await Future.wait([
        _db.from('sales').select('id,sale_number,total,payment_method,payment_status,created_at,cashier_id').gte('created_at', _startUtc).lt('created_at', _endUtc),
        _db.from('shop_expenses').select('id,description,amount,category,expense_date,created_at,created_by').gte('created_at', _startUtc).lt('created_at', _endUtc),
        _db.from('cash_movements').select('id,movement_type,amount,reason,created_at,user_id').gte('created_at', _startUtc).lt('created_at', _endUtc),
        _db.from('cash_sessions').select('id,user_id,opening_balance,closing_balance,status,opened_at,closed_at').gte('opened_at', _startUtc).lt('opened_at', _endUtc),
        _db.from('activity_logs').select('id,table_name,operation,record_id,changed_by,created_at').gte('created_at', _startUtc).lt('created_at', _endUtc).order('created_at', ascending: false).limit(150),
      ]);
      sales = List<Map<String, dynamic>>.from(results[0]);
      expenses = List<Map<String, dynamic>>.from(results[1]);
      movements = List<Map<String, dynamic>>.from(results[2]);
      sessions = List<Map<String, dynamic>>.from(results[3]);
      logs = List<Map<String, dynamic>>.from(results[4]);
    } catch (e) { error = e.toString(); }
    if (mounted) setState(() { loading = false; });
  }

  double _sum(Iterable<Map<String, dynamic>> rows, String key) =>
      rows.fold<double>(0, (sum, row) => sum + ((row[key] as num?)?.toDouble() ?? 0));

  @override
  Widget build(BuildContext context) {
    final paidSales = sales.where((s) => (s['payment_status'] ?? 'paid').toString().toLowerCase() == 'paid').toList();
    final gross = _sum(paidSales, 'total');
    final expenseTotal = _sum(expenses, 'amount');
    final cashSales = paidSales.where((s) => (s['payment_method'] ?? '').toString().toLowerCase() == 'cash').toList();
    final cashIn = _sum(movements.where((m) => m['movement_type'] == 'cash_in'), 'amount');
    final cashOut = _sum(movements.where((m) => m['movement_type'] == 'cash_out'), 'amount');
    final cashExpected = _sum(cashSales, 'total') + cashIn - cashOut;
    final methods = <String, double>{};
    for (final sale in paidSales) {
      final method = (sale['payment_method'] ?? 'unknown').toString();
      methods[method] = (methods[method] ?? 0) + ((sale['total'] as num?)?.toDouble() ?? 0);
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Daily closing & activity'), actions: [
        IconButton(onPressed: loading ? null : load, icon: const Icon(Icons.refresh)),
      ]),
      body: loading ? const Center(child: CircularProgressIndicator()) : error != null
        ? Center(child: Padding(padding: const EdgeInsets.all(20), child: Text(error!)))
        : ListView(padding: const EdgeInsets.all(16), children: [
          OutlinedButton.icon(
            onPressed: () async {
              final d = await showDatePicker(context: context, initialDate: selectedDay, firstDate: DateTime(2020), lastDate: DateTime.now().add(const Duration(days: 1)));
              if (d != null) { setState(() => selectedDay = d); await load(); }
            },
            icon: const Icon(Icons.calendar_month),
            label: Text('Business date: ${selectedDay.year}-${selectedDay.month.toString().padLeft(2,'0')}-${selectedDay.day.toString().padLeft(2,'0')}'),
          ),
          const SizedBox(height: 12),
          Card(child: Column(children: [
            _metric('Paid sales', 'GH₵ ${gross.toStringAsFixed(2)}'),
            _metric('Expenses recorded', 'GH₵ ${expenseTotal.toStringAsFixed(2)}'),
            _metric('Sales less recorded expenses', 'GH₵ ${(gross-expenseTotal).toStringAsFixed(2)}'),
            _metric('Expected cash movement', 'GH₵ ${cashExpected.toStringAsFixed(2)}'),
            _metric('Cash opening float(s)', 'GH₵ ${_sum(sessions, 'opening_balance').toStringAsFixed(2)}'),
          ])),
          const Text('Sales by payment method', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          if (methods.isEmpty) const ListTile(title: Text('No paid sales for this date.')),
          ...methods.entries.map((e) => ListTile(title: Text(e.key.replaceAll('_', ' ').toUpperCase()), trailing: Text('GH₵ ${e.value.toStringAsFixed(2)}'))),
          const Divider(),
          const Text('Cash movements', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          _metric('Cash in', 'GH₵ ${cashIn.toStringAsFixed(2)}'),
          _metric('Cash out', 'GH₵ ${cashOut.toStringAsFixed(2)}'),
          const Text('Cash sessions', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          if (sessions.isEmpty) const ListTile(title: Text('No cash sessions opened on this date.')),
          ...sessions.map((s) => ListTile(
            title: Text('Session: ${s['status']}'),
            subtitle: Text('Opened: ${s['opened_at']}'),
            trailing: Text(s['closing_balance'] == null ? 'Not closed' : 'GH₵ ${s['closing_balance']}'),
          )),
          const Divider(),
          const Text('Staff activity log', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          if (logs.isEmpty) const ListTile(title: Text('No recorded activity for this date.')),
          ...logs.map((l) => ListTile(
            dense: true,
            leading: Icon(l['operation'] == 'DELETE' ? Icons.delete_outline : l['operation'] == 'INSERT' ? Icons.add_circle_outline : Icons.edit_outlined),
            title: Text('${l['operation']} • ${l['table_name']}'),
            subtitle: Text('User: ${l['changed_by'] ?? 'system'}\n${l['created_at']}'),
            isThreeLine: true,
          )),
          const Padding(padding: EdgeInsets.only(top: 12), child: Text('Expected cash is calculated from recorded cash sales plus cash-in less cash-out. Compare it with the physical cash count. Non-cash payments and unrecorded transactions are excluded.', style: TextStyle(color: Colors.black54))),
        ]),
    );
  }

  Widget _metric(String label, String value) => ListTile(
    dense: true,
    title: Text(label),
    trailing: Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
  );
}

class BackupRestorePage extends StatefulWidget {
  const BackupRestorePage({super.key});
  @override
  State<BackupRestorePage> createState() => _BackupRestorePageState();
}

class _BackupRestorePageState extends State<BackupRestorePage> {
  bool loading = true;
  bool restoring = false;
  String? error;
  List<Map<String, dynamic>> backups = [];

  @override
  void initState() { super.initState(); load(); }

  Future<void> load() async {
    setState(() { loading = true; error = null; });
    try {
      final rows = await _db.from('shop_backups').select('id,label,created_at').order('created_at', ascending: false);
      backups = List<Map<String, dynamic>>.from(rows);
    } catch (e) { error = e.toString(); }
    if (mounted) setState(() { loading = false; });
  }

  Future<void> restore(Map<String, dynamic> backup) async {
    final confirm = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Confirm backup restore'),
      content: Text('Merge the saved data from "${backup['label']}" into the current shop records? Existing rows with matching IDs will be updated. Newer records not present in the backup will NOT be deleted. Make a fresh backup first.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Restore backup')),
      ],
    ));
    if (confirm != true) return;
    setState(() { restoring = true; error = null; });
    try {
      final full = await _db.from('shop_backups').select('backup_data').eq('id', backup['id']).single();
      final data = Map<String, dynamic>.from(full['backup_data'] as Map);
      final tables = Map<String, dynamic>.from(data['tables'] as Map);
      // Restore parent records before their dependent records.
      const order = [
        'products',
        'orders',
        'cash_sessions',
        'sales',
        'cash_movements',
        'shop_expenses',
        'customer_loyalty',
        'loyalty_transactions',
      ];
      var restored = 0;
      for (final table in order) {
        final raw = tables[table];
        if (raw is! List || raw.isEmpty) continue;
        final rows = raw.map((r) => Map<String, dynamic>.from(r as Map)).toList();
        await _db.from(table).upsert(rows, onConflict: 'id');
        restored += rows.length;
      }

      // shop_settings is keyed by text and only grants UPDATE (not INSERT).
      // Update existing settings rows without attempting an upsert.
      final rawSettings = tables['shop_settings'];
      if (rawSettings is List) {
        for (final raw in rawSettings) {
          final setting = Map<String, dynamic>.from(raw as Map);
          final id = setting.remove('id');
          if (id == null) continue;
          await _db.from('shop_settings').update(setting).eq('id', id);
          restored++;
        }
      }
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Backup merge completed: $restored rows processed.')));
    } catch (e) {
      error = 'Restore stopped. Some earlier tables may already have been restored: $e';
    }
    if (mounted) setState(() { restoring = false; });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Restore shop backup'), actions: [IconButton(onPressed: loading || restoring ? null : load, icon: const Icon(Icons.refresh))]),
    body: loading ? const Center(child: CircularProgressIndicator()) : ListView(padding: const EdgeInsets.all(16), children: [
      const Text('Owner-only restore. This merges rows by ID and does not delete newer records. Staff accounts and login credentials are not restored. Create a new backup before restoring.', style: TextStyle(color: Colors.black54)),
      if (error != null) Padding(padding: const EdgeInsets.all(12), child: Text(error!, style: const TextStyle(color: Colors.red))),
      if (restoring) const LinearProgressIndicator(),
      if (backups.isEmpty) const ListTile(title: Text('No saved backups found.')),
      ...backups.map((b) => Card(child: ListTile(
        leading: const Icon(Icons.restore),
        title: Text(b['label'].toString()),
        subtitle: Text(b['created_at'].toString()),
        trailing: TextButton(onPressed: restoring ? null : () => restore(b), child: const Text('Restore')),
      ))),
    ]),
  );
}
