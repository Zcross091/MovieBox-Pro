import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'auth_provider.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, auth, _) {
        final user = auth.user;
        final session = auth.session;

        return Scaffold(
          appBar: AppBar(title: const Text('Dashboard')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'Account',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.person),
                  title: Text(user?['email'] ?? 'Unknown'),
                  subtitle: Text(user?['isVip'] == true ? 'VIP Member' : 'Standard User'),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: (user?['isVip'] == true)
                          ? Colors.amber.withOpacity(0.2)
                          : Colors.grey.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      user?['isVip'] == true ? 'VIP' : 'Standard',
                      style: TextStyle(
                        color: user?['isVip'] == true ? Colors.amber : Colors.grey,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Session',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Card(
                child: Column(
                  children: [
                    _buildSessionRow('Status', session != null ? 'Active' : 'Inactive'),
                    _buildSessionRow('Encryption', 'AES-GCM / NoPadding'),
                    _buildSessionRow('Key Alias 1', 'moviebox_api_v2_aes'),
                    _buildSessionRow('Key Alias 2', 'moviebox_api_v2_rsa'),
                    _buildSessionRow('SK Version', session?['sk_ver'] ?? 'N/A'),
                    _buildSessionRow('Expires At', session?['uid_v2_exp'] ?? 'N/A'),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Architecture',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    ListTile(
                      leading: Icon(Icons.extension),
                      title: Text('Flutter add-to-app'),
                      subtitle: Text('Java/Kotlin UI + Flutter player module'),
                    ),
                    ListTile(
                      leading: Icon(Icons.lock),
                      title: Text('Native secrets'),
                      subtitle: Text('libapisecrets.so via JNI'),
                    ),
                    ListTile(
                      leading: Icon(Icons.video_library),
                      title: Text('Playback engines'),
                      subtitle: Text('ExoPlayer / FebPlayer (VLC + FFmpeg)'),
                    ),
                    ListTile(
                      leading: Icon(Icons.link),
                      title: Text('Stream signing'),
                      subtitle: Text('KEY1..KEY8 CDN URL parameters'),
                    ),
                    ListTile(
                      leading: Icon(Icons.device_hub),
                      title: Text('Local forwarder'),
                      subtitle: Text('FebHttpsForwarder on 127.0.0.1'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    auth.logout();
                    Navigator.pushNamedAndRemoveUntil(
                      context,
                      '/login',
                      (_) => false,
                    );
                  },
                  icon: const Icon(Icons.logout),
                  label: const Text('Logout'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSessionRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          SizedBox(width: 120, child: Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey))),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 12))),
        ],
      ),
    );
  }
}
