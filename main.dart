import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:intl/intl.dart';

// ====== এখানে আপনার Firebase তথ্য বসান (google-services.json থেকে) ======
const firebaseOptions = FirebaseOptions(
  apiKey: 'AIzaSyCXv_DtRZFJVHc3Zq-VOZnVvp9c0khHufk',
  appId: '1:509969222140:android:1944da8f01e91a25e40a79',
  messagingSenderId: '509969222140',
  projectId: 'ruktudata',
);
// =======================================================================

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: firebaseOptions);
  runApp(const App());
}

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'রক্তবন্ধু',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFC71932)),
          useMaterial3: true,
        ),
        home: StreamBuilder<User?>(
          stream: FirebaseAuth.instance.authStateChanges(),
          builder: (c, s) {
            if (s.connectionState == ConnectionState.waiting) {
              return const Scaffold(body: Center(child: CircularProgressIndicator()));
            }
            return s.data == null ? const AuthPage() : const Home();
          },
        ),
      );
}

const bloodGroups = ['A+', 'A-', 'B+', 'B-', 'O+', 'O-', 'AB+', 'AB-'];
const categories = ['রক্তের প্রয়োজন', 'রক্তদান', 'মানবিক সহায়তা', 'স্বেচ্ছাসেবা', 'সচেতনতা'];
const districts = [
  'Dhaka','Faridpur','Gazipur','Gopalganj','Kishoreganj','Madaripur','Manikganj','Munshiganj','Narayanganj','Narsingdi','Rajbari','Shariatpur','Tangail',
  'Bagerhat','Chuadanga','Jessore','Jhenaidah','Khulna','Kushtia','Magura','Meherpur','Narail','Satkhira',
  'Barguna','Barisal','Bhola','Jhalokati','Patuakhali','Pirojpur',
  'Bandarban','Brahmanbaria','Chandpur','Chittagong','Comilla',"Cox's Bazar",'Feni','Khagrachhari','Lakshmipur','Noakhali','Rangamati',
  'Bogra','Joypurhat','Naogaon','Natore','Chapainawabganj','Pabna','Rajshahi','Sirajganj',
  'Dinajpur','Gaibandha','Kurigram','Lalmonirhat','Nilphamari','Panchagarh','Rangpur','Thakurgaon',
  'Habiganj','Moulvibazar','Sunamganj','Sylhet',
  'Jamalpur','Mymensingh','Netrokona','Sherpur',
];


class AuthPage extends StatefulWidget {
  const AuthPage({super.key});
  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  bool login = true, busy = false;
  final email = TextEditingController(), pass = TextEditingController();
  final name = TextEditingController(), phone = TextEditingController(), upazila = TextEditingController();
  String blood = 'O+', district = 'Chittagong', gender = 'male';

  Future<void> submit() async {
    setState(() => busy = true);
    try {
      final auth = FirebaseAuth.instance;
      if (login) {
        await auth.signInWithEmailAndPassword(email: email.text.trim(), password: pass.text);
      } else {
        if (name.text.trim().isEmpty || phone.text.trim().isEmpty) throw 'নাম ও ফোন নম্বর দিন';
        final cred = await auth.createUserWithEmailAndPassword(email: email.text.trim(), password: pass.text);
        await FirebaseFirestore.instance.collection('users').doc(cred.user!.uid).set({
          'name': name.text.trim(), 'phone': phone.text.trim(), 'bloodGroup': blood,
          'district': district, 'upazila': upazila.text.trim(), 'gender': gender,
          'isDonor': true, 'isVerified': false, 'role': 'member',
          'lastDonation': null, 'createdAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('ব্যর্থ: $e')));
    }
    if (mounted) setState(() => busy = false);
  }

  Widget dd(String label, String v, List<String> items, void Function(String) f) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: DropdownButtonFormField<String>(
          value: v,
          decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
          items: items.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
          onChanged: (x) => setState(() => f(x!)),
        ),
      );

  Widget tf(TextEditingController c, String l, {bool obscure = false, TextInputType? t}) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: TextField(controller: c, obscureText: obscure, keyboardType: t,
            decoration: InputDecoration(labelText: l, border: const OutlineInputBorder())),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: ListView(padding: const EdgeInsets.all(20), children: [
            const SizedBox(height: 20),
            const Text('🩸 রক্তবন্ধু', textAlign: TextAlign.center,
                style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Color(0xFFC71932))),
            const Text('রক্তের প্রয়োজনে, পাশে থাকবে মানুষ', textAlign: TextAlign.center),
            tf(email, 'ইমেইল', t: TextInputType.emailAddress),
            tf(pass, 'পাসওয়ার্ড (কমপক্ষে ৬ অক্ষর)', obscure: true),
            if (!login) ...[
              tf(name, 'পূর্ণ নাম'),
              tf(phone, 'ফোন নম্বর', t: TextInputType.phone),
              dd('রক্তের গ্রুপ', blood, bloodGroups, (x) => blood = x),
              dd('জেলা', district, districts, (x) => district = x),
              tf(upazila, 'উপজেলা'),
              dd('লিঙ্গ', gender, ['male', 'female'], (x) => gender = x),
            ],
            const SizedBox(height: 18),
            FilledButton(onPressed: busy ? null : submit, child: Text(login ? 'লগইন' : 'রেজিস্টার')),
            TextButton(onPressed: () => setState(() => login = !login),
                child: Text(login ? 'নতুন সদস্য? রেজিস্টার করুন' : 'আগেই অ্যাকাউন্ট আছে? লগইন')),
          ]),
        ),
      );
}


