import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:locofy/screens/account_profile.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends State<NotificationSettingsScreen> {
  bool pushNotification = true;
  bool soundVibration = true;
  bool aiReminders = false;

  @override
  Widget build(BuildContext context) {
    final poppins = GoogleFonts.poppins();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        shadowColor: Colors.black12,
        centerTitle: true,
        foregroundColor: Colors.black,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Account",
          style: poppins.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Tabs
            Container(
              color: Colors.white,
              padding: const EdgeInsets.only(top: 10),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Center(
                          child: GestureDetector(
                            onTap: () {
                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const AccountScreen(),
                                ),
                              );
                            },
                            child: Text(
                              "Profile",
                              style: poppins.copyWith(
                                fontSize: 13,
                                color: Colors.grey.shade400,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Center(
                          child: Text(
                            "Notification Settings",
                            style: poppins.copyWith(
                              fontSize: 13,
                              color: Colors.black,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(height: 1, color: Colors.grey.shade200),

                  Row(
                    children: [
                      const Expanded(child: SizedBox()),
                      Expanded(
                        child: Center(
                          child: Container(
                            height: 2.5,
                            width: 130,
                            decoration: BoxDecoration(
                              color: Colors.black,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 10),

            // Settings list
            _settingRow(
              poppins: poppins,
              icon: Icons.notifications_none_rounded,
              title: "Push Notification",
              value: pushNotification,
              onChanged: (v) => setState(() => pushNotification = v),
            ),
            _settingRow(
              poppins: poppins,
              icon: Icons.volume_up_outlined,
              title: "Sound & Vibrations",
              value: soundVibration,
              onChanged: (v) => setState(() => soundVibration = v),
            ),

            // ✅ No icon param here anymore (because we use asset image)
            _settingRowWithDescription(
              poppins: poppins,
              title: "AI Powered Reminders",
              description:
                  "AI-powered reminders use location and geofencing to suggest tasks. Get notified when you enter places where you usually complete tasks.",
              value: aiReminders,
              onChanged: (v) => setState(() => aiReminders = v),
            ),
          ],
        ),
      ),
    );
  }

  Widget _settingRow({
    required TextStyle poppins,
    required IconData icon,
    required String title,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      child: Row(
        children: [
          Icon(icon, size: 22, color: Colors.black),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: poppins.copyWith(
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
                color: Colors.black,
              ),
            ),
          ),
          Transform.scale(
            scale: 0.9,
            child: Switch(
              value: value,
              onChanged: onChanged,
              activeColor: Colors.white,
              activeTrackColor: const Color(0xFF3B82F6),
              inactiveThumbColor: Colors.white,
              inactiveTrackColor: Colors.grey.shade300,
            ),
          ),
        ],
      ),
    );
  }

  // ✅ AI Powered Reminders row uses asset icon
  Widget _settingRowWithDescription({
    required TextStyle poppins,
    required String title,
    required String description,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Image.asset(
              "assets/icon.png", // ✅ your asset icon
              width: 22,
              height: 22,
              fit: BoxFit.contain,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: poppins.copyWith(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  description,
                  style: poppins.copyWith(
                    fontSize: 11.2,
                    color: Colors.grey.shade600,
                    height: 1.35,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Transform.scale(
              scale: 0.9,
              child: Switch(
                value: value,
                onChanged: onChanged,
                activeColor: Colors.white,
                activeTrackColor: const Color(0xFF3B82F6),
                inactiveThumbColor: Colors.white,
                inactiveTrackColor: Colors.grey.shade300,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
