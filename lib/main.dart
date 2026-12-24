import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:barcode_widget/barcode_widget.dart' as barcode_widget;
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import 'package:permission_handler/permission_handler.dart';
import 'admin_tools.dart';

const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

final supabase = Supabase.instance.client;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty) {
    await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
  }
  runApp(const LilMiklinShopApp());
}

class LilMiklinShopApp extends StatelessWidget {
  const LilMiklinShopApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Golden Trust Enterprise',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF176B57)),
          useMaterial3: true,
        ),
        home: supabaseUrl.isEmpty || supabaseAnonKey.isEmpty
            ? const SetupRequiredPage()
            : const AuthGate(),
      );
}

class SetupRequiredPage extends StatelessWidget {
  const SetupRequiredPage({super.key});

  @override
  Widget build(BuildContext context) => const Scaffold(
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Golden Trust Enterprise\n\nBuild configuration is incomplete. Set SUPABASE_URL and SUPABASE_ANON_KEY as secure build variables.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) => StreamBuilder<AuthState>(
        stream: supabase.auth.onAuthStateChange,
        builder: (context, snapshot) => supabase.auth.currentSession == null
            ? const StaffSignInPage()
            : const ShopDashboardPage(),
      );
}

class StaffSignInPage extends StatefulWidget {
  const StaffSignInPage({super.key});

  @override
  State<StaffSignInPage> createState() => _StaffSignInPageState();
}

class _StaffSignInPageState extends State<StaffSignInPage> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool busy = false;
  String? error;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> signIn() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await supabase.auth.signInWithPassword(
        email: email.text.trim(),
        password: password.text,
      );
    } on AuthException catch (e) {
      setState(() => error = e.message);
    } catch (_) {
      setState(() => error = 'Sign-in failed. Please try again.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(Icons.storefront, size: 64, color: Color(0xFF176B57)),
                    const SizedBox(height: 16),
                    const Text('Golden Trust Enterprise', textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
                    const Text('Owner & Staff Portal', textAlign: TextAlign.center),
                    const SizedBox(height: 32),
                    TextField(
                      controller: email,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(labelText: 'Staff email', border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: password,
                      obscureText: true,
                      onSubmitted: (_) => busy ? null : signIn(),
                      decoration: const InputDecoration(labelText: 'Password', border: OutlineInputBorder()),
                    ),
                    if (error != null) ...[
                      const SizedBox(height: 12),
                      Text(error!, style: const TextStyle(color: Colors.red)),
                    ],
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: busy ? null : signIn,
                      child: Text(busy ? 'Signing in…' : 'Sign in'),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'For authorized Golden Trust Enterprise staff only. Customers do not sign in here.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}

class ShopDashboardPage extends StatelessWidget {
  const ShopDashboardPage({super.key});

  Future<void> signOut() => supabase.auth.signOut();

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Golden Trust Enterprise'),
          actions: [IconButton(onPressed: signOut, icon: const Icon(Icons.logout))],
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text('Shop overview', style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            const Text('Owner and staff workspace'),
            const SizedBox(height: 20),
            Card(child: ListTile(leading: const Icon(Icons.contacts_outlined, color: Color(0xFF176B57)), title: const Text('Customers'), subtitle: const Text('Customer contacts and order history'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CustomersPage())))),
            Card(
              child: ListTile(
                leading: const Icon(Icons.receipt_long, color: Color(0xFF176B57)),
                title: const Text('Orders'),
                subtitle: const Text('Create, view and update shop orders'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const OrdersPage())),
              ),
            ),
            Card(child: ListTile(leading: const Icon(Icons.inventory_2_outlined, color: Color(0xFF176B57)), title: const Text('Products & inventory'), subtitle: const Text('Manage products and stock'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProductsPage())))),
            Card(child: ListTile(leading: const Icon(Icons.point_of_sale, color: Color(0xFF176B57)), title: const Text('Sales & cash counter'), subtitle: const Text('Record sales and count Ghana cedi cash'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SalesPage())))),
            Card(child: ListTile(leading: const Icon(Icons.qr_code_scanner, color: Color(0xFF176B57)), title: const Text('Scanner'), subtitle: const Text('Scan product barcodes and QR codes'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ScannerPage())))),
            Card(child: ListTile(leading: const Icon(Icons.document_scanner_outlined, color: Color(0xFF176B57)), title: const Text('Receipt & invoice scanner'), subtitle: const Text('Capture a receipt and extract its text'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ReceiptOcrPage())))),
            Card(child: ListTile(leading: const Icon(Icons.camera_alt_outlined, color: Color(0xFF176B57)), title: const Text('Camera-assisted cedi counter'), subtitle: const Text('Photograph cash, confirm denomination and count'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CediCameraAssistPage())))),
            Card(child: ListTile(leading: const Icon(Icons.sms_outlined, color: Color(0xFF176B57)), title: const Text('SMS & mNotify credits'), subtitle: const Text('Send customer SMS and check credit balance'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SmsPage())))),
            Card(child: ListTile(leading: const Icon(Icons.people_outline, color: Color(0xFF176B57)), title: const Text('Staff'), subtitle: const Text('Manage staff access and roles'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StaffPage())))),
            Card(child: ListTile(leading: const Icon(Icons.payments_outlined), title: const Text('Expenses'), subtitle: const Text('Record shop spending'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ExpensesPage())))),
            Card(child: ListTile(leading: const Icon(Icons.stars_outlined), title: const Text('Customer loyalty'), subtitle: const Text('Manage customer points and rewards'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LoyaltyPage())))),
            Card(child: ListTile(leading: const Icon(Icons.backup_outlined), title: const Text('Shop backups'), subtitle: const Text('Create owner-only data snapshots'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ShopBackupPage())))),
            Card(child: ListTile(leading: const Icon(Icons.admin_panel_settings_outlined), title: const Text('Daily closing & activity log'), subtitle: const Text('Daily cash-up report and staff activity'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminOperationsPage())))),
            Card(child: ListTile(leading: const Icon(Icons.restore), title: const Text('Restore shop backup'), subtitle: const Text('Owner-only restore from a saved snapshot'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BackupRestorePage())))),
            Card(child: ListTile(leading: const Icon(Icons.bluetooth), title: const Text('Bluetooth printing settings'), subtitle: const Text('Admin controls for receipt printing'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BluetoothPrintingSettingsPage())))),
            Card(child: ListTile(leading: const Icon(Icons.bar_chart, color: Color(0xFF176B57)), title: const Text('Reports'), subtitle: const Text('Sales, orders and stock summary'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ReportsPage())))),
            const SizedBox(height: 16),
            const Text('Use Staff to link existing Supabase Auth accounts to the shop.', style: TextStyle(fontSize: 12, color: Colors.black54)),
          ],
        ),
      );
}

class _ModuleTile extends StatelessWidget {
  const _ModuleTile(this.icon, this.title, this.subtitle);
  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Card(
        child: ListTile(
          leading: Icon(icon, color: const Color(0xFF176B57)),
          title: Text(title),
          subtitle: Text(subtitle),
          trailing: const Icon(Icons.chevron_right),
        ),
      );
}




class BluetoothPrintingSettingsPage extends StatefulWidget {
  const BluetoothPrintingSettingsPage({super.key});
  @override
  State<BluetoothPrintingSettingsPage> createState() => _BluetoothPrintingSettingsPageState();
}

class _BluetoothPrintingSettingsPageState extends State<BluetoothPrintingSettingsPage> {
  bool loading = true;
  bool saving = false;
  bool isOwner = false;
  bool enabled = false;
  String? error;

  @override
  void initState() { super.initState(); load(); }

  Future<void> load() async {
    setState(() { loading = true; error = null; });
    try {
      final uid = supabase.auth.currentUser!.id;
      final staff = await supabase.from('staff').select('is_owner').eq('user_id', uid).maybeSingle();
      isOwner = staff?['is_owner'] == true;
      if (isOwner) {
        final row = await supabase.from('shop_settings').select('bluetooth_printing_enabled').eq('id', 'main').maybeSingle();
        enabled = row?['bluetooth_printing_enabled'] == true;
      }
    } catch (e) { error = e.toString(); }
    if (mounted) setState(() { loading = false; });
  }

