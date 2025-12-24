import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart'; // Add this to pubspec.yaml for formatting dates

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(body: Center(child: Text("Please login first.")));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text("My Profile"),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // --- HEADER SECTION (User Info) ---
          Container(
            padding: const EdgeInsets.all(24),
            width: double.infinity,
            color: Colors.deepPurple.shade50,
            child: Column(
              children: [
                const CircleAvatar(
                  radius: 40,
                  backgroundColor: Colors.deepPurple,
                  child: Icon(Icons.person, size: 50, color: Colors.white),
                ),
                const SizedBox(height: 10),
                Text(
                  user.email ?? "Guest User",
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 5),
                Text("UID: ${user.uid.substring(0, 5)}...", style: const TextStyle(color: Colors.grey)),
              ],
            ),
          ),

          // --- HISTORY SECTION (List of Games) ---
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              // Fetch from: users -> [uid] -> history
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(user.uid)
                  .collection('history')
                  .orderBy('timestamp', descending: true) // Newest first
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.history, size: 50, color: Colors.grey),
                        SizedBox(height: 10),
                        Text("No quizzes played yet!"),
                      ],
                    ),
                  );
                }

                final history = snapshot.data!.docs;

                return ListView.builder(
                  itemCount: history.length,
                  itemBuilder: (context, index) {
                    final data = history[index].data() as Map<String, dynamic>;
                    
                    // Safe data extraction
                    final score = data['score'] ?? 0;
                    final total = data['total'] ?? 10;
                    final category = data['category'] ?? 'Unknown';
                    
                    // Date Formatting (Requires intl package or simple toString)
                    Timestamp? t = data['timestamp'];
                    String date = t != null 
                        ? DateFormat('MMM d, y - h:mm a').format(t.toDate()) 
                        : "Just now";

                    // Determine Color based on pass/fail (50%)
                    bool passed = score >= (total / 2);

                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: passed ? Colors.green : Colors.red,
                          child: Icon(
                            passed ? Icons.check : Icons.close,
                            color: Colors.white,
                          ),
                        ),
                        title: Text(category, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text(date),
                        trailing: Text(
                          "$score/$total",
                          style: TextStyle(
                            fontSize: 18, 
                            fontWeight: FontWeight.bold,
                            color: passed ? Colors.green : Colors.red
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}