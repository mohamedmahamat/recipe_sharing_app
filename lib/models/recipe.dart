import 'package:cloud_firestore/cloud_firestore.dart';

class Recipe {
  final String id;
  final String title;
  final String description;
  final String cookingTime;
  final List<String> ingredients;
  final String? imageUrl;
  final String authorId;
  final String authorName;
  final int likes;
  final List<String> likedBy; // Store user UIDs
  final Timestamp createdAt;

  Recipe({
    required this.id,
    required this.title,
    required this.description,
    required this.cookingTime,
    required this.ingredients,
    this.imageUrl,
    required this.authorId,
    required this.authorName,
    required this.likes,
    required this.likedBy,
    required this.createdAt,
  });

  factory Recipe.fromFirestore(DocumentSnapshot doc) {
    Map data = doc.data() as Map<String, dynamic>;
    return Recipe(
      id: doc.id,
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      cookingTime: data['cookingTime'] ?? '',
      ingredients: List<String>.from(data['ingredients'] ?? []),
      imageUrl: data['imageUrl'],
      authorId: data['authorId'] ?? '',
      authorName: data['authorName'] ?? '',
      likes: data['likes'] ?? 0,
      likedBy: List<String>.from(data['likedBy'] ?? []),
      createdAt: data['createdAt'] ?? Timestamp.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      'description': description,
      'cookingTime': cookingTime,
      'ingredients': ingredients,
      'imageUrl': imageUrl,
      'authorId': authorId,
      'authorName': authorName,
      'likes': likes,
      'likedBy': likedBy,
      'createdAt': createdAt,
    };
  }
}