  Future<void> setEnabled(bool value) async {
    setState(() { saving = true; error = null; });
    try {
      await supabase.from('shop_settings').update({
        'bluetooth_printing_enabled': value,
        'updated_by': supabase.auth.currentUser!.id,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('id', 'main');
      if (mounted) setState(() { enabled = value; saving = false; });
    } catch (e) {
      if (mounted) setState(() { error = e.toString(); saving = false; });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Bluetooth printing')),
    body: loading ? const Center(child: CircularProgressIndicator()) : !isOwner
      ? const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('Only the shop admin can change Bluetooth printing settings.')))
      : ListView(padding: const EdgeInsets.all(16), children: [
          Card(child: SwitchListTile(
            secondary: const Icon(Icons.bluetooth),
            title: const Text('Allow Bluetooth receipt printing'),
            subtitle: Text(enabled ? 'ON — staff can print receipts' : 'OFF — Bluetooth printing is blocked for staff'),
            value: enabled,
            onChanged: saving ? null : setEnabled,
          )),
          const SizedBox(height: 8),
          const Text('Pair the thermal printer with this Android phone in Bluetooth settings before printing. The admin switch applies to all staff accounts.', style: TextStyle(color: Colors.black54)),
          if (saving) const Padding(padding: EdgeInsets.all(12), child: Center(child: CircularProgressIndicator())),
          if (error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(error!, style: const TextStyle(color: Colors.red))),
        ]),
  );
}

class SalesPage extends StatefulWidget {
  const SalesPage({super.key});
  @override
  State<SalesPage> createState() => _SalesPageState();
}

class _SalesPageState extends State<SalesPage> {
  late Future<List<Map<String, dynamic>>> salesFuture;
  @override
  void initState() { super.initState(); loadSales(); }
  void loadSales() {
    salesFuture = supabase.from('sales').select().order('created_at', ascending: false);
  }
  Future<void> refreshSales() async { setState(loadSales); await salesFuture; }
  void showReceipt(Map<String, dynamic> sale) {
    final items = sale['items'] is List ? List<Map<String,dynamic>>.from((sale['items'] as List).map((x)=>Map<String,dynamic>.from(x as Map))) : <Map<String,dynamic>>[];
    final lines = <String>[
      'GOLDEN TRUST ENTERPRISE',
      'SALES RECEIPT',
      'Receipt: '+(sale['sale_number']?.toString() ?? sale['id']?.toString() ?? ''),
      'Date: '+(sale['created_at']?.toString() ?? ''),
      '--------------------------------',
      ...items.map((x)=>(x['name']?.toString() ?? 'Item')+'  x'+(x['quantity']?.toString() ?? '1')+'  GH₵ '+(x['line_total']?.toString() ?? '0')),
      '--------------------------------',
      'Subtotal: GH₵ '+(sale['subtotal']?.toString() ?? '0'),
      'Discount: GH₵ '+(sale['discount']?.toString() ?? '0'),
      'TOTAL: GH₵ '+(sale['total']?.toString() ?? '0'),
      'Payment: '+(sale['payment_method']?.toString() ?? ''),
      'Status: '+(sale['payment_status']?.toString() ?? ''),
      'Thank you for shopping with us!',
    ];
    final receipt=lines.join('\n');
    showDialog<void>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Sales receipt'),content:SizedBox(width:360,child:SingleChildScrollView(child:SelectableText(receipt))),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Close')),OutlinedButton.icon(onPressed:()=>printReceipt(receipt),icon:const Icon(Icons.bluetooth),label:const Text('Print')),FilledButton.icon(onPressed:(){Clipboard.setData(ClipboardData(text:receipt));Navigator.pop(ctx);ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Receipt copied.')));},icon:const Icon(Icons.copy),label:const Text('Copy'))]));
  }

  Future<void> printReceipt(String receipt) async {
    try {
      final setting = await supabase.from('shop_settings').select('bluetooth_printing_enabled').eq('id', 'main').maybeSingle();
      if (setting?['bluetooth_printing_enabled'] != true) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Bluetooth printing is disabled by the admin.')));
        return;
      }
      var permission = await PrintBluetoothThermal.isPermissionBluetoothGranted;
      if (!permission) {
        permission = (await Permission.bluetoothConnect.request()).isGranted;
      }
      if (!permission || !await PrintBluetoothThermal.isPermissionBluetoothGranted) {
        throw Exception('Nearby devices permission is required. Allow it when Android asks, then try printing again.');
      }
      final bluetoothOn = await PrintBluetoothThermal.bluetoothEnabled;
      if (!bluetoothOn) throw Exception('Turn on Bluetooth and try again.');
      final paperWidth = await showDialog<int>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Choose receipt paper size'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            ListTile(title: const Text('58mm thermal paper'), subtitle: const Text('Compact receipt layout'), onTap: () => Navigator.pop(ctx, 32)),
            ListTile(title: const Text('80mm thermal paper'), subtitle: const Text('Wider receipt layout'), onTap: () => Navigator.pop(ctx, 48)),
          ]),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel'))],
        ),
      );
      if (paperWidth == null || !mounted) return;
      final devices = await PrintBluetoothThermal.pairedBluetooths;
      if (devices.isEmpty) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Pair a Bluetooth thermal printer in Android Bluetooth settings first.')));
        return;
      }
      if (!mounted) return;
      final selected = await showDialog<BluetoothInfo>(context: context, builder: (ctx) => AlertDialog(
        title: const Text('Choose Bluetooth printer'),
        content: SizedBox(width: 360, child: ListView(shrinkWrap: true, children: devices.map((d) => ListTile(
          leading: const Icon(Icons.print),
          title: Text(d.name),
          subtitle: Text(d.macAdress),
          onTap: () => Navigator.pop(ctx, d),
        )).toList())),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel'))],
      ));
      if (selected == null) return;
      final connected = await PrintBluetoothThermal.connect(macPrinterAddress: selected.macAdress);
      if (!connected) throw Exception('Could not connect to the printer.');
      final wrapped = receipt.split('\n').map((line) {
        final words = line.split(RegExp(r'\s+'));
        final out = <String>[];
        var current = '';
        for (final word in words) {
          if (word.isEmpty) continue;
          if (current.isEmpty) {
            current = word;
          } else if ((current.length + word.length + 1) <= paperWidth) {
            current += ' ' + word;
          } else {
            out.add(current);
            current = word;
          }
        }
        if (current.isNotEmpty) out.add(current);
        return out.join('\n');
      }).join('\n');
      final printed = await PrintBluetoothThermal.writeString(printText: PrintTextSize(size: 1, text: wrapped + '\n\n'));
      await PrintBluetoothThermal.disconnect;
      if (!printed) throw Exception('The printer did not accept the receipt.');
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Receipt sent to Bluetooth printer.')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Bluetooth print failed: $e')));
    }
  }

  Future<void> recordSale() async {
    final saved = await showDialog<bool>(context: context, builder: (_) => const SaleDialog());
    if (saved == true && mounted) {
      setState(loadSales);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Sale recorded successfully')));
    }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Sales & cash counter')),
    floatingActionButton: FloatingActionButton.extended(onPressed: recordSale, icon: const Icon(Icons.add), label: const Text('Record sale')),
    body: Column(children: [
      Padding(padding: const EdgeInsets.all(12), child: SizedBox(width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MoneyCounterPage())),
          icon: const Icon(Icons.calculate), label: const Text('Open Ghana cedi money counter'),
        ),
      )),
      Padding(padding: const EdgeInsets.fromLTRB(12, 0, 12, 8), child: SizedBox(width: double.infinity, child: FilledButton.tonalIcon(
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CashManagementPage())).then((_) { if (mounted) setState(loadSales); }),
        icon: const Icon(Icons.account_balance_wallet), label: const Text('Cash opening, cash-in/out & closing'),
      ))),
      Expanded(child: RefreshIndicator(
        onRefresh: refreshSales,
        child: FutureBuilder<List<Map<String, dynamic>>>(
          future: salesFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
            if (snapshot.hasError) return ListView(children: [
              const SizedBox(height: 80), const Center(child: Text('Could not load sales')),
              Padding(padding: const EdgeInsets.all(16), child: Text(snapshot.error.toString())),
              Center(child: TextButton(onPressed: () => setState(loadSales), child: const Text('Retry'))),
            ]);
            final rows = snapshot.data ?? [];
            if (rows.isEmpty) return ListView(children: const [
              SizedBox(height: 100), Icon(Icons.point_of_sale, size: 52, color: Colors.black38),
              Center(child: Text('No sales recorded yet')),
            ]);
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 90),
              itemCount: rows.length,
              separatorBuilder: (_, __) => const SizedBox(height: 4),
              itemBuilder: (context, i) {
                final s = rows[i];
                final amount = (s['total'] as num?)?.toDouble() ?? 0;
                return Card(child: ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.receipt)),
                  title: Text(s['sale_number']?.toString() ?? 'Sale'),
                  subtitle: Text((s['payment_method'] ?? 'cash').toString() + ' • ' + (s['payment_status'] ?? '').toString()),
                  trailing: Text('GH₵ ' + amount.toStringAsFixed(2), style: const TextStyle(fontWeight: FontWeight.bold)),
                  onTap: () => showReceipt(s),
                ));
              },
            );
          },
        ),
      )),
    ]),
  );
}

class SaleDialog extends StatefulWidget {
  const SaleDialog({super.key});
  @override
  State<SaleDialog> createState() => _SaleDialogState();
}

class _SaleDialogState extends State<SaleDialog> {
  final formKey = GlobalKey<FormState>();
  final item = TextEditingController();
  final qty = TextEditingController(text: '1');
  final price = TextEditingController();
  final discount = TextEditingController(text: '0');
  final received = TextEditingController();
  final notes = TextEditingController();
  final customerPhone = TextEditingController();
  String method = 'cash';
  bool saving = false;
  bool productsLoading = true;
  String? error;
  List<Map<String, dynamic>> products = [];
  Map<String, dynamic>? selectedProduct;

  double get subtotal => (double.tryParse(qty.text) ?? 0) * (double.tryParse(price.text) ?? 0);
  double get total => (subtotal - (double.tryParse(discount.text) ?? 0)).clamp(0, double.infinity).toDouble();
  double get change => ((double.tryParse(received.text) ?? 0) - total).clamp(0, double.infinity).toDouble();

  @override
  void initState() {
    super.initState();
    loadProducts();
  }

  Future<void> loadProducts() async {
    try {
      final rows = await supabase.from('products').select('id,name,selling_price,stock_quantity').eq('is_active', true).order('name');
      products = List<Map<String, dynamic>>.from(rows);
    } catch (e) {
      error = 'Could not load inventory products: $e';
    }
    if (mounted) setState(() => productsLoading = false);
  }

  @override
  void dispose() {
    item.dispose(); qty.dispose(); price.dispose(); discount.dispose();
    received.dispose(); notes.dispose(); customerPhone.dispose(); super.dispose();
  }

