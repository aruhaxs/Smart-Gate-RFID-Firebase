import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';

void main() {
  runApp(const MonitoringKosApp());
}

class MonitoringKosApp extends StatelessWidget {
  const MonitoringKosApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Pemilik Kos Pro',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1A237E),
          primary: const Color(0xFF1A237E),
        ),
      ),
      home: const MainNavigation(),
    );
  }
}

// --- SISTEM NAVIGASI UTAMA ---
class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _currentIndex = 0;
  final List<Widget> _pages = [
    const AdminDashboard(),
    const SensorMonitoringPage(),
    const UserManagementPage(), // Menu Baru
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        selectedItemColor: const Color(0xFF1A237E),
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.dashboard), label: 'Beranda'),
          BottomNavigationBarItem(icon: Icon(Icons.sensors), label: 'Sensor'),
          BottomNavigationBarItem(icon: Icon(Icons.people_alt), label: 'User'),
        ],
      ),
    );
  }
}

// --- HALAMAN 1: DASHBOARD PENGHUNI (DI_DALAM / DI_LUAR) ---
class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  final String _dbUrl = "https://uas-iot-aca18-default-rtdb.asia-southeast1.firebasedatabase.app/.json";
  List<Map<String, dynamic>> _listPenghuni = [];
  List<Map<String, dynamic>> _riwayatAkses = [];
  List<Map<String, dynamic>> _filteredRiwayat = [];
  bool _isEmergency = false;
  bool _isLoading = true;
  String _activeFilter = "Hari Ini";
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _fetchData();
    _refreshTimer = Timer.periodic(const Duration(seconds: 3), (timer) => _fetchData());
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _fetchData() async {
    try {
      final response = await http.get(Uri.parse(_dbUrl));
      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        List<Map<String, dynamic>> tempPenghuni = [];
        List<Map<String, dynamic>> tempRiwayat = [];
        _isEmergency = data['status_darurat'] ?? false;

        if (data.containsKey('user')) {
          data['user'].forEach((key, value) {
            tempPenghuni.add({'uid_key': key, 'nama': value['nama'] ?? 'Tanpa Nama', 'posisi': value['posisi'] ?? 'DI_LUAR'});
          });
        }
        if (data.containsKey('riwayat_akses')) {
          data['riwayat_akses'].forEach((rKey, rValue) {
            tempRiwayat.add({'id': rKey, 'nama': rValue['nama'], 'status': rValue['status'], 'waktu': rValue['waktu']});
          });
        }
        tempRiwayat.sort((a, b) => b['waktu'].compareTo(a['waktu']));
        if (mounted) {
          setState(() {
            _listPenghuni = tempPenghuni;
            _riwayatAkses = tempRiwayat;
            _applyFilter(_activeFilter);
            _isLoading = false;
          });
        }
      }
    } catch (e) { debugPrint("Error: $e"); }
  }

  void _applyFilter(String filter) {
    _activeFilter = filter;
    DateTime now = DateTime.now();
    setState(() {
      _filteredRiwayat = _riwayatAkses.where((item) {
        try {
          DateTime itemDate = DateTime.parse(item['waktu']);
          if (filter == "Hari Ini") return itemDate.year == now.year && itemDate.month == now.month && itemDate.day == now.day;
          if (filter == "Minggu Ini") return now.difference(itemDate).inDays <= 7;
          if (filter == "Bulan Ini") return itemDate.year == now.year && itemDate.month == now.month;
          if (filter == "Tahun Ini") return itemDate.year == now.year;
        } catch (e) { return false; }
        return true;
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    int total = _listPenghuni.length;
    int inside = _listPenghuni.where((p) => p['posisi'] == "DI_DALAM").length;
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FE),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: _isEmergency ? Colors.red.shade900 : const Color(0xFF1A237E),
        title: const Text("DASHBOARD PENGHUNI", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
        centerTitle: true,
      ),
      body: _isLoading 
          ? const Center(child: CircularProgressIndicator())
          : CustomScrollView(
              slivers: [
                SliverToBoxAdapter(child: _buildHeader(inside, total - inside, total)),
                SliverToBoxAdapter(child: _buildFilterSection()),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => _buildActivityCard(_filteredRiwayat[index]),
                      childCount: _filteredRiwayat.length,
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildHeader(int inside, int outside, int total) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
      decoration: const BoxDecoration(color: Color(0xFF1A237E), borderRadius: BorderRadius.only(bottomLeft: Radius.circular(30), bottomRight: Radius.circular(30))),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _statBox("TOTAL", total.toString()),
          _statBox("DALAM", inside.toString()),
          _statBox("LUAR", outside.toString()),
        ],
      ),
    );
  }

  Widget _statBox(String title, String value) {
    return Column(
      children: [
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
        Text(title, style: const TextStyle(color: Colors.white70, fontSize: 10)),
      ],
    );
  }

  Widget _buildFilterSection() {
    List<String> filters = ["Hari Ini", "Minggu Ini", "Bulan Ini", "Tahun Ini"];
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: filters.length,
        itemBuilder: (context, index) {
          bool isSelected = _activeFilter == filters[index];
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(label: Text(filters[index]), selected: isSelected, onSelected: (_) => _applyFilter(filters[index]), showCheckmark: false),
          );
        },
      ),
    );
  }

  Widget _buildActivityCard(Map<String, dynamic> data) {
    bool isMasuk = data['status'] == "MASUK";
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: Icon(isMasuk ? Icons.login : Icons.logout, color: isMasuk ? Colors.green : Colors.red),
        title: Text(data['nama'].toString().toUpperCase(), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
        subtitle: Text(data['status'], style: const TextStyle(fontSize: 11)),
        trailing: Text(data['waktu'].toString().split(' ')[1], style: const TextStyle(fontWeight: FontWeight.bold)),
      ),
    );
  }
}

