import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AI Chat with Gemini',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const ChatScreen(),
    );
  }
}

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final List<Map<String, String>> _messages = [];

  // 🔑 ใส่ API Key ของคุณที่นี่ (ได้จาก https://aistudio.google.com/app/apikey)
  static const String apiKey = "AIzaSyDN_nqFnxI4u7rSVVE3VqqQBEKSBJvIjW8";

  // ✅ ลองใช้โมเดลใหม่
  static const String model = "gemini-2.0-flash-exp";

  Future<String> _sendMessageToGemini(String userMessage) async {
    // ✅ ลองหลายโมเดล
    const List<String> models = [
      "gemini-2.0-flash-exp",
      "gemini-1.5-flash",
      "gemini-1.5-pro",
      "gemini-pro"
    ];
    
    String? lastError;
    
    for (String testModel in models) {
      final url =
          "https://generativelanguage.googleapis.com/v1beta/models/$testModel:generateContent?key=$apiKey";

      try {
        print("🧪 ทดสอบโมเดล: $testModel");
        
        final response = await http.post(
          Uri.parse(url),
          headers: {"Content-Type": "application/json"},
          body: jsonEncode({
            "contents": [
              {
                "parts": [
                  {"text": userMessage}
                ]
              }
            ]
          }),
        );

        print("📤 Response Status: ${response.statusCode}");

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          
          if (data.containsKey('candidates') && 
              data['candidates'] != null && 
              data['candidates'].isNotEmpty) {
            print("✅ โมเดล $testModel ใช้งานได้!");
            return data["candidates"][0]["content"]["parts"][0]["text"];
          }
        } else if (response.statusCode == 404) {
          print("❌ โมเดล $testModel ไม่พบ");
          lastError = "โมเดล $testModel ไม่มีอยู่";
          continue; // ลองโมเดลถัดไป
        } else {
          lastError = "Error ${response.statusCode}: ${response.reasonPhrase}";
        }
      } catch (e) {
        print("❌ Exception with $testModel: $e");
        lastError = "เกิดข้อผิดพลาด: $e";
        continue;
      }
    }
    
    return "❌ ไม่สามารถเชื่อมต่อกับ AI ได้ - $lastError\n\nกรุณาตรวจสอบ API Key ของคุณ";
  }

  void _handleSendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _messages.add({"role": "user", "text": text});
      _controller.clear();
    });

    // ✅ เพิ่ม loading indicator
    setState(() {
      _messages.add({"role": "ai", "text": "กำลังพิมพ์..."});
    });

    final reply = await _sendMessageToGemini(text);

    setState(() {
      _messages.removeLast(); // ลบ loading message
      _messages.add({"role": "ai", "text": reply});
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("AI Chat (Gemini)")),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final msg = _messages[index];
                final isUser = msg["role"] == "user";
                return Container(
                  alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                  padding: const EdgeInsets.all(8),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isUser ? Colors.blue[100] : Colors.green[100],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      msg["text"] ?? "",
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: const InputDecoration(
                      hintText: "พิมพ์ข้อความ...",
                      border: OutlineInputBorder(),
                    ),
                    onSubmitted: (_) => _handleSendMessage(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.send),
                  onPressed: _handleSendMessage,
                )
              ],
            ),
          ),
        ],
      ),
    );
  }
}