final db = FirebaseFirestore.instance;
String get uid => FirebaseAuth.instance.currentUser!.uid;

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int i = 0;
  @override
  Widget build(BuildContext context) {
    const pages = [FeedPage(), DonorsPage(), RequestsPage(), ProfilePage()];
    return Scaffold(
      appBar: AppBar(title: const Text('🩸 রক্তবন্ধু'), backgroundColor: const Color(0xFFC71932), foregroundColor: Colors.white),
      body: pages[i],
      bottomNavigationBar: NavigationBar(
        selectedIndex: i,
        onDestinationSelected: (x) => setState(() => i = x),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home), label: 'ফিড'),
          NavigationDestination(icon: Icon(Icons.search), label: 'দাতা'),
          NavigationDestination(icon: Icon(Icons.emergency), label: 'জরুরি'),
          NavigationDestination(icon: Icon(Icons.person), label: 'প্রোফাইল'),
        ],
      ),
    );
  }
}

Future<Map<String, dynamic>> myData() async => (await db.collection('users').doc(uid).get()).data() ?? {};
void toast(BuildContext c, String m) => ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));
String fmt(Timestamp? t) => t == null ? '' : DateFormat('d MMM y, h:mm a').format(t.toDate());

// ---------------- FEED ----------------
class FeedPage extends StatefulWidget {
  const FeedPage({super.key});
  @override
  State<FeedPage> createState() => _FeedPageState();
}

class _FeedPageState extends State<FeedPage> {
  String cat = 'সব';
  int limit = 10;