// --- HALAMAN 2: MONITORING SENSOR ---
class SensorMonitoringPage extends StatefulWidget {
  const SensorMonitoringPage({super.key});

  @override
  State<SensorMonitoringPage> createState() => _SensorMonitoringPageState();
}

class _SensorMonitoringPageState extends State<SensorMonitoringPage> {
  final String _dbUrl = "https://uas-iot-aca18-default-rtdb.asia-southeast1.firebasedatabase.app/.json";
  List<Map<String, dynamic>> _dataGas = [];
  List<Map<String, dynamic>> _dataGetar = [];
  bool _isLoading = true;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _fetchSensorData();
    _timer = Timer.periodic(const Duration(seconds: 2), (t) => _fetchSensorData());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _fetchSensorData() async {
    try {
      final response = await http.get(Uri.parse(_dbUrl));
      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        List<Map<String, dynamic>> tempGas = [];
        List<Map<String, dynamic>> tempGetar = [];

        if (data.containsKey('sensor_gas')) {
          data['sensor_gas'].forEach((key, val) => tempGas.add({...val, 'id': key}));
          tempGas.sort((a, b) => b['timestamp'].compareTo(a['timestamp']));
        }
        if (data.containsKey('sensor_getar')) {
          data['sensor_getar'].forEach((key, val) => tempGetar.add({...val, 'id': key}));
          tempGetar.sort((a, b) => b['timestamp'].compareTo(a['timestamp']));
        }

        if (mounted) {
          setState(() {
            _dataGas = tempGas;
            _dataGetar = tempGetar;
            _isLoading = false;
          });
        }
      }
    } catch (e) { debugPrint(e.toString()); }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F2F5),
      appBar: AppBar(
        title: const Text("LOG SENSOR IOT", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
        backgroundColor: const Color(0xFF1A237E),
        centerTitle: true,
      ),
      body: _isLoading 
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSensorOverview(),
                  const SizedBox(height: 24),
                  const Text("LOG GAS (MQ-2)", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.indigo)),
                  const SizedBox(height: 8),
                  _buildLogList(_dataGas, "Gas"),
                  const SizedBox(height: 24),
                  const Text("LOG GETARAN", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.indigo)),
                  const SizedBox(height: 8),
                  _buildLogList(_dataGetar, "Getar"),
                ],
              ),
            ),
    );
  }

  Widget _buildSensorOverview() {
    String currentGasStatus = _dataGas.isNotEmpty ? _dataGas.first['status'] : "Unknown";
    String currentGetarStatus = _dataGetar.isNotEmpty ? _dataGetar.first['status'] : "Unknown";

    return Row(
      children: [
        _sensorCard("Status Gas", currentGasStatus, currentGasStatus == "AMAN" ? Colors.green : Colors.red, Icons.gas_meter),
        const SizedBox(width: 12),
        _sensorCard("Status Getar", currentGetarStatus, currentGetarStatus == "TENANG" ? Colors.blue : Colors.orange, Icons.vibration),
      ],
    );
  }

  Widget _sensorCard(String label, String value, Color color, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15), border: Border.all(color: color.withOpacity(0.3))),
        child: Column(
          children: [
            Icon(icon, color: color, size: 30),
            const SizedBox(height: 8),
            Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
            Text(value, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 16)),
          ],
        ),
      ),
    );
  }

  Widget _buildLogList(List<Map<String, dynamic>> logs, String type) {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: logs.length > 5 ? 5 : logs.length,
      itemBuilder: (context, index) {
        final log = logs[index];
        bool isSafe = (log['status'] == "AMAN" || log['status'] == "TENANG");
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  CircleAvatar(radius: 4, backgroundColor: isSafe ? Colors.green : Colors.red),
                  const SizedBox(width: 10),
                  Text(type == "Gas" ? "Raw: ${log['nilai_raw']}" : "Hold: ${log['durasi_hold']}ms", style: const TextStyle(fontSize: 13)),
                ],
              ),
              Text(log['status'], style: TextStyle(color: isSafe ? Colors.green : Colors.red, fontWeight: FontWeight.bold, fontSize: 12)),
              Text("TS: ${log['timestamp']}", style: const TextStyle(fontSize: 10, color: Colors.grey)),
            ],
          ),
        );
      },
    );
  }
}

