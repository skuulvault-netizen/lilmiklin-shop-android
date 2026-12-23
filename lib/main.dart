import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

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
        title: 'LilMiklin Shop',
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
              'LilMiklin Shop\n\nBuild configuration is incomplete. Set SUPABASE_URL and SUPABASE_ANON_KEY as secure build variables.',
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
        stream: Supabase.instance.client.auth.onAuthStateChange,
        builder: (context, snapshot) {
          return Supabase.instance.client.auth.currentSession == null
              ? const StaffSignInPage()
              : const ShopDashboardPage();
        },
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
      await Supabase.instance.client.auth.signInWithPassword(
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
                    const Text('LilMiklin Shop', textAlign: TextAlign.center,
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
                      'For authorized LilMiklin staff only. Customers use the shop website and do not sign in here.',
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

  Future<void> signOut() => Supabase.instance.client.auth.signOut();

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('LilMiklin Shop'),
          actions: [IconButton(onPressed: signOut, icon: const Icon(Icons.logout))],
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: const [
            Text('Shop overview', style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold)),
            SizedBox(height: 6),
            Text('Owner and staff workspace'),
            SizedBox(height: 20),
            _ModuleTile(Icons.receipt_long, 'Orders', 'Review and update shop orders'),
            _ModuleTile(Icons.inventory_2_outlined, 'Products & inventory', 'Manage products and stock'),
            _ModuleTile(Icons.point_of_sale, 'Sales & cash counter', 'Sales, cash totals and denomination counts'),
            _ModuleTile(Icons.qr_code_scanner, 'Scanner', 'Barcode and QR workflows'),
            _ModuleTile(Icons.people_outline, 'Staff', 'Staff accounts and permissions'),
            _ModuleTile(Icons.bar_chart, 'Reports', 'Sales and stock reports'),
            SizedBox(height: 16),
            Text('Modules are being connected after checking the existing database structure and access policies.',
                style: TextStyle(fontSize: 12, color: Colors.black54)),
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