  Widget field(TextEditingController c, String label, {TextInputType type = TextInputType.text, String? Function(String?)? validator}) =>
    Padding(padding: const EdgeInsets.only(bottom: 10), child: TextFormField(
      controller: c, keyboardType: type, onChanged: (_) => setState(() {}),
      decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()), validator: validator,
    ));

  Future<void> save() async {
    if (!formKey.currentState!.validate()) return;
    if (method == 'cash' && (double.tryParse(received.text) ?? 0) < total) {
      setState(() => error = 'Amount received must cover the sale total.');
      return;
    }
    setState(() { saving = true; error = null; });
    try {
      final uid = supabase.auth.currentUser!.id;
      final openSessions = await supabase.from('cash_sessions').select('id').eq('user_id', uid).eq('status', 'open').limit(1);
      final sessionId = openSessions.isNotEmpty ? openSessions.first['id'] : null;
      final quantity = double.parse(qty.text);
      final saleId = await supabase.rpc('record_shop_sale', params: {
        'p_sale': {
          'cash_session_id': method == 'cash' ? sessionId : null,
          'items': [{
            'name': item.text.trim(),
            'quantity': quantity,
            'unit_price': double.parse(price.text),
            'line_total': subtotal,
            if (selectedProduct != null) 'product_id': selectedProduct!['id'],
          }],
          'subtotal': subtotal,
          'discount': double.parse(discount.text),
          'total': total,
          'payment_method': method,
          'amount_received': double.tryParse(received.text) ?? total,
          'change_given': method == 'cash' ? change : 0,
          'payment_status': 'paid',
          'customer_phone': customerPhone.text.trim().isEmpty ? null : customerPhone.text.trim(),
          'notes': notes.text.trim().isEmpty ? null : notes.text.trim(),
        },
        'p_product_id': selectedProduct?['id'],
        'p_quantity': selectedProduct == null ? null : quantity,
      });

      final recipient = customerPhone.text.trim();
      if (recipient.isNotEmpty) {
        try {
          final saleNumber = 'SALE-${saleId.toString().substring(0, 8).toUpperCase()}';
          final receipt = [
            'GOLDEN TRUST ENTERPRISE',
            'SALES RECEIPT',
            'Receipt: $saleNumber',
            'Date: ${DateTime.now().toUtc().toIso8601String()}',
            '--------------------------------',
            '${item.text.trim()}  x$quantity  GH₵ ${subtotal.toStringAsFixed(1)}',
            '--------------------------------',
            'Subtotal: GH₵ ${subtotal.toStringAsFixed(1)}',
            'Discount: GH₵ ${double.parse(discount.text).toStringAsFixed(1)}',
            'TOTAL: GH₵ ${total.toStringAsFixed(1)}',
            'Payment: $method',
            'Status: paid',
            'Thank you for shopping with us!',
          ].join('\n');
          final sms = await supabase.functions.invoke('mnotify', body: {
            'action': 'send',
            'recipient': recipient,
            'message': receipt,
          });
          final smsData = Map<String, dynamic>.from(sms.data as Map);
          if (smsData['success'] != true) {
            throw Exception(smsData['error'] ?? 'SMS was not accepted by mNotify');
          }
        } catch (smsError) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Sale saved, but automatic SMS failed: $smsError')),
            );
          }
        }
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() { error = e.toString(); saving = false; });
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Record sale'),
    content: SizedBox(width: 420, child: Form(key: formKey, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
      if (productsLoading) const LinearProgressIndicator(),
      TextFormField(controller: customerPhone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Customer phone for automatic receipt SMS (optional)', hintText: '0241234567', border: OutlineInputBorder())),
      const SizedBox(height: 10),
      DropdownButtonFormField<String>(
        value: selectedProduct?['id']?.toString(),
        isExpanded: true,
        decoration: const InputDecoration(labelText: 'Link inventory product (optional)', border: OutlineInputBorder()),
        items: products.map((p) => DropdownMenuItem<String>(
          value: p['id'].toString(),
          child: Text('${p['name']} • Stock: ${p['stock_quantity']}'),
        )).toList(),
        onChanged: saving ? null : (id) {
          setState(() {
            selectedProduct = id == null ? null : products.firstWhere((p) => p['id'].toString() == id);
            if (selectedProduct != null) {
              item.text = selectedProduct!['name'].toString();
              price.text = (selectedProduct!['selling_price'] ?? 0).toString();
            }
          });
        },
      ),
      if (selectedProduct != null) Padding(
        padding: const EdgeInsets.only(top: 6, bottom: 10),
        child: Align(alignment: Alignment.centerLeft, child: Text(
          'Available stock: ${selectedProduct!['stock_quantity']} • Stock is checked and reduced when this sale is saved.',
          style: const TextStyle(color: Colors.black54),
        )),
      ),
      field(item, 'Item description', validator: (v) => v == null || v.trim().isEmpty ? 'Enter item' : null),
      field(qty, 'Quantity', type: const TextInputType.numberWithOptions(decimal: true), validator: (v) => (double.tryParse(v ?? '') ?? 0) <= 0 ? 'Enter quantity above zero' : null),
      field(price, 'Unit price (GH₵)', type: const TextInputType.numberWithOptions(decimal: true), validator: (v) => (double.tryParse(v ?? '') ?? -1) < 0 ? 'Enter valid price' : null),
      field(discount, 'Discount (GH₵)', type: const TextInputType.numberWithOptions(decimal: true), validator: (v) => (double.tryParse(v ?? '') ?? -1) < 0 ? 'Enter valid discount' : null),
      DropdownButtonFormField<String>(
        value: method, decoration: const InputDecoration(labelText: 'Payment method', border: OutlineInputBorder()),
        items: const [
          DropdownMenuItem(value: 'cash', child: Text('Cash')),
          DropdownMenuItem(value: 'mtn_momo', child: Text('MTN MoMo')),
          DropdownMenuItem(value: 'telecel_cash', child: Text('Telecel Cash')),
          DropdownMenuItem(value: 'at_money', child: Text('AT Money')),
          DropdownMenuItem(value: 'bank_transfer', child: Text('Bank transfer')),
          DropdownMenuItem(value: 'other', child: Text('Other')),
        ], onChanged: (v) => setState(() => method = v ?? 'cash'),
      ),
      const SizedBox(height: 10),
      if (method == 'cash') field(received, 'Cash received (GH₵)', type: const TextInputType.numberWithOptions(decimal: true), validator: (v) => (double.tryParse(v ?? '') ?? -1) < 0 ? 'Enter amount received' : null),
      field(notes, 'Notes (optional)'),
      Align(alignment: Alignment.centerRight, child: Text('Total: GH₵ ' + total.toStringAsFixed(2), style: const TextStyle(fontWeight: FontWeight.bold))),
      if (method == 'cash') Align(alignment: Alignment.centerRight, child: Text('Change: GH₵ ' + change.toStringAsFixed(2))),
      if (error != null) Text(error!, style: const TextStyle(color: Colors.red)),
    ])))),
    actions: [
      TextButton(onPressed: saving ? null : () => Navigator.pop(context), child: const Text('Cancel')),
      FilledButton(onPressed: saving ? null : save, child: Text(saving ? 'Saving…' : 'Save sale')),
    ],
  );
}

class MoneyCounterPage extends StatefulWidget {
  const MoneyCounterPage({super.key});
  @override
  State<MoneyCounterPage> createState() => _MoneyCounterPageState();
}

class _MoneyCounterPageState extends State<MoneyCounterPage> {
  static const denominations = <double>[200, 100, 50, 20, 10, 5, 2, 1, 1.0, 0.50, 0.20, 0.10, 0.05, 0.01];
  static const labels = <String>['GH₵200 notes','GH₵100 notes','GH₵50 notes','GH₵20 notes','GH₵10 notes','GH₵5 notes','GH₵2 notes','GH₵1 notes','GH₵1 coins','50 pesewas','20 pesewas','10 pesewas','5 pesewas','1 pesewa'];
  late final List<TextEditingController> counts;
  @override
  void initState() { super.initState(); counts = List.generate(denominations.length, (_) => TextEditingController(text: '0')); }
  @override
  void dispose() { for (final c in counts) { c.dispose(); } super.dispose(); }
  double get total {
    double sum = 0;
    for (var i = 0; i < denominations.length; i++) { sum += denominations[i] * (int.tryParse(counts[i].text) ?? 0); }
    return sum;
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Ghana cedi money counter'), actions: [IconButton(onPressed: () => setState(() { for (final c in counts) { c.text = '0'; } }), icon: const Icon(Icons.refresh))]),
    body: Column(children: [
      Expanded(child: ListView.builder(
        padding: const EdgeInsets.all(12), itemCount: denominations.length,
        itemBuilder: (context, i) => Card(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), child: Row(children: [
          Expanded(child: Text(labels[i])),
          SizedBox(width: 90, child: TextField(controller: counts[i], keyboardType: TextInputType.number, onChanged: (_) => setState(() {}), decoration: const InputDecoration(labelText: 'Count', border: OutlineInputBorder()))),
          const SizedBox(width: 10),
          SizedBox(width: 75, child: Text('GH₵ ' + (denominations[i] * (int.tryParse(counts[i].text) ?? 0)).toStringAsFixed(2))),
        ]))),
      )),
      Container(width: double.infinity, padding: const EdgeInsets.all(18), color: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: Text('Total cash: GH₵ ' + total.toStringAsFixed(2), textAlign: TextAlign.center, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold))),
    ]),
  );
}

class ProductsPage extends StatefulWidget {
  const ProductsPage({super.key});
  @override
  State<ProductsPage> createState() => _ProductsPageState();
}

class _ProductsPageState extends State<ProductsPage> {
  late Future<List<Map<String, dynamic>>> productsFuture;
  @override
  void initState() { super.initState(); loadProducts(); }
  void loadProducts() {
    productsFuture = supabase.from('products').select().eq('is_active', true).order('name');
  }
  Future<void> refreshProducts() async { setState(loadProducts); await productsFuture; }
  Future<void> addProduct() async {
    final saved = await showDialog<bool>(context: context, builder: (_) => const ProductDialog());
    if (saved == true && mounted) {
      setState(loadProducts);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Product added successfully')));
    }
  }
  Future<void> editProduct(Map<String, dynamic> product) async {
    final saved = await showDialog<bool>(context: context, builder: (_) => ProductDialog(product: product));
    if (saved == true && mounted) {
      setState(loadProducts);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Product updated successfully')));
    }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Products & inventory')),
    floatingActionButton: FloatingActionButton.extended(onPressed: addProduct, icon: const Icon(Icons.add), label: const Text('Add product')),
    body: RefreshIndicator(
      onRefresh: refreshProducts,
      child: FutureBuilder<List<Map<String, dynamic>>>(
        future: productsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (snapshot.hasError) return ListView(children: [
            const SizedBox(height: 100),
            const Center(child: Text('Could not load products.')),
            Padding(padding: const EdgeInsets.all(16), child: Text(snapshot.error.toString(), textAlign: TextAlign.center)),
            Center(child: OutlinedButton(onPressed: () => setState(loadProducts), child: const Text('Retry'))),
          ]);
          final products = snapshot.data ?? [];
          if (products.isEmpty) return ListView(children: const [
            SizedBox(height: 130), Icon(Icons.inventory_2_outlined, size: 54, color: Colors.black38),
            SizedBox(height: 12), Center(child: Text('No products yet')),
            Center(child: Text('Tap “Add product” to add your first product.')),
          ]);
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
            itemCount: products.length,
            separatorBuilder: (_, __) => const SizedBox(height: 4),
            itemBuilder: (context, index) {
              final p = products[index];
              final stockValue = (p['stock_quantity'] as num?)?.toDouble() ?? 0;
              final limit = (p['low_stock_threshold'] as num?)?.toDouble() ?? 5;
              final low = stockValue <= limit;
              final priceValue = (p['selling_price'] as num?)?.toDouble() ?? 0;
              final stockText = stockValue.toStringAsFixed(stockValue % 1 == 0 ? 0 : 2);
              final skuText = p['sku'] == null || p['sku'].toString().isEmpty ? 'No SKU' : 'SKU: ' + p['sku'].toString();
              return Card(child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: low ? Colors.orange.shade100 : Colors.green.shade100,
                  child: Icon(Icons.inventory_2, color: low ? Colors.orange.shade900 : Colors.green.shade800),
                ),
                title: Text(p['name']?.toString() ?? 'Product'),
                subtitle: Text('Stock: ' + stockText + (low ? ' • LOW STOCK' : '') + '\n' + skuText),
                isThreeLine: true,
                trailing: Text('GH₵ ' + priceValue.toStringAsFixed(2), style: const TextStyle(fontWeight: FontWeight.bold)),
                onTap: () => editProduct(p),
              ));
            },
          );
        },
      ),
    ),
  );
}

