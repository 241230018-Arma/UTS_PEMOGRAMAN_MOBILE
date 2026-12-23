import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/app_data.dart';
import '../services/database_helper.dart';
import 'kurir_chat_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<Map<String, dynamic>> _ongoingPickups = [];
  List<Map<String, dynamic>> _completedPickups = [];
  List<Map<String, dynamic>> _redemptions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadHistory();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // READ: Ambil semua data riwayat dari SQLite
  Future<void> _loadHistory() async {
    setState(() => _isLoading = true);

    final pickups =
        await DatabaseHelper.instance.getPickups(AppData.userEmail);
    final redemptions =
        await DatabaseHelper.instance.getRedemptions(AppData.userEmail);

    if (!mounted) return;

    setState(() {
      _ongoingPickups = pickups
          .where((p) => p['status'] != 'Selesai')
          .toList();
      _completedPickups = pickups
          .where((p) => p['status'] == 'Selesai')
          .toList();
      _redemptions = redemptions;
      AppData.hasOngoingPickup = _ongoingPickups.isNotEmpty;
      _isLoading = false;
    });
  }

  // UPDATE: Ubah status penjemputan menjadi 'Selesai'
  Future<void> _markAsCompleted(int id) async {
    await DatabaseHelper.instance.updatePickupStatus(id, 'Selesai');
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Penjemputan ditandai selesai!'),
        backgroundColor: Color(0xFF4CAF50),
      ),
    );
    _loadHistory();
  }

  // DELETE: Hapus/batalkan jadwal penjemputan
  Future<void> _confirmDeletePickup(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Hapus Riwayat?',
          style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        content: Text(
          'Data penjemputan ini akan dihapus permanen dari riwayat.',
          style: GoogleFonts.poppins(fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Hapus', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await DatabaseHelper.instance.deletePickup(id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Data penjemputan berhasil dihapus.'),
          backgroundColor: Colors.orange,
        ),
      );
      _loadHistory();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Text(
          'Riwayat Setor',
          style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: const Color(0xFF4CAF50),
          unselectedLabelColor: Colors.grey,
          indicatorColor: const Color(0xFF4CAF50),
          labelStyle:
              GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600),
          tabs: [
            Tab(text: 'Sedang Berlangsung (${_ongoingPickups.length})'),
            Tab(text: 'Selesai (${_completedPickups.length + _redemptions.length})'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [_buildOngoingTab(), _buildCompletedTab()],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.pushNamed(context, '/jemput').then((_) {
            _loadHistory();
          });
        },
        backgroundColor: const Color(0xFF4CAF50),
        icon: const Icon(Icons.add),
        label: Text(
          'Setor Bahan Baku Sekarang',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  Widget _buildOngoingTab() {
    if (_ongoingPickups.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.recycling, size: 40, color: Colors.grey[400]),
              ),
              const SizedBox(height: 16),
              Text(
                'Tidak ada penjemputan terjadwal.',
                style:
                    GoogleFonts.poppins(fontSize: 14, color: Colors.grey[600]),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  Navigator.pushNamed(context, '/jemput').then((_) {
                    _loadHistory();
                  });
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4CAF50),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(
                  'Setor Bahan Baku Sekarang',
                  style: GoogleFonts.poppins(color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadHistory,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _ongoingPickups.length,
        itemBuilder: (context, index) {
          final item = _ongoingPickups[index];
          final id = item['id'] as int;
          final material = item['material_type'] as String;
          final weight = (item['weight_kg'] as num).toDouble();
          final points = item['points_earned'] as int;
          final address = item['address'] as String;
          final schedule = item['schedule_date'] as String;
          final status = item['status'] as String;

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFF4CAF50),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        status.toUpperCase(),
                        style: GoogleFonts.poppins(
                          fontSize: 10,
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '+$points Poin',
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF4CAF50),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const CircleAvatar(
                      radius: 20,
                      backgroundColor: Color(0xFF4CAF50),
                      child: Icon(Icons.person, color: Colors.white, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Kurir Prasetyo',
                            style: GoogleFonts.poppins(
                                fontSize: 13, fontWeight: FontWeight.w600),
                          ),
                          GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => const KurirChatScreen()),
                              );
                            },
                            child: Text(
                              'CHAT & LACAK KURIR',
                              style: GoogleFonts.poppins(
                                fontSize: 10,
                                color: const Color(0xFF4CAF50),
                                fontWeight: FontWeight.w600,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Material: $material (${weight.toStringAsFixed(1)} Kg)',
                  style: GoogleFonts.poppins(
                      fontSize: 12, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  'Jadwal: $schedule',
                  style:
                      GoogleFonts.poppins(fontSize: 11, color: Colors.grey[700]),
                ),
                const SizedBox(height: 4),
                Text(
                  'Alamat: $address',
                  style:
                      GoogleFonts.poppins(fontSize: 11, color: Colors.grey[600]),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _confirmDeletePickup(id),
                        icon: const Icon(Icons.delete_outline,
                            size: 16, color: Colors.red),
                        label: Text(
                          'Hapus',
                          style: GoogleFonts.poppins(
                              fontSize: 12, color: Colors.red),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.red),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _markAsCompleted(id),
                        icon: const Icon(Icons.check,
                            size: 16, color: Colors.white),
                        label: Text(
                          'Selesaikan',
                          style: GoogleFonts.poppins(
                              fontSize: 12, color: Colors.white),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF4CAF50),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildCompletedTab() {
    final hasAny = _completedPickups.isNotEmpty || _redemptions.isNotEmpty;

    if (!hasAny) {
      return Center(
        child: Text(
          'Belum ada riwayat transaksi selesai.',
          style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey[600]),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadHistory,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ..._completedPickups.map((item) {
            final id = item['id'] as int;
            return _buildHistoryItem(
              date: item['schedule_date'] as String,
              title: 'Setor: ${item['material_type']}',
              amount: '+${item['points_earned']} Poin',
              icon: Icons.check_circle,
              iconColor: const Color(0xFF4CAF50),
              onDelete: () => _confirmDeletePickup(id),
            );
          }),
          ..._redemptions.map((item) {
            return _buildHistoryItem(
              date: item['date'] as String,
              title: 'Tukar: ${item['product_name']}',
              amount: '-${item['points_used']} Poin',
              icon: Icons.confirmation_number,
              iconColor: Colors.purple,
            );
          }),
        ],
      ),
    );
  }

  Widget _buildHistoryItem({
    required String date,
    required String title,
    required String amount,
    required IconData icon,
    required Color iconColor,
    VoidCallback? onDelete,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.poppins(
                      fontSize: 13, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  date,
                  style:
                      GoogleFonts.poppins(fontSize: 11, color: Colors.grey[600]),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                amount,
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: amount.startsWith('+')
                      ? const Color(0xFF4CAF50)
                      : Colors.red,
                ),
              ),
              if (onDelete != null)
                GestureDetector(
                  onTap: onDelete,
                  child: const Padding(
                    padding: EdgeInsets.only(top: 4),
                    child: Icon(Icons.delete_outline,
                        size: 16, color: Colors.grey),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}