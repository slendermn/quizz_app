import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:html_unescape/html_unescape.dart';
import 'package:hive/hive.dart'; // Import Hive
import 'result_page.dart';

class QuizPage extends StatefulWidget {
  final String categoryName;
  final int categoryId;

  const QuizPage({super.key, required this.categoryName, required this.categoryId});

  @override
  State<QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends State<QuizPage> {
  List<Map<String, dynamic>> questions = [];
  int currentIndex = 0;
  int score = 0;
  bool isLoading = true;
  final unescape = HtmlUnescape();

  @override
  void initState() {
    super.initState();
    fetchQuestions();
  }

  Future<void> fetchQuestions() async {
    final url = 'https://opentdb.com/api.php?amount=10&category=${widget.categoryId}&type=multiple';
    
    // Hive Configuration
    final box = Hive.box('quiz_cache'); 
    final cacheKey = 'category_${widget.categoryId}'; // Unique ID (e.g., category_18)

    try {
      // 1. Try to fetch from the Internet (with 5-second timeout)
      final response = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final List results = data['results'];

        List<Map<String, dynamic>> loadedQuestions = [];

        for (var item in results) {
          List<String> options = List<String>.from(item['incorrect_answers']);
          options.add(item['correct_answer']);
          options.shuffle(); 

          loadedQuestions.add({
            'question': unescape.convert(item['question']),
            'options': options.map((e) => unescape.convert(e)).toList(),
            'correct_answer': unescape.convert(item['correct_answer']),
          });
        }

        // 2. SUCCESS! Save new questions to local database
        await box.put(cacheKey, loadedQuestions);
        print("Questions saved to offline cache!");

        if (mounted) {
          setState(() {
            questions = loadedQuestions;
            isLoading = false;
          });
        }
      } else {
        throw Exception("API Error");
      }
    } catch (e) {
      print("Network failed: $e. Checking offline cache...");

      // 3. Network Failed? Try to load from Hive
      if (box.containsKey(cacheKey)) {
        // We found saved questions!
        final dynamic cachedData = box.get(cacheKey);
        
        // Convert dynamic data back to List<Map>
        // (Hive stores data as List<dynamic>, so we must cast it carefully)
        List<Map<String, dynamic>> offlineQuestions = 
            (cachedData as List).map((item) => Map<String, dynamic>.from(item as Map)).toList();

        if (mounted) {
          setState(() {
            questions = offlineQuestions;
            isLoading = false;
          });
          
          // Show a little orange warning bar
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("No Internet: Playing from Offline Cache"),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 2),
            ),
          );
        }
      } else {
        // 4. No Internet AND No Cache?
        if (mounted) {
          setState(() {
            isLoading = false;
          });
        }
      }
    }
  }

  void checkAnswer(String selectedOption) {
    if (selectedOption == questions[currentIndex]['correct_answer']) {
      score++;
    }

    if (currentIndex < questions.length - 1) {
      setState(() {
        currentIndex++;
      });
    } else {
      // Quiz Finished!
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => ResultPage(
            score: score, 
            total: questions.length, 
            category: widget.categoryName
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    
    if (questions.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.categoryName)),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.wifi_off, size: 80, color: Colors.grey),
              const SizedBox(height: 20),
              const Text(
                "No Internet & No Saved Questions",
                style: TextStyle(fontSize: 18),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () {
                  setState(() => isLoading = true);
                  fetchQuestions(); // Retry button
                },
                child: const Text("Try Again"),
              )
            ],
          ),
        ),
      );
    }

    final question = questions[currentIndex];

    return Scaffold(
      appBar: AppBar(
        title: Text("Q: ${currentIndex + 1}/${questions.length}"),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            const SizedBox(height: 20),
            Text(
              question['question'],
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 40),
            ... (question['options'] as List<String>).map((option) {
              return Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 10),
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.all(16),
                    backgroundColor: Colors.deepPurple.shade50,
                  ),
                  onPressed: () => checkAnswer(option),
                  child: Text(option, style: const TextStyle(fontSize: 16)),
                ),
              );
            }).toList(),
          ],
        ),
      ),
    );
  }
}