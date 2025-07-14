import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../models/recipe.dart';
import '../models/app_user.dart'; // A custom user model if needed

class RecipeService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  Stream<List<Recipe>> searchRecipes(String query) {
  if (query.isEmpty) {
    return getRecipes(); // Retourne toutes les recettes si la requête de recherche est vide
  }
  // Les requêtes Firestore sont sensibles à la casse par défaut et ne gèrent pas bien le 'contient' pour la recherche plein texte.
  // Pour une simple recherche "commence par", utilisez isGreaterThanOrEqualTo et isLessThanOrEqualTo.
  // Pour une recherche plus avancée (comme "contient" ou sur plusieurs champs), vous auriez généralement besoin
  // d'utiliser un service de recherche tiers (par exemple, Algolia, ElasticSearch) ou de récupérer tout
  // et de filtrer dans l'application (moins efficace pour de grands ensembles de données).
  return _firestore
      .collection('recipes')
      .where('title', isGreaterThanOrEqualTo: query)
      .where('title', isLessThanOrEqualTo: '$query\uf8ff') // Caractère Unicode pour "plus grand que" toute chaîne commençant par la requête
      .snapshots()
      .map((snapshot) => snapshot.docs.map((doc) => Recipe.fromFirestore(doc)).toList());
}

  // Add Recipe
  Future<void> addRecipe({
    required String title,
    required String description,
    required String cookingTime,
    required List<String> ingredients,
    required File? imageFile,
    required String authorId,
    required String authorName,
  }) async {
    try {
      String? imageUrl;
      if (imageFile != null) {
        String fileName = 'recipes/${DateTime.now().millisecondsSinceEpoch}_${imageFile.path.split('/').last}';
        UploadTask uploadTask = _storage.ref().child(fileName).putFile(imageFile);
        TaskSnapshot snapshot = await uploadTask;
        imageUrl = await snapshot.ref.getDownloadURL();
      }

      await _firestore.collection('recipes').add({
        'title': title,
        'description': description,
        'cookingTime': cookingTime,
        'ingredients': ingredients,
        'imageUrl': imageUrl,
        'authorId': authorId,
        'authorName': authorName,
        'likes': 0,
        'likedBy': [],
        'createdAt': Timestamp.now(),
      });
    } catch (e) {
      print('Error adding recipe: $e');
      rethrow;
    }
  }

  // Get all recipes
  Stream<List<Recipe>> getRecipes() {
    return _firestore.collection('recipes').orderBy('createdAt', descending: true).snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => Recipe.fromFirestore(doc)).toList();
    });
  }

  // Get recipes by author ID
  Stream<List<Recipe>> getUserRecipes(String authorId) {
    return _firestore
        .collection('recipes')
        .where('authorId', isEqualTo: authorId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => Recipe.fromFirestore(doc)).toList();
    });
  }

  // Get liked recipes by user ID
  Stream<List<Recipe>> getLikedRecipes(String userId) {
    return _firestore
        .collection('recipes')
        .where('likedBy', arrayContains: userId)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => Recipe.fromFirestore(doc)).toList();
    });
  }

  // Update Recipe
  Future<void> updateRecipe(String recipeId, Map<String, dynamic> data, {File? newImageFile, String? oldImageUrl}) async {
    try {
      String? imageUrl = data['imageUrl'];
      if (newImageFile != null) {
        // Delete old image if it exists
        if (oldImageUrl != null && oldImageUrl.isNotEmpty) {
          await _storage.refFromURL(oldImageUrl).delete();
        }
        String fileName = 'recipes/${DateTime.now().millisecondsSinceEpoch}_${newImageFile.path.split('/').last}';
        UploadTask uploadTask = _storage.ref().child(fileName).putFile(newImageFile);
        TaskSnapshot snapshot = await uploadTask;
        imageUrl = await snapshot.ref.getDownloadURL();
        data['imageUrl'] = imageUrl; // Update imageUrl in data map
      }

      await _firestore.collection('recipes').doc(recipeId).update(data);
    } catch (e) {
      print('Error updating recipe: $e');
      rethrow;
    }
  }

  // Delete Recipe
  Future<void> deleteRecipe(String recipeId, String? imageUrl) async {
    try {
      if (imageUrl != null && imageUrl.isNotEmpty) {
        await _storage.refFromURL(imageUrl).delete(); // Delete image from storage
      }
      await _firestore.collection('recipes').doc(recipeId).delete();
    } catch (e) {
      print('Error deleting recipe: $e');
      rethrow;
    }
  }

  // Like/Unlike Recipe
  Future<void> toggleLike(String recipeId, String userId) async {
    try {
      DocumentReference recipeRef = _firestore.collection('recipes').doc(recipeId);
      DocumentSnapshot doc = await recipeRef.get();

      if (doc.exists) {
        List<dynamic> likedBy = List.from(doc['likedBy'] ?? []);
        if (likedBy.contains(userId)) {
          // Unlike
          await recipeRef.update({
            'likes': FieldValue.increment(-1),
            'likedBy': FieldValue.arrayRemove([userId]),
          });
        } else {
          // Like
          await recipeRef.update({
            'likes': FieldValue.increment(1),
            'likedBy': FieldValue.arrayUnion([userId]),
          });
        }
      }
    } catch (e) {
      print('Error toggling like: $e');
      rethrow;
    }
  }

  // Search Recipes
  // Dans lib/services/recipe_service.dart
  Stream<Recipe> getRecipeStream(String recipeId) {
  return _firestore.collection('recipes').doc(recipeId).snapshots().map((doc) {
    if (!doc.exists) {
      throw Exception('Recipe not found'); // Ou gérez comme nécessaire
    }
    return Recipe.fromFirestore(doc);
  });
}
}