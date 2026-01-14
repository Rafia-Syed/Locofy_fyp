import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:locofy/screens/auth/login.dart';

class FirstScreen extends StatelessWidget {
  const FirstScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF7FA9D9),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            children: [
              // CENTERED TEXT SECTION
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      "LOCOFY",
                      style: GoogleFonts.audiowide(
                        fontSize: 55,
                        fontWeight: FontWeight
                            .normal, // Autowide usually looks good with normal weight
                        color: Colors.white,
                        shadows: [
                          Shadow(
                            offset: Offset(
                              2,
                              6,
                            ), // x: 2, y: 6 (like CSS 2px 6px)
                            blurRadius: 5, // blur: 5px
                            color: Colors.black, // shadow color
                          ),
                        ], // white color
                      ),
                    ),

                    // SizedBox(height: 0),
                    Text(
                      "Turn your day into a plan that works",
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16, color: Colors.black),
                    ),
                  ],
                ),
              ),

              // BUTTON AT BOTTOM
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (context) => LoginScreen()),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                    ),
                  ),
                  child: Text(
                    "Get Started",
                    style: TextStyle(
                      fontSize: 18,
                      color: Color(0xFF7FA9D9),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),

              SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}
