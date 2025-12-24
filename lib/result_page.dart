import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'home_page.dart'; // Needed to navigate back cleanly

class ResultPage extends StatefulWidget {
  final int score;
  final int total;
  final String category; // Added this to track the subject

  const ResultPage({
    super.key,
    required this.score,
    required this.total,
    required this.category,
  });

  @override
  State<ResultPage> createState() => _ResultPageState();
}

class _ResultPageState extends State<ResultPage> {
  @override
  void initState() {
    super.initState();
    // Save the score automatically when the page opens
    saveScoreToFirebase();
  }

 Future<void> saveScoreToFirebase() async {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) return;

  final firebase = FirebaseFirestore.instance;
  final userDoc = firebase.collection('users').doc(user.uid);

  // 1. Save to User's Private History (For Profile Page)
  await userDoc.collection('history').add({
    'score': widget.score,
    'total': widget.total,
    'category': widget.category,
    'timestamp': FieldValue.serverTimestamp(),
  });

  // 2. Save to Global Leaderboard (For Leaderboard Page)
  // We add the email so we know WHO got this score
  await firebase.collection('scores').add({
    'email': user.email ?? "Anonymous",
    'score': widget.score,
    'total': widget.total,
    'category': widget.category,
    'timestamp': FieldValue.serverTimestamp(),
  });

  // Optional: Update the user's "Best Score" if you want a simpler leaderboard
  // But the above 'scores' collection is enough for the list we made.
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.deepPurple,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.emoji_events, size: 100, color: Colors.yellow),
            const SizedBox(height: 20),
            const Text(
              "Quiz Completed!",
              style: TextStyle(fontSize: 30, color: Colors.white, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            Text(
              "Your Score: ${widget.score} / ${widget.total}",
              style: const TextStyle(fontSize: 24, color: Colors.white70),
            ),
            const SizedBox(height: 50),
            ElevatedButton(
              onPressed: () {
                // Return to Home Page and clear the navigation stack
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (context) => const HomePage()),
                  (route) => false,
                );
              },
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
              ),
              child: const Text("Play Again"),
            ),
          ],
        ),
      ),
    );
  }
}