// --- HALAMAN 3: KELOLA USER (BARU) ---
class UserManagementPage extends StatefulWidget {
  const UserManagementPage({super.key});

  @override
  State<UserManagementPage> createState() => _UserManagementPageState();
}

class _UserManagementPageState extends State<UserManagementPage> {
  final String _userUrl = "https://uas-iot-aca18-default-rtdb.asia-southeast1.firebasedatabase.app/user.json";
  List<Map<String, dynamic>> _users = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchUsers();
  }

  Future<void> _fetchUsers() async {
    try {
      final response = await http.get(Uri.parse(_userUrl));
      if (response.statusCode == 200 && response.body != 'null') {
        final Map<String, dynamic> data = json.decode(response.body);
        List<Map<String, dynamic>> temp = [];
        data.forEach((key, val) => temp.add({...val, 'key': key}));
        setState(() => _users = temp);
      } else {
        setState(() => _users = []);
      }
    } catch (e) { debugPrint(e.toString()); }
    setState(() => _isLoading = false);
  }

  Future<void> _saveUser({String? key, required String nama, required String uid}) async {
    final url = key == null ? _userUrl : "https://uas-iot-aca18-default-rtdb.asia-southeast1.firebasedatabase.app/user/$key.json";
    final body = json.encode({
      'nama': nama,
      'uid': uid,
      'posisi': 'DI_LUAR',
      'terdaftar_pada': DateTime.now().millisecondsSinceEpoch ~/ 1000,
    });

    try {
      if (key == null) {
        await http.post(Uri.parse(url), body: body);
      } else {
        await http.patch(Uri.parse(url), body: body);
      }
      _fetchUsers();
    } catch (e) { debugPrint(e.toString()); }
  }

  Future<void> _deleteUser(String key) async {
    try {
      await http.delete(Uri.parse("https://uas-iot-aca18-default-rtdb.asia-southeast1.firebasedatabase.app/user/$key.json"));
      _fetchUsers();
    } catch (e) { debugPrint(e.toString()); }
  }

  void _showUserDialog({String? key, String? oldNama, String? oldUid}) {
    TextEditingController nameCtrl = TextEditingController(text: oldNama);
    TextEditingController uidCtrl = TextEditingController(text: oldUid);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(key == null ? "Tambah Penghuni" : "Edit Penghuni", style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: "Nama Lengkap")),
            TextField(controller: uidCtrl, decoration: const InputDecoration(labelText: "UID Kartu/Tag")),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Batal")),
          ElevatedButton(
            onPressed: () {
              _saveUser(key: key, nama: nameCtrl.text, uid: uidCtrl.text);
              Navigator.pop(context);
            },
            child: const Text("Simpan"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("KELOLA PENGHUNI", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
        backgroundColor: const Color(0xFF1A237E),
        centerTitle: true,
      ),
      body: _isLoading 
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _users.length,
              itemBuilder: (context, index) {
                final user = _users[index];
                return Card(
                  child: ListTile(
                    leading: const CircleAvatar(child: Icon(Icons.person)),
                    title: Text(user['nama'].toString().toUpperCase(), style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text("UID: ${user['uid']}"),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(icon: const Icon(Icons.edit, color: Colors.blue), onPressed: () => _showUserDialog(key: user['key'], oldNama: user['nama'], oldUid: user['uid'])),
                        IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () => _deleteUser(user['key'])),
                      ],
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF1A237E),
        onPressed: () => _showUserDialog(),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}