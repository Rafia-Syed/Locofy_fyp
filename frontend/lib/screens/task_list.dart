import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class TaskListScreen extends StatefulWidget {
  @override
  _TaskListScreenState createState() => _TaskListScreenState();
}

class _TaskListScreenState extends State<TaskListScreen> {
  bool aiPoweredReminders = false;
  int selectedBottomIndex = 1; // 0 completed, 1 add task, 2 notifications

  @override
  Widget build(BuildContext context) {
    final poppins = GoogleFonts.poppins();

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Top row: AI Powered Reminders pill (WITH toggle inside) + profile placeholder
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
              child: Row(
                children: [
                  // ✅ Toggle moved INSIDE this pill
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.black12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Image.asset(
                          "assets/icon.png",
                          width: 16,
                          height: 16,
                          fit: BoxFit.contain,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          "AI Powered Reminders",
                          style: poppins.copyWith(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: const Color(0xFF4B5563),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Transform.scale(
                          scale: 0.7,
                          child: Switch(
                            value: aiPoweredReminders,
                            onChanged: (v) => setState(() => aiPoweredReminders = v),
                            activeColor: Colors.white,
                            activeTrackColor: const Color(0xFF3B82F6),
                            inactiveThumbColor: Colors.white,
                            inactiveTrackColor: Colors.grey.shade300,
                            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                        ),
                        Text(
                          aiPoweredReminders ? "ON" : "OFF",
                          style: poppins.copyWith(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey.shade500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  // Profile picture placeholder (empty circle)
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: Colors.grey.shade300,
                  ),
                ],
              ),
            ),

            // Tasks List (dummy data for now)
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Tasks List",
                    style: poppins.copyWith(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF111827),
                    ),
                  ),
                  SizedBox(height: 20),
                  TaskCard(), // The task card will be placed here
                ],
              ),
            ),

            // Spacer to push the bottom navigation to the bottom
            const Spacer(),

            // Bottom navigation (UI-only)
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 6, 10, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _navItem(
                    poppins: poppins,
                    icon: Icons.check_circle_outline,
                    label: "Completed",
                    isActive: selectedBottomIndex == 0,
                    onTap: () => setState(() => selectedBottomIndex = 0),
                    isCenter: false,
                  ),
                  _navItem(
                    poppins: poppins,
                    icon: Icons.add,
                    label: "Add Task",
                    isActive: selectedBottomIndex == 1,
                    onTap: () => setState(() => selectedBottomIndex = 1),
                    isCenter: true,
                  ),
                  _navItem(
                    poppins: poppins,
                    icon: Icons.notifications_none,
                    label: "Notifications",
                    isActive: selectedBottomIndex == 2,
                    onTap: () => setState(() => selectedBottomIndex = 2),
                    isCenter: false,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------- Bottom nav item ----------

  Widget _navItem({
    required TextStyle poppins,
    required IconData icon,
    required String label,
    required bool isActive,
    required VoidCallback onTap,
    required bool isCenter,
  }) {
    final inactive = const Color(0xFFB6BDC6);
    final active = const Color(0xFF6B7280);

    if (isCenter) {
      return Expanded(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GestureDetector(
              onTap: onTap,
              child: Container(
                width: 56,
                height: 56,
                decoration: const BoxDecoration(
                  color: Color(0xFF7FA3D6),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.add, size: 34, color: Colors.white),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: poppins.copyWith(
                fontSize: 10,
                fontWeight: FontWeight.w500,
                color: isActive ? active : inactive,
              ),
            ),
          ],
        ),
      );
    }

    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 24, color: isActive ? active : inactive),
            const SizedBox(height: 4),
            Text(
              label,
              style: poppins.copyWith(
                fontSize: 10,
                fontWeight: FontWeight.w500,
                color: isActive ? active : inactive,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class TaskCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final poppins = GoogleFonts.poppins();

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.location_on, color: Colors.blue),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    "Shopping at mall", // Task Name (dummy data)
                    style: poppins.copyWith(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 8),
            Text(
              "Date created: 19/12/2025", // Date (dummy data)
              style: poppins.copyWith(color: Colors.grey),
            ),
            SizedBox(height: 12),
            Text(
              "Dolmen City, HC-3, Sea View Road, Marine Promenade, Karachi South, Karachi, Pakistan", // Location (dummy data)
              style: poppins.copyWith(color: Colors.black),
            ),
            SizedBox(height: 16),
            Row(
              children: [
                IconButton(
                  onPressed: () {}, // Placeholder for functionality
                  icon: Icon(Icons.delete),
                  color: Colors.red,
                ),
                IconButton(
                  onPressed: () {}, // Placeholder for functionality
                  icon: Icon(Icons.check_circle),
                  color: Colors.green,
                ),
                IconButton(
                  onPressed: () {}, // Placeholder for functionality
                  icon: Icon(Icons.edit),
                  color: Colors.blue,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
