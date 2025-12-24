import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class LeaderboardPage extends StatelessWidget {
  const LeaderboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Leaderboard"),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<QuerySnapshot>(
        // Fetch top 20 scores, ordered by score descending (High to Low)
        stream: FirebaseFirestore.instance
            .collection('scores')
            .orderBy('score', descending: true)
            .limit(20)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text("No scores yet!"));
          }

          final scores = snapshot.data!.docs;

          return ListView.builder(
            itemCount: scores.length,
            itemBuilder: (context, index) {
              final data = scores[index].data() as Map<String, dynamic>;
              
              // Handle potential missing fields nicely
              final String email = data['email'] ?? 'Unknown';
              final int score = data['score'] ?? 0;
              final String category = data['category'] ?? 'General';

              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: index < 3 ? Colors.amber : Colors.grey,
                  child: Text("#${index + 1}", style: const TextStyle(color: Colors.white)),
                ),
                title: Text(email.split('@')[0]), // Show name only (remove @gmail.com)
                subtitle: Text("Category: $category"),
                trailing: Text(
                  "$score pts",
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                ),
              );
            },
          );
        },
      ),
    );
  }
}