class ProductDialog extends StatefulWidget {
  const ProductDialog({super.key, this.product});
  final Map<String, dynamic>? product;
  @override
  State<ProductDialog> createState() => _ProductDialogState();
}

class _ProductDialogState extends State<ProductDialog> {
  final formKey = GlobalKey<FormState>();
  late final TextEditingController name, sku, barcode, category, cost, selling, stock, threshold;
  bool saving = false;
  String? error;
  bool get editing => widget.product != null;

  @override
  void initState() {
    super.initState();
    final p = widget.product ?? {};
    name = TextEditingController(text: p['name']?.toString() ?? '');
    sku = TextEditingController(text: p['sku']?.toString() ?? '');
    barcode = TextEditingController(text: p['barcode']?.toString() ?? '');
    category = TextEditingController(text: p['category']?.toString() ?? '');
    cost = TextEditingController(text: editing ? (p['cost_price'] ?? 0).toString() : '');
    selling = TextEditingController(text: editing ? (p['selling_price'] ?? 0).toString() : '');
    stock = TextEditingController(text: editing ? (p['stock_quantity'] ?? 0).toString() : '0');
    threshold = TextEditingController(text: editing ? (p['low_stock_threshold'] ?? 5).toString() : '5');
  }

  @override
  void dispose() {
    name.dispose(); sku.dispose(); barcode.dispose(); category.dispose();
    cost.dispose(); selling.dispose(); stock.dispose(); threshold.dispose();
    super.dispose();
  }

  String? validAmount(String? v) {
    final n = double.tryParse(v ?? '');
    return n == null || n < 0 ? 'Enter a valid amount' : null;
  }

  Widget field(TextEditingController controller, String label, {String? Function(String?)? validator, TextInputType keyboard = TextInputType.text}) =>
    Padding(padding: const EdgeInsets.only(bottom: 12), child: TextFormField(
      controller: controller, keyboardType: keyboard,
      decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
      validator: validator,
    ));

  Future<void> scanProductBarcode() async {
    final value = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const ProductBarcodeScanPage()),
    );
    if (value != null && value.isNotEmpty && mounted) {
      setState(() => barcode.text = value);
    }
  }

  Future<void> save() async {
    if (!formKey.currentState!.validate()) return;
    setState(() { saving = true; error = null; });
    final data = <String, dynamic>{
      'name': name.text.trim(),
      'sku': sku.text.trim().isEmpty ? null : sku.text.trim(),
      'barcode': barcode.text.trim().isEmpty ? null : barcode.text.trim(),
      'category': category.text.trim().isEmpty ? null : category.text.trim(),
      'cost_price': double.parse(cost.text),
      'selling_price': double.parse(selling.text),
      'stock_quantity': double.parse(stock.text),
      'low_stock_threshold': double.parse(threshold.text),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
    try {
      if (editing) {
        await supabase.from('products').update(data).eq('id', widget.product!['id']);
      } else {
        data['created_by'] = supabase.auth.currentUser!.id;
        await supabase.from('products').insert(data);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      setState(() { error = e.toString(); saving = false; });
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(editing ? 'Edit product' : 'Add product'),
    content: SizedBox(width: 420, child: Form(
      key: formKey,
      child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        field(name, 'Product name', validator: (v) => v == null || v.trim().isEmpty ? 'Enter product name' : null),
        field(sku, 'SKU (optional)'),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: field(barcode, 'Barcode (optional)')),
          IconButton(
            tooltip: 'Show barcode label',
            onPressed: () => showDialog<void>(context: context, builder: (ctx) => AlertDialog(
              title: const Text('Product barcode label'),
              content: SizedBox(width: 300, child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(name.text.trim().isEmpty ? 'Product' : name.text.trim()),
                const SizedBox(height: 12),
                if (barcode.text.trim().isEmpty) const Text('Enter or scan a barcode first.')
                else barcode_widget.BarcodeWidget(barcode: barcode_widget.Barcode.code128(), data: barcode.text.trim(), width: 270, height: 85, drawText: true),
              ])),
              actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close'))],
            )),
            icon: const Icon(Icons.qr_code_2),
          ),
          const SizedBox(width: 8),
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: IconButton.filledTonal(
              tooltip: 'Scan product barcode',
              onPressed: saving ? null : scanProductBarcode,
              icon: const Icon(Icons.qr_code_scanner),
            ),
          ),
        ]),
        field(category, 'Category (optional)'),
        field(cost, 'Cost price (GH₵)', keyboard: const TextInputType.numberWithOptions(decimal: true), validator: validAmount),
        field(selling, 'Selling price (GH₵)', keyboard: const TextInputType.numberWithOptions(decimal: true), validator: validAmount),
        field(stock, 'Stock quantity', keyboard: const TextInputType.numberWithOptions(decimal: true), validator: validAmount),
        field(threshold, 'Low-stock alert at', keyboard: const TextInputType.numberWithOptions(decimal: true), validator: validAmount),
        if (error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(error!, style: const TextStyle(color: Colors.red))),
      ])),
    )),
    actions: [
      TextButton(onPressed: saving ? null : () => Navigator.pop(context), child: const Text('Cancel')),
      FilledButton(onPressed: saving ? null : save, child: Text(saving ? 'Saving…' : editing ? 'Save changes' : 'Save product')),
    ],
  );
}

class OrdersPage extends StatefulWidget {
  const OrdersPage({super.key});

  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> {
  late Future<List<Map<String, dynamic>>> ordersFuture;

  @override
  void initState() {
    super.initState();
    loadOrders();
  }

  void loadOrders() {
    ordersFuture = supabase.from('orders').select().order('created_at', ascending: false);
  }

  Future<void> refreshOrders() async {
    setState(loadOrders);
    await ordersFuture;
  }

  Future<void> createOrder() async {
    final created = await showDialog<bool>(
      context: context,
      builder: (_) => const CreateOrderDialog(),
    );
    if (created == true && mounted) {
      setState(loadOrders);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Order created successfully')));
    }
  }

  Future<void> changeStatus(Map<String, dynamic> order) async {
    const statuses = ['pending', 'processing', 'ready', 'completed', 'cancelled'];
    String selected = order['order_status'] as String? ?? 'pending';
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(order['order_number']?.toString() ?? 'Order status'),
        content: DropdownButtonFormField<String>(
          value: selected,
          decoration: const InputDecoration(labelText: 'Order status'),
          items: statuses.map((s) => DropdownMenuItem(value: s, child: Text(s.toUpperCase()))).toList(),
          onChanged: (value) {
            if (value != null) selected = value;
          },
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, selected), child: const Text('Save')),
        ],
      ),
    );
    if (result == null) return;
    try {
      await supabase.from('orders').update({
        'order_status': result,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('id', order['id']);
      if (mounted) {
        setState(loadOrders);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Order status updated')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not update order: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Orders')),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: createOrder,
          icon: const Icon(Icons.add),
          label: const Text('New order'),
        ),
        body: RefreshIndicator(
          onRefresh: refreshOrders,
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: ordersFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return ListView(children: [
                  const SizedBox(height: 100),
                  const Icon(Icons.error_outline, size: 44),
                  const Center(child: Text('Could not load orders.')),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(snapshot.error.toString(), textAlign: TextAlign.center),
                  ),
                  Center(child: OutlinedButton(onPressed: () => setState(loadOrders), child: const Text('Retry'))),
                ]);
              }
              final orders = snapshot.data ?? [];
              if (orders.isEmpty) {
                return ListView(children: const [
                  SizedBox(height: 130),
                  Icon(Icons.receipt_long, size: 54, color: Colors.black38),
                  SizedBox(height: 12),
                  Center(child: Text('No orders yet')),
                  Center(child: Text('Tap “New order” to create your first order.')),
                ]);
              }
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
                itemCount: orders.length,
                separatorBuilder: (_, __) => const SizedBox(height: 4),
                itemBuilder: (context, index) {
                  final order = orders[index];
                  final total = (order['total'] as num?)?.toDouble() ?? 0;
                  return Card(
                    child: ListTile(
                      leading: const CircleAvatar(child: Icon(Icons.receipt_long)),
                      title: Text(order['order_number']?.toString() ?? 'Order'),
                      subtitle: Text(
                        '${order['customer_name']} • ${order['order_status']}\n${order['payment_method']} • ${order['payment_status']}',
                      ),
                      isThreeLine: true,
                      trailing: Text('GH₵ ${total.toStringAsFixed(2)}',
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      onTap: () => changeStatus(order),
                    ),
                  );
                },
              );
            },
          ),
        ),
      );
}

class CreateOrderDialog extends StatefulWidget {
  const CreateOrderDialog({super.key});

  @override
  State<CreateOrderDialog> createState() => _CreateOrderDialogState();
}

class _CreateOrderDialogState extends State<CreateOrderDialog> {
  final formKey = GlobalKey<FormState>();
  final customer = TextEditingController();
  final phone = TextEditingController();
  final address = TextEditingController();
  final itemName = TextEditingController();
  final quantity = TextEditingController(text: '1');
  final price = TextEditingController();
  final discount = TextEditingController(text: '0');
  final notes = TextEditingController();
  String paymentMethod = 'cash';
  String paymentStatus = 'pending';
  bool saving = false;
  String? error;

  double get subtotal {
    final q = int.tryParse(quantity.text) ?? 0;
    final p = double.tryParse(price.text) ?? 0;
    return q * p;
  }

  double get total {
    final d = double.tryParse(discount.text) ?? 0;
    return (subtotal - d).clamp(0, double.infinity).toDouble();
  }

