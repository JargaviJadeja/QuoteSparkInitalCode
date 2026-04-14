import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class QuoteDetailScreen extends StatelessWidget {
  final String quote;
  final String author;
  final String category;
  final String quoteId;

  const QuoteDetailScreen({
    super.key,
    required this.quote,
    required this.author,
    required this.category,
    required this.quoteId,
  });

  Color _getCategoryColor() {
    switch (category) {
      case 'Self-esteem':
        return const Color(0xFF42A5F5);
      case 'Relationships':
        return const Color(0xFFF03535);
      case 'Healing':
        return const Color(0xFF5EF035);
      case 'Confidence':
        return const Color(0xFFAB47BC);
      case 'Spirituality':
        return const Color(0xFF26A69A);
      case 'Goal achievement':
        return const Color(0xFF7E57C2);
      default:
        return const Color(0xFF8B5CF6); // Default purple
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeColor = _getCategoryColor();

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          /// Content
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(25),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Align(
                    alignment: Alignment.topLeft,
                    child: IconButton(
                      icon: const Icon(Icons.arrow_back, color: Color(0xFF1F2937)),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),

                  const Spacer(),

                  Text(
                    '"$quote"',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 28,
                      color: Color(0xFF1F2937),
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 20),

                  Text(
                    "- $author",
                    style: const TextStyle(
                      fontSize: 18,
                      color: Colors.black54,
                      fontStyle: FontStyle.italic,
                    ),
                  ),

                  const SizedBox(height: 30),

                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    decoration: BoxDecoration(
                      color: themeColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: themeColor.withOpacity(0.5)),
                    ),
                    child: Text(
                      category,
                      style: TextStyle(
                        color: themeColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),

                  const Spacer(),

                  /// Favorite Button
                  StreamBuilder<DocumentSnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('users')
                        .doc('demoUser') 
                        .collection('favorites')
                        .doc(quoteId)
                        .snapshots(),
                    builder: (context, snapshot) {
                      final isFavorited = snapshot.data?.exists ?? false;

                      return Container(
                        decoration: BoxDecoration(
                          color: Colors.grey.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: IconButton(
                          iconSize: 32,
                          icon: Icon(
                            isFavorited
                                ? Icons.favorite
                                : Icons.favorite_border,
                            color: isFavorited ? Colors.redAccent : Colors.grey,
                          ),
                          onPressed: () async {
                            final favRef = FirebaseFirestore.instance
                                .collection('users')
                                .doc('demoUser')
                                .collection('favorites')
                                .doc(quoteId);

                            if (isFavorited) {
                              await favRef.delete();
                            } else {
                              await favRef.set({
                                'text': quote,
                                'author': author,
                                'topic': category,
                                'timestamp': FieldValue.serverTimestamp(),
                              });
                            }
                          },
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