  void newPost() {
    final t = TextEditingController();
    String c = categories[0];
    showModalBottomSheet(
      context: context, isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(builder: (ctx, set) => Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: t, maxLines: 4, maxLength: 500, decoration: const InputDecoration(hintText: 'কী লিখবেন?')),
          DropdownButton<String>(value: c, isExpanded: true,
              items: categories.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
              onChanged: (x) => set(() => c = x!)),
          FilledButton(onPressed: () async {
            if (t.text.trim().isEmpty) return;
            final me = await myData();
            await db.collection('posts').add({
              'authorId': uid, 'authorName': me['name'] ?? '', 'verified': me['isVerified'] ?? false,
              'category': c, 'text': t.text.trim(), 'likes': [], 'commentCount': 0,
              'createdAt': FieldValue.serverTimestamp(),
            });
            if (ctx.mounted) Navigator.pop(ctx);
          }, child: const Text('পোস্ট করুন')),
        ]),
      )),
    );
  }

  void comments(String id) {
    final t = TextEditingController();
    showModalBottomSheet(
      context: context, isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
        child: SizedBox(height: 380, child: Column(children: [
          Expanded(child: StreamBuilder<QuerySnapshot>(
            stream: db.collection('posts/$id/comments').orderBy('createdAt').limit(50).snapshots(),
            builder: (c, s) => ListView(children: (s.data?.docs ?? []).map((d) {
              final m = d.data() as Map<String, dynamic>;
              return ListTile(dense: true, title: Text(m['authorName'] ?? ''), subtitle: Text(m['text'] ?? ''));
            }).toList()),
          )),
          Row(children: [
            Expanded(child: TextField(controller: t, decoration: const InputDecoration(hintText: 'মন্তব্য লিখুন'))),
            IconButton(icon: const Icon(Icons.send), onPressed: () async {
              if (t.text.trim().isEmpty) return;
              final me = await myData();
              await db.collection('posts/$id/comments').add({
                'authorId': uid, 'authorName': me['name'] ?? '', 'text': t.text.trim(),
                'createdAt': FieldValue.serverTimestamp(),
              });
              await db.doc('posts/$id').update({'commentCount': FieldValue.increment(1)});
              t.clear();
            }),
          ]),
        ])),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        floatingActionButton: FloatingActionButton(onPressed: newPost, child: const Icon(Icons.add)),
        body: Column(children: [
          SizedBox(height: 50, child: ListView(scrollDirection: Axis.horizontal, children: ['সব', ...categories].map((e) =>
              Padding(padding: const EdgeInsets.all(6), child: ChoiceChip(label: Text(e), selected: cat == e,
                  onSelected: (_) => setState(() => cat = e)))).toList())),
          Expanded(child: StreamBuilder<QuerySnapshot>(
            stream: db.collection('posts').orderBy('createdAt', descending: true).limit(limit).snapshots(),
            builder: (c, s) {
              if (!s.hasData) return const Center(child: CircularProgressIndicator());
              final docs = s.data!.docs.where((d) => cat == 'সব' || d['category'] == cat).toList();
              return ListView(children: [
                ...docs.map((d) {
                  final m = d.data() as Map<String, dynamic>;
                  final likes = List<String>.from(m['likes'] ?? []);
                  final liked = likes.contains(uid);
                  return Card(margin: const EdgeInsets.all(8), child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Text(m['authorName'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                      if (m['verified'] == true) const Icon(Icons.verified, color: Colors.blue, size: 16),
                      const Spacer(), Chip(label: Text(m['category'] ?? '')),
                    ]),
                    Text(fmt(m['createdAt']), style: const TextStyle(fontSize: 11, color: Colors.grey)),
                    const SizedBox(height: 6), Text(m['text'] ?? ''),
                    Row(children: [
                      TextButton.icon(
                        icon: Icon(liked ? Icons.favorite : Icons.favorite_border, color: Colors.red),
                        label: Text('${likes.length}'),
                        onPressed: () => d.reference.update({'likes': liked ? FieldValue.arrayRemove([uid]) : FieldValue.arrayUnion([uid])}),
                      ),
                      TextButton.icon(icon: const Icon(Icons.comment_outlined), label: Text('${m['commentCount'] ?? 0}'), onPressed: () => comments(d.id)),
                      TextButton.icon(icon: const Icon(Icons.share), label: const Text('শেয়ার'), onPressed: () => Share.share('${m['text']}\n\n— রক্তবন্ধু অ্যাপ')),
                      if (m['authorId'] == uid) IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => d.reference.delete()),
                    ]),
                  ])));
                }),
                if (s.data!.docs.length >= limit) TextButton(onPressed: () => setState(() => limit += 10), child: const Text('আরও দেখুন')),
              ]);
            },
          )),
        ]),
      );
}

// ---------------- DONORS ----------------
class DonorsPage extends StatefulWidget {
  const DonorsPage({super.key});
  @override
  State<DonorsPage> createState() => _DonorsPageState();
}

class _DonorsPageState extends State<DonorsPage> {
  String? blood, district;
  final upazila = TextEditingController();