  @override
  void dispose() {
    customer.dispose();
    phone.dispose();
    address.dispose();
    itemName.dispose();
    quantity.dispose();
    price.dispose();
    discount.dispose();
    notes.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (!formKey.currentState!.validate()) return;
    setState(() {
      saving = true;
      error = null;
    });
    try {
      final userId = supabase.auth.currentUser!.id;
      await supabase.from('orders').insert({
        'customer_name': customer.text.trim(),
        'customer_phone': phone.text.trim(),
        'customer_address': address.text.trim().isEmpty ? null : address.text.trim(),
        'items': [
          {
            'name': itemName.text.trim(),
            'quantity': int.parse(quantity.text),
            'unit_price': double.parse(price.text),
            'line_total': subtotal,
          }
        ],
        'subtotal': subtotal,
        'discount': double.parse(discount.text),
        'total': total,
        'payment_method': paymentMethod,
        'payment_status': paymentStatus,
        'order_status': 'pending',
        'notes': notes.text.trim().isEmpty ? null : notes.text.trim(),
        'created_by': userId,
      });
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      setState(() {
        error = e.toString();
        saving = false;
      });
    }
  }

  Widget field(TextEditingController controller, String label,
      {TextInputType keyboard = TextInputType.text, String? Function(String?)? validator}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(
          controller: controller,
          keyboardType: keyboard,
          decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
          validator: validator,
        ),
      );

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Create order'),
        content: SizedBox(
          width: 420,
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  field(customer, 'Customer name', validator: (v) => v == null || v.trim().isEmpty ? 'Enter customer name' : null),
                  field(phone, 'Customer phone', keyboard: TextInputType.phone,
                      validator: (v) => v == null || v.trim().isEmpty ? 'Enter customer phone' : null),
                  field(address, 'Customer address (optional)'),
                  const Divider(),
                  const Align(alignment: Alignment.centerLeft, child: Text('First order item', style: TextStyle(fontWeight: FontWeight.bold))),
                  field(itemName, 'Product / item name', validator: (v) => v == null || v.trim().isEmpty ? 'Enter item name' : null),
                  field(quantity, 'Quantity', keyboard: TextInputType.number,
                      validator: (v) => (int.tryParse(v ?? '') ?? 0) < 1 ? 'Enter a quantity above zero' : null),
                  field(price, 'Unit price (GH₵)', keyboard: const TextInputType.numberWithOptions(decimal: true),
                      validator: (v) => (double.tryParse(v ?? '') ?? -1) < 0 ? 'Enter a valid price' : null),
                  field(discount, 'Discount (GH₵)', keyboard: const TextInputType.numberWithOptions(decimal: true),
                      validator: (v) => (double.tryParse(v ?? '') ?? -1) < 0 ? 'Enter a valid discount' : null),
                  DropdownButtonFormField<String>(
                    value: paymentMethod,
                    decoration: const InputDecoration(labelText: 'Payment method', border: OutlineInputBorder()),
                    items: const [
                      DropdownMenuItem(value: 'cash', child: Text('Cash')),
                      DropdownMenuItem(value: 'mtn_momo', child: Text('MTN MoMo')),
                      DropdownMenuItem(value: 'telecel_cash', child: Text('Telecel Cash')),
                      DropdownMenuItem(value: 'at_money', child: Text('AT Money')),
                      DropdownMenuItem(value: 'bank_transfer', child: Text('Bank transfer')),
                      DropdownMenuItem(value: 'other', child: Text('Other')),
                    ],
                    onChanged: (v) => setState(() => paymentMethod = v ?? 'cash'),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: paymentStatus,
                    decoration: const InputDecoration(labelText: 'Payment status', border: OutlineInputBorder()),
                    items: const [
                      DropdownMenuItem(value: 'pending', child: Text('Pending')),
                      DropdownMenuItem(value: 'paid', child: Text('Paid')),
                      DropdownMenuItem(value: 'partial', child: Text('Partially paid')),
                    ],
                    onChanged: (v) => setState(() => paymentStatus = v ?? 'pending'),
                  ),
                  const SizedBox(height: 12),
                  field(notes, 'Notes (optional)'),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Text('Total: GH₵ ${total.toStringAsFixed(2)}',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
                  ),
                  if (error != null) Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(error!, style: const TextStyle(color: Colors.red)),
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: saving ? null : () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: saving ? null : save, child: Text(saving ? 'Saving…' : 'Save order')),
        ],
      );
}


class StaffPage extends StatefulWidget {
  const StaffPage({super.key});
  @override
  State<StaffPage> createState() => _StaffPageState();
}

class _StaffPageState extends State<StaffPage> {
  late Future<List<Map<String, dynamic>>> staffFuture;
  bool owner = false;
  @override
  void initState() { super.initState(); load(); }
  void load() {
    staffFuture = supabase.from('staff').select().order('name');
    supabase.rpc('is_owner').then((v) { if (mounted) setState(() => owner = v == true); }).catchError((_) {});
  }
  Future<void> refresh() async { setState(load); await staffFuture; }
  Future<void> addStaff() async {
    final id = TextEditingController();
    final name = TextEditingController();
    bool isOwner = false;
    final form = GlobalKey<FormState>();
    final ok = await showDialog<bool>(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, setDialog) => AlertDialog(
      title: const Text('Link staff account'),
      content: Form(key: form, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextFormField(controller: id, decoration: const InputDecoration(labelText: 'Supabase Auth user UUID'), validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter user UUID' : null),
        TextFormField(controller: name, decoration: const InputDecoration(labelText: 'Staff name'), validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter name' : null),
        SwitchListTile(title: const Text('Owner access'), value: isOwner, onChanged: (v) => setDialog(() => isOwner = v)),
        const Text('Create the login account first in Supabase Authentication. Never enter a service-role key in this app.', style: TextStyle(fontSize: 12)),
      ]))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(onPressed: () { if (form.currentState!.validate()) Navigator.pop(ctx, true); }, child: const Text('Add staff')),
      ],
    )));
    if (ok != true) { id.dispose(); name.dispose(); return; }
    try {
      await supabase.from('staff').insert({'user_id': id.text.trim(), 'name': name.text.trim(), 'is_owner': isOwner, 'active': true});
      if (mounted) { setState(load); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Staff account linked'))); }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not add staff: ' + e.toString())));
    } finally { id.dispose(); name.dispose(); }
  }
  Future<void> changeActive(Map<String, dynamic> person, bool active) async {
    try {
      await supabase.from('staff').update({'active': active}).eq('user_id', person['user_id']);
      if (mounted) setState(load);
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()))); }
  }
  Future<void> changeRole(Map<String, dynamic> person, bool value) async {
    try {
      await supabase.from('staff').update({'is_owner': value}).eq('user_id', person['user_id']);
      if (mounted) setState(load);
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()))); }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Staff management')),
    floatingActionButton: owner ? FloatingActionButton.extended(onPressed: addStaff, icon: const Icon(Icons.person_add), label: const Text('Link staff')) : null,
    body: RefreshIndicator(onRefresh: refresh, child: FutureBuilder<List<Map<String, dynamic>>>(
      future: staffFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (snapshot.hasError) return ListView(children: [const SizedBox(height: 80), const Center(child: Text('Could not load staff')), Padding(padding: const EdgeInsets.all(16), child: Text(snapshot.error.toString()))]);
        final rows = snapshot.data ?? [];
        if (rows.isEmpty) return ListView(children: const [SizedBox(height: 100), Center(child: Text('No staff records found'))]);
        return ListView.builder(padding: const EdgeInsets.fromLTRB(12, 12, 12, 90), itemCount: rows.length, itemBuilder: (ctx, i) {
          final p = rows[i];
          final active = p['active'] == true;
          final isOwner = p['is_owner'] == true;
          return Card(child: ListTile(
            leading: CircleAvatar(child: Icon(isOwner ? Icons.admin_panel_settings : Icons.person)),
            title: Text(p['name']?.toString() ?? 'Staff'),
            subtitle: Text((isOwner ? 'Owner' : 'Staff') + ' • ' + (active ? 'Active' : 'Inactive') + '\n' + (p['user_id']?.toString() ?? '')),
            isThreeLine: true,
            trailing: owner ? PopupMenuButton<String>(onSelected: (v) {
              if (v == 'toggle') changeActive(p, !active);
              if (v == 'role') changeRole(p, !isOwner);
            }, itemBuilder: (_) => [
              PopupMenuItem(value: 'toggle', child: Text(active ? 'Deactivate' : 'Activate')),
              PopupMenuItem(value: 'role', child: Text(isOwner ? 'Remove owner access' : 'Make owner')),
            ]) : Icon(active ? Icons.check_circle : Icons.block, color: active ? Colors.green : Colors.grey),
          ));
        });
      },
    )),
  );
}

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});
  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  late Future<Map<String, dynamic>> reportFuture;
  @override
  void initState() { super.initState(); load(); }
  void load() {
    reportFuture = Future.wait([
      supabase.from('sales').select('total,payment_status,created_at'),
      supabase.from('orders').select('total,payment_status,order_status,created_at'),
      supabase.from('products').select('name,stock_quantity,low_stock_threshold,is_active'),
      supabase.from('shop_expenses').select('amount,expense_date'),
    ]).then((data) => {'sales': data[0], 'orders': data[1], 'products': data[2], 'expenses': data[3]});
  }
  Future<void> refresh() async { setState(load); await reportFuture; }
  Widget metric(String title, String value, IconData icon) => Card(child: ListTile(leading: Icon(icon, color: const Color(0xFF176B57), size: 30), title: Text(title), trailing: Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17))));
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Shop reports')),
    body: RefreshIndicator(onRefresh: refresh, child: FutureBuilder<Map<String, dynamic>>(
      future: reportFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (snapshot.hasError) return ListView(children: [const SizedBox(height: 80), const Center(child: Text('Could not load reports')), Padding(padding: const EdgeInsets.all(16), child: Text(snapshot.error.toString())), Center(child: TextButton(onPressed: () => setState(load), child: const Text('Retry')))]);
        final sales = List<Map<String, dynamic>>.from(snapshot.data!['sales'] as List);
        final orders = List<Map<String, dynamic>>.from(snapshot.data!['orders'] as List);
        final products = List<Map<String, dynamic>>.from(snapshot.data!['products'] as List);
        final expenses = List<Map<String, dynamic>>.from(snapshot.data!['expenses'] as List);
        final expenseTotal = expenses.fold<double>(0, (sum, x) => sum + ((x['amount'] as num?)?.toDouble() ?? 0));
        final paidSales = sales.where((s) => s['payment_status'] == 'paid').toList();
        final revenue = paidSales.fold<double>(0, (sum, s) => sum + ((s['total'] as num?)?.toDouble() ?? 0));
        final pendingOrders = orders.where((o) => o['order_status'] == 'pending').length;
        final lowStock = products.where((p) => p['is_active'] == true && ((p['stock_quantity'] as num?)?.toDouble() ?? 0) <= ((p['low_stock_threshold'] as num?)?.toDouble() ?? 5)).length;
        final now = DateTime.now();
        final monthSales = paidSales.where((s) {
          final d = DateTime.tryParse(s['created_at']?.toString() ?? '');
          return d != null && d.year == now.year && d.month == now.month;
        }).toList();
        final monthRevenue = monthSales.fold<double>(0, (sum, s) => sum + ((s['total'] as num?)?.toDouble() ?? 0));
        return ListView(padding: const EdgeInsets.all(16), children: [
          const Text('Sales overview', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          metric('All-time paid sales', 'GH₵ ' + revenue.toStringAsFixed(2), Icons.payments),
          metric('This month', 'GH₵ ' + monthRevenue.toStringAsFixed(2), Icons.calendar_month),
          metric('Recorded sales', sales.length.toString(), Icons.point_of_sale),
          metric('Recorded expenses', 'GH₵ ' + expenseTotal.toStringAsFixed(2), Icons.money_off),
          metric('Revenue after expenses', 'GH₵ ' + (revenue - expenseTotal).toStringAsFixed(2), Icons.account_balance),
          const SizedBox(height: 12),
          const Text('Orders overview', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          metric('Total orders', orders.length.toString(), Icons.receipt_long),
          metric('Pending orders', pendingOrders.toString(), Icons.pending_actions),
          const SizedBox(height: 12),
          const Text('Inventory overview', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          metric('Active products', products.where((p) => p['is_active'] == true).length.toString(), Icons.inventory_2),
          metric('Low-stock products', lowStock.toString(), Icons.warning_amber),
          const SizedBox(height: 8),
          const Text('Revenue includes sales marked paid. Reports use all records currently visible to your staff account.', style: TextStyle(fontSize: 12, color: Colors.black54)),
        ]);
      },
    )),
  );
}


