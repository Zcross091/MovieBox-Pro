import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'auth_provider.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  String _selectedEngine = 'Setting_exo_Engine';
  String _defaultQuality = '1080p';

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, auth, _) {
        final user = auth.user;
        final session = auth.session;
        final isVip = user?['isVip'] == true;

        return Scaffold(
          backgroundColor: const Color(0xFF0B0B0E),
          appBar: AppBar(
            backgroundColor: const Color(0xFF0B0B0E),
            elevation: 0,
            title: const Text('Settings & Profile', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // User VIP Card
              Card(
                color: const Color(0xFF161622),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(
                    color: isVip ? const Color(0xFFFFB800) : const Color(0xFFE50914).withOpacity(0.3),
                    width: 1,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: isVip ? const Color(0xFFFFB800) : const Color(0xFFE50914),
                        child: const Icon(Icons.person, color: Colors.white, size: 32),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user?['email'] ?? 'demo@movieboxpro.app',
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              isVip ? 'VIP Membership Active (Unlimited 4K & Org)' : 'Free Membership Tier',
                              style: TextStyle(fontSize: 12, color: isVip ? const Color(0xFFFFB800) : Colors.grey[400]),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),
              const Text('Playback Engine Preferences', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
              const SizedBox(height: 12),
              Card(
                color: const Color(0xFF161622),
                child: Column(
                  children: [
                    RadioListTile<String>(
                      activeColor: const Color(0xFFE50914),
                      title: const Text('ExoPlayer / Media3 (Default Android)', style: TextStyle(fontSize: 14)),
                      subtitle: const Text('Setting_exo_Engine - Native Android HLS & DASH player', style: TextStyle(fontSize: 12, color: Colors.grey)),
                      value: 'Setting_exo_Engine',
                      groupValue: _selectedEngine,
                      onChanged: (val) => setState(() => _selectedEngine = val!),
                    ),
                    RadioListTile<String>(
                      activeColor: const Color(0xFFE50914),
                      title: const Text('FebPlayer (VLC + FFmpeg Core)', style: TextStyle(fontSize: 14)),
                      subtitle: const Text('Setting_feb_Engine - libfebplayer.so + libfvl.so decoder', style: TextStyle(fontSize: 12, color: Colors.grey)),
                      value: 'Setting_feb_Engine',
                      groupValue: _selectedEngine,
                      onChanged: (val) => setState(() => _selectedEngine = val!),
                    ),
                    RadioListTile<String>(
                      activeColor: const Color(0xFFE50914),
                      title: const Text('Auto Engine Selection', style: TextStyle(fontSize: 14)),
                      subtitle: const Text('Setting_Auto_Engine - Select best engine dynamically', style: TextStyle(fontSize: 12, color: Colors.grey)),
                      value: 'Setting_Auto_Engine',
                      groupValue: _selectedEngine,
                      onChanged: (val) => setState(() => _selectedEngine = val!),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),
              const Text('Default Quality Preference', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
              const SizedBox(height: 12),
              Card(
                color: const Color(0xFF161622),
                child: ListTile(
                  leading: const Icon(Icons.hd, color: Color(0xFFE50914)),
                  title: const Text('Default Stream Quality'),
                  subtitle: Text('Current: $_defaultQuality'),
                  trailing: DropdownButton<String>(
                    value: _defaultQuality,
                    dropdownColor: const Color(0xFF181824),
                    style: const TextStyle(color: Colors.white),
                    items: ['360p', '720p', '1080p', '4K', '8K', 'org']
                        .map((q) => DropdownMenuItem(value: q, child: Text(q)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _defaultQuality = val);
                    },
                  ),
                ),
              ),

              const SizedBox(height: 24),
              const Text('Offline Download Queue (Room DB)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
              const SizedBox(height: 12),
              Card(
                color: const Color(0xFF161622),
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.downloading, color: Color(0xFFE50914)),
                      title: const Text('DownloadService Status'),
                      subtitle: const Text('Room DB HLS segment queue ready'),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(color: Colors.green.withOpacity(0.2), borderRadius: BorderRadius.circular(4)),
                        child: const Text('IDLE', style: TextStyle(color: Colors.green, fontSize: 11, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),
              const Text('Session & Crypto Security', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
              const SizedBox(height: 12),
              Card(
                color: const Color(0xFF161622),
                child: Column(
                  children: [
                    _buildRow('Session Status', session != null ? 'Active' : 'Inactive (Guest)'),
                    _buildRow('Crypto Layer', 'AES-GCM / NoPadding (session.c)'),
                    _buildRow('Key Store 1', 'moviebox_api_v2_aes'),
                    _buildRow('Key Store 2', 'moviebox_api_v2_rsa'),
                    _buildRow('Key Version (sk_ver)', session?['sk_ver'] ?? '0x1F2A9B'),
                    _buildRow('Local Forwarder', 'FebHttpsForwarder on 127.0.0.1'),
                  ],
                ),
              ),

              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    auth.logout();
                    Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
                  },
                  icon: const Icon(Icons.logout),
                  label: const Text('Log Out'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFE50914),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }

  Widget _buildRow(String label, String val) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          SizedBox(width: 140, child: Text(label, style: TextStyle(fontSize: 12, color: Colors.grey[400]))),
          Expanded(child: Text(val, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.white))),
        ],
      ),
    );
  }
}