  @override
  Widget build(BuildContext context) {
    Query q = db.collection('users').where('isDonor', isEqualTo: true);
    if (blood != null) q = q.where('bloodGroup', isEqualTo: blood);
    if (district != null) q = q.where('district', isEqualTo: district);
    return Column(children: [
      Padding(padding: const EdgeInsets.all(8), child: Row(children: [
        Expanded(child: DropdownButtonFormField<String>(value: blood, hint: const Text('গ্রুপ'),
            items: bloodGroups.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
            onChanged: (x) => setState(() => blood = x))),
        const SizedBox(width: 8),
        Expanded(child: DropdownButtonFormField<String>(value: district, hint: const Text('জেলা'), isExpanded: true,
            items: districts.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
            onChanged: (x) => setState(() => district = x))),
        IconButton(icon: const Icon(Icons.clear), onPressed: () => setState(() { blood = null; district = null; })),
      ])),
      Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: TextField(controller: upazila,
          decoration: const InputDecoration(hintText: 'উপজেলা (ঐচ্ছিক)'), onChanged: (_) => setState(() {}))),
      Expanded(child: StreamBuilder<QuerySnapshot>(
        stream: q.limit(50).snapshots(),
        builder: (c, s) {
          if (s.hasError) return Padding(padding: const EdgeInsets.all(16), child: Text('${s.error}'));
          if (!s.hasData) return const Center(child: CircularProgressIndicator());
          final now = DateTime.now();
          final list = s.data!.docs.where((d) {
            final m = d.data() as Map<String, dynamic>;
            final ok = m['lastDonation'] == null ||
                now.difference((m['lastDonation'] as Timestamp).toDate()).inDays >= (m['gender'] == 'female' ? 120 : 90);
            final up = upazila.text.trim().isEmpty || (m['upazila'] ?? '').toString().contains(upazila.text.trim());
            return ok && up;
          }).toList();
          if (list.isEmpty) return const Center(child: Text('কোনো দাতা পাওয়া যায়নি'));
          return ListView(children: list.map((d) {
            final m = d.data() as Map<String, dynamic>;
            return ListTile(
              leading: CircleAvatar(backgroundColor: const Color(0xFFC71932), child: Text(m['bloodGroup'] ?? '', style: const TextStyle(color: Colors.white, fontSize: 12))),
              title: Row(children: [Text(m['name'] ?? ''), if (m['isVerified'] == true) const Icon(Icons.verified, color: Colors.blue, size: 16)]),
              subtitle: Text('${m['upazila'] ?? ''}, ${m['district'] ?? ''}'),
              trailing: IconButton(icon: const Icon(Icons.call, color: Colors.green), onPressed: () => launchUrl(Uri.parse('tel:${m['phone']}'))),
            );
          }).toList());
        },
      )),
    ]);
  }
}

// ---------------- URGENT REQUESTS ----------------
class RequestsPage extends StatelessWidget {
  const RequestsPage({super.key});

  void newRequest(BuildContext context) {
    final hospital = TextEditingController(), phone = TextEditingController(), bags = TextEditingController(text: '1'), upazila = TextEditingController(), note = TextEditingController();
    String blood = 'O+', district = 'Chittagong';
    showModalBottomSheet(
      context: context, isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(builder: (ctx, set) => Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
        child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          DropdownButton<String>(value: blood, isExpanded: true, items: bloodGroups.map((e) => DropdownMenuItem(value: e, child: Text('রক্তের গ্রুপ: $e'))).toList(), onChanged: (x) => set(() => blood = x!)),
          DropdownButton<String>(value: district, isExpanded: true, items: districts.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(), onChanged: (x) => set(() => district = x!)),
          TextField(controller: upazila, decoration: const InputDecoration(labelText: 'উপজেলা')),
          TextField(controller: hospital, decoration: const InputDecoration(labelText: 'হাসপাতাল')),
          TextField(controller: bags, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'কত ব্যাগ')),
          TextField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'যোগাযোগ নম্বর')),
          TextField(controller: note, decoration: const InputDecoration(labelText: 'বিস্তারিত')),
          const SizedBox(height: 8),
          FilledButton(onPressed: () async {
            if (hospital.text.trim().isEmpty || phone.text.trim().isEmpty) return;
            final me = await myData();
            await db.collection('blood_requests').add({
              'requesterId': uid, 'requesterName': me['name'] ?? '', 'bloodGroup': blood,
              'district': district, 'upazila': upazila.text.trim(), 'hospital': hospital.text.trim(),
              'bags': int.tryParse(bags.text) ?? 1, 'phone': phone.text.trim(), 'note': note.text.trim(),
              'status': 'open', 'reports': 0, 'createdAt': FieldValue.serverTimestamp(),
              'expiresAt': Timestamp.fromDate(DateTime.now().add(const Duration(days: 3))),
            });
            if (ctx.mounted) Navigator.pop(ctx);
          }, child: const Text('আবেদন করুন')),
        ])),
      )),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        floatingActionButton: FloatingActionButton.extended(onPressed: () => newRequest(context), icon: const Icon(Icons.add), label: const Text('রক্ত চাই')),
        body: StreamBuilder<QuerySnapshot>(
          stream: db.collection('blood_requests').where('status', isEqualTo: 'open').orderBy('createdAt', descending: true).limit(30).snapshots(),
          builder: (c, s) {
            if (s.hasError) return Padding(padding: const EdgeInsets.all(16), child: Text('${s.error}'));
            if (!s.hasData) return const Center(child: CircularProgressIndicator());
            final now = Timestamp.now().toDate();
            final docs = s.data!.docs.where((d) => (d['expiresAt'] as Timestamp).toDate().isAfter(now)).toList();
            if (docs.isEmpty) return const Center(child: Text('এখন কোনো জরুরি আবেদন নেই'));
            return ListView(children: docs.map((d) {
              final m = d.data() as Map<String, dynamic>;
              return Card(margin: const EdgeInsets.all(8), child: ListTile(
                leading: CircleAvatar(backgroundColor: const Color(0xFFC71932), child: Text(m['bloodGroup'], style: const TextStyle(color: Colors.white, fontSize: 12))),
                title: Text('${m['hospital']} · ${m['bags']} ব্যাগ'),
                subtitle: Text('${m['upazila']}, ${m['district']}\n${m['note']}\n${fmt(m['createdAt'])}'),
                isThreeLine: true,
                trailing: Column(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(icon: const Icon(Icons.call, color: Colors.green), onPressed: () => launchUrl(Uri.parse('tel:${m['phone']}'))),
                  if (m['requesterId'] == uid) InkWell(onTap: () => d.reference.update({'status': 'closed'}), child: const Text('বন্ধ', style: TextStyle(fontSize: 11)))
                  else InkWell(onTap: () { d.reference.update({'reports': FieldValue.increment(1)}); toast(context, 'রিপোর্ট জমা হয়েছে'); }, child: const Text('রিপোর্ট', style: TextStyle(fontSize: 11))),
                ]),
              ));
            }).toList());
          },
        ),
      );
}