class ScannerPage extends StatefulWidget {
  const ScannerPage({super.key});
  @override
  State<ScannerPage> createState() => _ScannerPageState();
}

class _ScannerPageState extends State<ScannerPage> {
  String? scannedValue;
  String? scannedFormat;
  bool detected = false;

  void handleDetection(BarcodeCapture capture) {
    if (detected || capture.barcodes.isEmpty) return;
    final barcode = capture.barcodes.first;
    final value = barcode.rawValue;
    if (value == null || value.isEmpty) return;
    setState(() {
      detected = true;
      scannedValue = value;
      scannedFormat = barcode.format.name.toUpperCase();
    });
  }

  void scanAgain() {
    setState(() {
      detected = false;
      scannedValue = null;
      scannedFormat = null;
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Barcode & QR scanner')),
    body: Column(children: [
      Expanded(
        flex: 5,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: MobileScanner(onDetect: handleDetection),
        ),
      ),
      Expanded(
        flex: 3,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Center(
            child: scannedValue == null
              ? const Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.center_focus_strong, size: 42, color: Color(0xFF176B57)),
                  SizedBox(height: 10),
                  Text('Point the camera at a barcode or QR code.', textAlign: TextAlign.center),
                ])
              : Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.check_circle, color: Colors.green, size: 36),
                  const SizedBox(height: 8),
                  Text('Scanned $scannedFormat', style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  SelectableText(scannedValue!, textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  FilledButton.icon(onPressed: scanAgain, icon: const Icon(Icons.qr_code_scanner), label: const Text('Scan another')),
                ]),
          ),
        ),
      ),
    ]),
  );
}


class CustomersPage extends StatefulWidget {
  const CustomersPage({super.key});
  @override
  State<CustomersPage> createState() => _CustomersPageState();
}

class _CustomersPageState extends State<CustomersPage> {
  late Future<List<Map<String, dynamic>>> customersFuture;

  @override
  void initState() {
    super.initState();
    loadCustomers();
  }

  void loadCustomers() {
    customersFuture = supabase
      .from('orders')
      .select('customer_name,customer_phone,customer_address,order_number,total,order_status,created_at')
      .order('created_at', ascending: false)
      .then((orders) {
        final grouped = <String, List<Map<String, dynamic>>>{};
        for (final order in orders) {
          final phone = (order['customer_phone'] ?? '').toString();
          if (phone.isEmpty) continue;
          grouped.putIfAbsent(phone, () => []).add(Map<String, dynamic>.from(order));
        }
        return grouped.entries.map((entry) {
          final latest = entry.value.first;
          return <String, dynamic>{
            'phone': entry.key,
            'name': latest['customer_name'] ?? 'Customer',
            'address': latest['customer_address'],
            'orders': entry.value,
          };
        }).toList();
      });
  }

  Future<void> refreshCustomers() async {
    setState(loadCustomers);
    await customersFuture;
  }

  void showHistory(Map<String, dynamic> customer) {
    final orders = List<Map<String, dynamic>>.from(customer['orders'] as List);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(customer['name'].toString()),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SelectableText('Phone: ${customer['phone']}'),
              if ((customer['address'] ?? '').toString().isNotEmpty)
                Text('Address: ${customer['address']}'),
              const Divider(),
              Text('Order history (${orders.length})',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: orders.length,
                  itemBuilder: (_, i) {
                    final order = orders[i];
                    final amount = (order['total'] as num?)?.toDouble() ?? 0;
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(order['order_number']?.toString() ?? 'Order'),
                      subtitle: Text('${order['order_status']} • ${order['created_at']}'),
                      trailing: Text('GH₵ ${amount.toStringAsFixed(2)}'),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close'))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Customers')),
    body: RefreshIndicator(
      onRefresh: refreshCustomers,
      child: FutureBuilder<List<Map<String, dynamic>>>(
        future: customersFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return ListView(children: [
              const SizedBox(height: 80),
              const Center(child: Text('Could not load customers')),
              Padding(padding: const EdgeInsets.all(16), child: Text(snapshot.error.toString())),
              Center(child: TextButton(onPressed: () => setState(loadCustomers), child: const Text('Retry'))),
            ]);
          }
          final rows = snapshot.data ?? [];
          if (rows.isEmpty) {
            return ListView(children: const [
              SizedBox(height: 110),
              Icon(Icons.contacts_outlined, size: 48, color: Colors.black38),
              Center(child: Text('Customers will appear here after orders are recorded.')),
            ]);
          }
          return ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: rows.length,
            separatorBuilder: (_, __) => const SizedBox(height: 4),
            itemBuilder: (context, i) {
              final customer = rows[i];
              final count = (customer['orders'] as List).length;
              return Card(child: ListTile(
                leading: const CircleAvatar(child: Icon(Icons.person_outline)),
                title: Text(customer['name'].toString()),
                subtitle: Text('${customer['phone']} • $count order(s)'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => showHistory(customer),
              ));
            },
          );
        },
      ),
    ),
  );
}

class CashManagementPage extends StatefulWidget {
 const CashManagementPage({super.key});
 @override State<CashManagementPage> createState()=>_CashManagementPageState();
}
class _CashManagementPageState extends State<CashManagementPage>{
 Map<String,dynamic>? session; List<Map<String,dynamic>> movements=[]; double cashSales=0; bool loading=true; String? error;
 @override void initState(){super.initState();load();}
 Future<void> load() async {
  setState((){loading=true;error=null;});
  try{
   final uid=supabase.auth.currentUser!.id;
   final rows=await supabase.from('cash_sessions').select().eq('user_id',uid).eq('status','open').limit(1);
   if(rows.isEmpty){session=null;movements=[];cashSales=0;}
   else{
    session=Map<String,dynamic>.from(rows.first);final id=session!['id'];
    movements=List<Map<String,dynamic>>.from(await supabase.from('cash_movements').select().eq('session_id',id).order('created_at',ascending:false));
    final sales=await supabase.from('sales').select('total').eq('cash_session_id',id).eq('payment_method','cash').eq('payment_status','paid');
    cashSales=sales.fold<double>(0,(v,x)=>v+((x['total'] as num?)?.toDouble()??0));
   }
  }catch(e){error=e.toString();}
  if(mounted)setState(()=>loading=false);
 }
 double get opening=>(session?['opening_balance'] as num?)?.toDouble()??0;
 double get cashIn=>movements.where((x)=>x['movement_type']=='cash_in').fold<double>(0,(v,x)=>v+((x['amount'] as num?)?.toDouble()??0));
 double get cashOut=>movements.where((x)=>x['movement_type']=='cash_out').fold<double>(0,(v,x)=>v+((x['amount'] as num?)?.toDouble()??0));
 double get expected=>opening+cashSales+cashIn-cashOut;
 Future<void> openSession() async{
  final c=TextEditingController(text:'0');
  final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Open cash session'),content:TextField(controller:c,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:const InputDecoration(labelText:'Opening balance (GH₵)')),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Open'))]));
  if(ok==true){try{final n=double.parse(c.text);if(n<0)throw Exception('Balance cannot be negative');await supabase.from('cash_sessions').insert({'user_id':supabase.auth.currentUser!.id,'opening_balance':n,'status':'open'});await load();}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString())));}}c.dispose();
 }
 Future<void> movement(String type) async{
  final amount=TextEditingController();final reason=TextEditingController();final key=GlobalKey<FormState>();
  final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:Text(type=='cash_in'?'Cash-in':'Cash-out'),content:Form(key:key,child:Column(mainAxisSize:MainAxisSize.min,children:[TextFormField(controller:amount,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:const InputDecoration(labelText:'Amount (GH₵)'),validator:(v)=>(double.tryParse(v??'')??0)<=0?'Enter amount above zero':null),TextFormField(controller:reason,decoration:const InputDecoration(labelText:'Reason'),validator:(v)=>v==null||v.trim().isEmpty?'Enter reason':null)])),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:(){if(key.currentState!.validate())Navigator.pop(ctx,true);},child:const Text('Save'))]));
  if(ok==true){try{await supabase.from('cash_movements').insert({'session_id':session!['id'],'user_id':supabase.auth.currentUser!.id,'movement_type':type,'amount':double.parse(amount.text),'reason':reason.text.trim()});await load();}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString())));}}amount.dispose();reason.dispose();
 }
 Future<void> closeSession() async{
  final c=TextEditingController(text:expected.toStringAsFixed(2));
  final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Close cash session'),content:Column(mainAxisSize:MainAxisSize.min,children:[Text('Expected cash: GH₵ '+expected.toStringAsFixed(2)),TextField(controller:c,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:const InputDecoration(labelText:'Actual counted cash (GH₵)'))]),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Close session'))]));
  if(ok==true){try{final actual=double.parse(c.text);if(actual<0)throw Exception('Balance cannot be negative');await supabase.from('cash_sessions').update({'closing_balance':actual,'status':'closed','closed_at':DateTime.now().toUtc().toIso8601String()}).eq('id',session!['id']);await load();if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Session closed. Difference: GH₵ '+(actual-expected).toStringAsFixed(2))));}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString())));}}c.dispose();
 }
 Widget metric(String label,double n)=>Card(child:ListTile(title:Text(label),trailing:Text('GH₵ '+n.toStringAsFixed(2),style:const TextStyle(fontWeight:FontWeight.bold))));
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Cash management'),actions:[IconButton(onPressed:load,icon:const Icon(Icons.refresh))]),body:loading?const Center(child:CircularProgressIndicator()):error!=null?Center(child:Text(error!)):session==null?Center(child:Column(mainAxisSize:MainAxisSize.min,children:[const Text('No open cash session'),const SizedBox(height:12),FilledButton.icon(onPressed:openSession,icon:const Icon(Icons.lock_open),label:const Text('Open cash session'))])):RefreshIndicator(onRefresh:load,child:ListView(padding:const EdgeInsets.all(12),children:[metric('Opening balance',opening),metric('Cash sales',cashSales),metric('Cash-in',cashIn),metric('Cash-out',cashOut),Card(color:Theme.of(context).colorScheme.primaryContainer,child:ListTile(title:const Text('Expected cash'),trailing:Text('GH₵ '+expected.toStringAsFixed(2),style:const TextStyle(fontWeight:FontWeight.bold,fontSize:18)))),Wrap(spacing:8,runSpacing:8,children:[FilledButton.tonalIcon(onPressed:()=>movement('cash_in'),icon:const Icon(Icons.add),label:const Text('Cash-in')),FilledButton.tonalIcon(onPressed:()=>movement('cash_out'),icon:const Icon(Icons.remove),label:const Text('Cash-out')),FilledButton.icon(onPressed:closeSession,icon:const Icon(Icons.lock),label:const Text('Close session'))]),const SizedBox(height:16),const Text('Cash movements',style:TextStyle(fontSize:18,fontWeight:FontWeight.bold)),...movements.map((m)=>ListTile(title:Text(m['reason'].toString()),subtitle:Text(m['created_at'].toString()),trailing:Text((m['movement_type']=='cash_in'?'+':'-')+' GH₵ '+((m['amount'] as num?)?.toDouble()??0).toStringAsFixed(2))))])));
}