// ---------------- PROFILE ----------------
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) => StreamBuilder<DocumentSnapshot>(
        stream: db.collection('users').doc(uid).snapshots(),
        builder: (c, s) {
          if (!s.hasData || s.data!.data() == null) return const Center(child: CircularProgressIndicator());
          final m = s.data!.data() as Map<String, dynamic>;
          final last = (m['lastDonation'] as Timestamp?)?.toDate();
          final gap = m['gender'] == 'female' ? 120 : 90;
          final next = last?.add(Duration(days: gap));
          return ListView(padding: const EdgeInsets.all(16), children: [
            Center(child: CircleAvatar(radius: 40, backgroundColor: const Color(0xFFC71932), child: Text(m['bloodGroup'] ?? '', style: const TextStyle(color: Colors.white, fontSize: 24)))),
            Center(child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text(m['name'] ?? '', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              if (m['isVerified'] == true) const Icon(Icons.verified, color: Colors.blue),
            ])),
            Center(child: Text('${m['upazila']}, ${m['district']} · ${m['phone']}')),
            SwitchListTile(title: const Text('রক্তদানে আগ্রহী'), value: m['isDonor'] == true,
                onChanged: (v) => s.data!.reference.update({'isDonor': v})),
            ListTile(title: const Text('শেষ রক্তদান'), subtitle: Text(last == null ? 'এখনো দেননি' : DateFormat('d MMM y').format(last))),
            if (next != null) ListTile(title: const Text('পরবর্তী রক্তদান করা যাবে'), subtitle: Text(DateFormat('d MMM y').format(next) + (next.isBefore(DateTime.now()) ? ' (এখনই পারবেন)' : ''))),
            const Text('দ্রষ্টব্য: এটি সাধারণ নিয়ম, ডাক্তারের পরামর্শ নিন।', style: TextStyle(fontSize: 11, color: Colors.grey)),
            FilledButton.icon(icon: const Icon(Icons.add), label: const Text('রক্তদান যোগ করুন'), onPressed: () async {
              final d = await showDatePicker(context: context, initialDate: DateTime.now(), firstDate: DateTime(2000), lastDate: DateTime.now());
              if (d == null) return;
              await db.collection('donations').add({'donorId': uid, 'date': Timestamp.fromDate(d), 'createdAt': FieldValue.serverTimestamp()});
              if (last == null || d.isAfter(last)) await s.data!.reference.update({'lastDonation': Timestamp.fromDate(d)});
            }),
            const Divider(height: 30),
            const Text('রক্তদানের ইতিহাস', style: TextStyle(fontWeight: FontWeight.bold)),
            StreamBuilder<QuerySnapshot>(
              stream: db.collection('donations').where('donorId', isEqualTo: uid).orderBy('date', descending: true).limit(20).snapshots(),
              builder: (c, h) => Column(children: (h.data?.docs ?? []).map((d) => ListTile(dense: true, leading: const Icon(Icons.bloodtype, color: Colors.red),
                  title: Text(DateFormat('d MMM y').format((d['date'] as Timestamp).toDate())))).toList()),
            ),
            OutlinedButton(onPressed: () => FirebaseAuth.instance.signOut(), child: const Text('লগআউট')),
          ]);
        },
      );
}