class ReceiptOcrPage extends StatefulWidget {
 const ReceiptOcrPage({super.key});
 @override State<ReceiptOcrPage> createState()=>_ReceiptOcrPageState();
}
class _ReceiptOcrPageState extends State<ReceiptOcrPage>{
 final picker=ImagePicker(); final recognizer=TextRecognizer(script:TextRecognitionScript.latin);
 String? imagePath; String result=''; bool busy=false; String? error;
 Future<void> capture(ImageSource source) async{
  setState((){busy=true;error=null;result='';});
  try{
   final file=await picker.pickImage(source:source,imageQuality:90);
   if(file==null){setState(()=>busy=false);return;}
   imagePath=file.path;
   final text=await recognizer.processImage(InputImage.fromFilePath(file.path));
   result=text.text;
   if(result.trim().isEmpty)error='No readable text found. Try better lighting and keep the receipt flat.';
  }catch(e){error=e.toString();}
  if(mounted)setState(()=>busy=false);
 }
 @override void dispose(){recognizer.close();super.dispose();}
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Receipt & invoice scanner')),body:ListView(padding:const EdgeInsets.all(16),children:[
  const Text('Take a clear photo of a receipt or invoice. The app extracts text for you to review; it does not automatically create a purchase or accounting entry.',style:TextStyle(color:Colors.black54)),
  const SizedBox(height:12),
  Wrap(spacing:8,children:[FilledButton.icon(onPressed:busy?null:()=>capture(ImageSource.camera),icon:const Icon(Icons.camera_alt),label:const Text('Take photo')),OutlinedButton.icon(onPressed:busy?null:()=>capture(ImageSource.gallery),icon:const Icon(Icons.photo_library),label:const Text('Choose photo'))]),
  if(busy)const Padding(padding:EdgeInsets.all(24),child:Center(child:CircularProgressIndicator())),
  if(imagePath!=null)Padding(padding:const EdgeInsets.symmetric(vertical:16),child:ClipRRect(borderRadius:BorderRadius.circular(12),child:Image.file(File(imagePath!),height:220,fit:BoxFit.contain))),
  if(error!=null)Text(error!,style:const TextStyle(color:Colors.red)),
  if(result.isNotEmpty)const Text('Extracted text — check names, dates and amounts carefully:',style:TextStyle(fontWeight:FontWeight.bold)),
  if(result.isNotEmpty)Card(child:Padding(padding:const EdgeInsets.all(12),child:SelectableText(result))),
  if(result.isNotEmpty)Align(alignment:Alignment.centerRight,child:TextButton.icon(onPressed:()=>Clipboard.setData(ClipboardData(text:result)),icon:const Icon(Icons.copy),label:const Text('Copy text'))),
 ]));
}

class CediCameraAssistPage extends StatefulWidget {
 const CediCameraAssistPage({super.key});
 @override State<CediCameraAssistPage> createState()=>_CediCameraAssistPageState();
}
class _CediCameraAssistPageState extends State<CediCameraAssistPage>{
 final picker=ImagePicker(); final count=TextEditingController(text:'1');
 String? imagePath; double denomination=200; double total=0;
 static const values=<double>[200,100,50,20,10,5,2,1,0.5,0.2,0.1,0.05,0.01];
 String label(double v)=>v>=1?'GH₵ '+v.toStringAsFixed(0):((v*100).toStringAsFixed(0)+' pesewas');
 Future<void> takePhoto() async{
  final file=await picker.pickImage(source:ImageSource.camera,imageQuality:90);
  if(file!=null&&mounted)setState(()=>imagePath=file.path);
 }
 void addCount(){
  final n=int.tryParse(count.text)??0;
  if(n<1){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Enter a count above zero')));return;}
  setState(()=>total+=denomination*n);
  count.text='1';
 }
 @override void dispose(){count.dispose();super.dispose();}
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Camera-assisted cedi counter'),actions:[IconButton(onPressed:()=>setState(()=>total=0),icon:const Icon(Icons.refresh))]),body:ListView(padding:const EdgeInsets.all(16),children:[
  const Text('Photograph cash, then confirm what you see. The camera does not automatically identify banknotes; you choose the denomination to avoid incorrect totals.',style:TextStyle(color:Colors.black54)),
  const SizedBox(height:12),
  FilledButton.icon(onPressed:takePhoto,icon:const Icon(Icons.camera_alt),label:const Text('Photograph cash')),
  if(imagePath!=null)Padding(padding:const EdgeInsets.symmetric(vertical:12),child:ClipRRect(borderRadius:BorderRadius.circular(12),child:Image.file(File(imagePath!),height:190,fit:BoxFit.contain))),
  DropdownButtonFormField<double>(value:denomination,decoration:const InputDecoration(labelText:'Confirm denomination',border:OutlineInputBorder()),items:values.map((v)=>DropdownMenuItem(value:v,child:Text(label(v)))).toList(),onChanged:(v)=>setState(()=>denomination=v??200)),
  const SizedBox(height:12),
  TextField(controller:count,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'How many notes or coins?',border:OutlineInputBorder())),
  const SizedBox(height:12),
  FilledButton.icon(onPressed:addCount,icon:const Icon(Icons.add),label:const Text('Add confirmed count')),
  const SizedBox(height:20),
  Card(color:Theme.of(context).colorScheme.primaryContainer,child:ListTile(title:const Text('Running cash total'),trailing:Text('GH₵ '+total.toStringAsFixed(2),style:const TextStyle(fontWeight:FontWeight.bold,fontSize:20)))),
 ]));
}

class SmsPage extends StatefulWidget {
 const SmsPage({super.key});
 @override State<SmsPage> createState()=>_SmsPageState();
}
class _SmsPageState extends State<SmsPage>{
 final phone=TextEditingController(); final message=TextEditingController();
 bool busy=false; String? balanceText; String? error; List<Map<String,dynamic>> logs=[];
 @override void initState(){super.initState();load();}
 Future<void> load() async{
  setState(()=>busy=true);error=null;
  try{
   final response=await supabase.functions.invoke('mnotify',body:{'action':'balance'});
   final data=Map<String,dynamic>.from(response.data as Map);
   balanceText=(data['balance']??0).toString()+' credits  •  '+(data['bonus']??0).toString()+' bonus';
   final rows=await supabase.from('sms_logs').select('recipient,message,status,created_at').order('created_at',ascending:false).limit(20);
   logs=List<Map<String,dynamic>>.from(rows);
  }catch(e){error=e.toString();}
  if(mounted)setState(()=>busy=false);
 }
 Future<void> send() async{
  if(phone.text.trim().isEmpty||message.text.trim().isEmpty){setState(()=>error='Enter the phone number and message.');return;}
  setState(()=>busy=true);error=null;
  try{
   final response=await supabase.functions.invoke('mnotify',body:{'action':'send','recipient':phone.text.trim(),'message':message.text.trim()});
   final data=Map<String,dynamic>.from(response.data as Map);
   if(data['success']!=true)throw Exception(data['error']??'SMS could not be sent');
   phone.clear();message.clear();
   if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('SMS submitted. Credits left: '+(data['credit_left']?.toString()??'check balance'))));
   await load();
  }catch(e){error=e.toString();if(mounted)setState(()=>busy=false);}
 }
 @override void dispose(){phone.dispose();message.dispose();super.dispose();}
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('SMS & mNotify'),actions:[IconButton(onPressed:busy?null:load,icon:const Icon(Icons.refresh))]),body:ListView(padding:const EdgeInsets.all(16),children:[
  Card(child:ListTile(leading:const Icon(Icons.account_balance_wallet),title:const Text('SMS credit balance'),subtitle:Text(balanceText??'Not loaded'),trailing:busy?const SizedBox(width:20,height:20,child:CircularProgressIndicator(strokeWidth:2)):null)),
  const SizedBox(height:12),const Text('Send customer SMS',style:TextStyle(fontSize:18,fontWeight:FontWeight.bold)),
  TextField(controller:phone,keyboardType:TextInputType.phone,decoration:const InputDecoration(labelText:'Ghana phone number',hintText:'0241234567',border:OutlineInputBorder())),
  const SizedBox(height:10),
  TextField(controller:message,maxLines:4,maxLength:1000,decoration:const InputDecoration(labelText:'Message',border:OutlineInputBorder())),
  Align(alignment:Alignment.centerRight,child:FilledButton.icon(onPressed:busy?null:send,icon:const Icon(Icons.send),label:const Text('Send SMS'))),
  if(error!=null)Padding(padding:const EdgeInsets.only(top:8),child:Text(error!,style:const TextStyle(color:Colors.red))),
  const SizedBox(height:18),const Text('Recent SMS activity',style:TextStyle(fontSize:18,fontWeight:FontWeight.bold)),
  if(logs.isEmpty)const Padding(padding:EdgeInsets.all(12),child:Text('No SMS activity yet.')),
  ...logs.map((x)=>ListTile(contentPadding:EdgeInsets.zero,leading:Icon(x['status']=='sent'?Icons.check_circle:Icons.sms_failed_outlined),title:Text(x['recipient'].toString()),subtitle:Text(x['message'].toString()+'\\n'+x['created_at'].toString()),isThreeLine:true,trailing:Text(x['status'].toString().toUpperCase()))),
 ]));
}


class ProductBarcodeScanPage extends StatefulWidget {
  const ProductBarcodeScanPage({super.key});

  @override
  State<ProductBarcodeScanPage> createState() => _ProductBarcodeScanPageState();
}

class _ProductBarcodeScanPageState extends State<ProductBarcodeScanPage> {
  bool detected = false;

  void handleDetection(BarcodeCapture capture) {
    if (detected || capture.barcodes.isEmpty) return;
    final value = capture.barcodes.first.rawValue;
    if (value == null || value.trim().isEmpty) return;
    detected = true;
    Navigator.pop(context, value.trim());
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Scan product barcode')),
    body: Stack(
      children: [
        MobileScanner(onDetect: handleDetection),
        Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            color: Colors.black87,
            child: const Text(
              'Point the camera at the product barcode. The scanned code will fill the barcode field.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white),
            ),
          ),
        ),
      ],
    ),
  );
}


class ExpensesPage extends StatefulWidget {
 const ExpensesPage({super.key});
 @override State<ExpensesPage> createState()=>_ExpensesPageState();
}
class _ExpensesPageState extends State<ExpensesPage>{
 late Future<List<Map<String,dynamic>>> future;
 @override void initState(){super.initState();load();}
 void load(){future=supabase.from('shop_expenses').select().order('expense_date',ascending:false);}
 Future<void> add() async {
  final d=TextEditingController(),a=TextEditingController(),cat=TextEditingController(text:'General'); final key=GlobalKey<FormState>();
  final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Record expense'),content:Form(key:key,child:Column(mainAxisSize:MainAxisSize.min,children:[TextFormField(controller:d,decoration:const InputDecoration(labelText:'Description'),validator:(v)=>v==null||v.trim().isEmpty?'Enter description':null),TextField(controller:cat,decoration:const InputDecoration(labelText:'Category')),TextFormField(controller:a,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:const InputDecoration(labelText:'Amount (GH₵)'),validator:(v)=>(double.tryParse(v??'')??0)<=0?'Enter amount above zero':null)])),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:(){if(key.currentState!.validate())Navigator.pop(ctx,true);},child:const Text('Save'))]));
  if(ok==true){try{await supabase.from('shop_expenses').insert({'description':d.text.trim(),'category':cat.text.trim().isEmpty?'General':cat.text.trim(),'amount':double.parse(a.text),'created_by':supabase.auth.currentUser!.id});if(mounted)setState(load);}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString())));}} d.dispose();a.dispose();cat.dispose();
 }
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Shop expenses'),actions:[IconButton(onPressed:()=>setState(load),icon:const Icon(Icons.refresh))]),floatingActionButton:FloatingActionButton.extended(onPressed:add,icon:const Icon(Icons.add),label:const Text('Add expense')),body:FutureBuilder<List<Map<String,dynamic>>>(future:future,builder:(context,s){if(s.connectionState==ConnectionState.waiting)return const Center(child:CircularProgressIndicator());if(s.hasError)return Center(child:Text(s.error.toString()));final rows=s.data??[];final total=rows.fold<double>(0,(v,x)=>v+((x['amount'] as num?)?.toDouble()??0));return ListView(children:[ListTile(title:const Text('Total expenses'),trailing:Text('GH₵ '+total.toStringAsFixed(2))),...rows.map((x)=>ListTile(title:Text(x['description'].toString()),subtitle:Text(x['category'].toString()+' • '+x['expense_date'].toString()),trailing:Text('GH₵ '+((x['amount'] as num?)?.toDouble()??0).toStringAsFixed(2))))]);}));
}

class LoyaltyPage extends StatefulWidget {
 const LoyaltyPage({super.key});
 @override State<LoyaltyPage> createState()=>_LoyaltyPageState();
}
class _LoyaltyPageState extends State<LoyaltyPage>{
 late Future<List<Map<String,dynamic>>> future;
 @override void initState(){super.initState();load();}
 void load(){future=supabase.from('customer_loyalty').select().order('customer_name');}
 Future<void> add() async{final n=TextEditingController(),p=TextEditingController();final key=GlobalKey<FormState>();final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Add loyalty customer'),content:Form(key:key,child:Column(mainAxisSize:MainAxisSize.min,children:[TextFormField(controller:n,decoration:const InputDecoration(labelText:'Name'),validator:(v)=>v==null||v.trim().isEmpty?'Enter name':null),TextFormField(controller:p,decoration:const InputDecoration(labelText:'Phone'),validator:(v)=>v==null||v.trim().isEmpty?'Enter phone':null)])),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:(){if(key.currentState!.validate())Navigator.pop(ctx,true);},child:const Text('Save'))]));if(ok==true){try{await supabase.from('customer_loyalty').insert({'customer_name':n.text.trim(),'customer_phone':p.text.trim()});if(mounted)setState(load);}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString())));}}n.dispose();p.dispose();}
 Future<void> adjust(Map<String,dynamic> x) async{final c=TextEditingController();final key=GlobalKey<FormState>();final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:Text('Adjust points for '+x['customer_name'].toString()),content:Form(key:key,child:TextFormField(controller:c,keyboardType:const TextInputType.numberWithOptions(signed:true),decoration:const InputDecoration(labelText:'Points change (+ earn / - redeem)'),validator:(v){final n=int.tryParse(v??'');return n==null||n==0?'Enter non-zero points':null; })),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:(){if(key.currentState!.validate())Navigator.pop(ctx,true);},child:const Text('Save'))]));if(ok==true){try{final delta=int.parse(c.text);final balance=(x['points_balance'] as num).toInt()+delta;if(balance<0)throw Exception('Points cannot be negative');await supabase.from('customer_loyalty').update({'points_balance':balance,'updated_at':DateTime.now().toUtc().toIso8601String()}).eq('id',x['id']);await supabase.from('loyalty_transactions').insert({'customer_id':x['id'],'points_change':delta,'transaction_type':delta>0?'purchase':'redeem','created_by':supabase.auth.currentUser!.id});if(mounted)setState(load);}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString())));}}c.dispose();}
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Customer loyalty')),floatingActionButton:FloatingActionButton.extended(onPressed:add,icon:const Icon(Icons.person_add),label:const Text('Add customer')),body:FutureBuilder<List<Map<String,dynamic>>>(future:future,builder:(context,s){if(s.connectionState==ConnectionState.waiting)return const Center(child:CircularProgressIndicator());if(s.hasError)return Center(child:Text(s.error.toString()));final rows=s.data??[];return ListView(children:rows.map((x)=>ListTile(title:Text(x['customer_name'].toString()),subtitle:Text(x['customer_phone'].toString()+' • '+x['points_balance'].toString()+' points'),trailing:TextButton(onPressed:()=>adjust(x),child:const Text('Adjust')))).toList());}));
}

class ShopBackupPage extends StatefulWidget {
 const ShopBackupPage({super.key});
 @override State<ShopBackupPage> createState()=>_ShopBackupPageState();
}
class _ShopBackupPageState extends State<ShopBackupPage>{
 bool busy=false;List<Map<String,dynamic>> rows=[];
 @override void initState(){super.initState();load();}
 Future<void> load() async{try{final r=await supabase.from('shop_backups').select('id,label,created_at').order('created_at',ascending:false);if(mounted)setState(()=>rows=List<Map<String,dynamic>>.from(r));}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString())));}}
 Future<void> create() async{setState(()=>busy=true);try{final names=['products','orders','cash_sessions','sales','cash_movements','staff','shop_expenses','customer_loyalty','loyalty_transactions','shop_settings'];final data=<String,dynamic>{'created_at':DateTime.now().toUtc().toIso8601String(),'tables':<String,dynamic>{}};for(final name in names){data['tables'][name]=await supabase.from(name).select();}await supabase.from('shop_backups').insert({'label':'Shop backup '+DateTime.now().toIso8601String(),'backup_data':data,'created_by':supabase.auth.currentUser!.id});await load();if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Backup snapshot saved in Supabase.')));}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Backup failed: '+e.toString())));}if(mounted)setState(()=>busy=false);}
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Shop backups')),body:ListView(padding:const EdgeInsets.all(12),children:[const Text('Owner-only snapshots stored in Supabase. These are not an independent off-site export.'),const SizedBox(height:12),FilledButton.icon(onPressed:busy?null:create,icon:const Icon(Icons.backup),label:Text(busy?'Creating backup…':'Create backup now')),const SizedBox(height:16),const Text('Saved backups',style:TextStyle(fontWeight:FontWeight.bold)),...rows.map((x)=>ListTile(leading:const Icon(Icons.cloud_done),title:Text(x['label'].toString()),subtitle:Text(x['created_at'].toString()))) ]));
}
