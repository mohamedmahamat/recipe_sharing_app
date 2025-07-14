import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/recipe.dart';
import '../services/recipe_service.dart';
import 'add_recipe_screen.dart'; // For editing

class RecipeDetailScreen extends StatelessWidget {
  final Recipe recipe;
  const RecipeDetailScreen({super.key, required this.recipe});

  @override
  Widget build(BuildContext context) {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    final isAuthor = currentUserId == recipe.authorId;

    return Scaffold(
      appBar: AppBar(
        title: Text(recipe.title),
        actions: [
          if (isAuthor)
            IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => AddRecipeScreen(recipeToEdit: recipe),
                  ),
                );
              },
            ),
          if (isAuthor)
            IconButton(
              icon: const Icon(Icons.delete),
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Delete Recipe?'),
                    content: const Text('Are you sure you want to delete this recipe?'),
                    actions: <Widget>[
                      TextButton(
                        child: const Text('No'),
                        onPressed: () {
                          Navigator.of(ctx).pop(false);
                        },
                      ),
                      TextButton(
                        child: const Text('Yes'),
                        onPressed: () async {
                          Navigator.of(ctx).pop(true);
                          try {
                            await RecipeService().deleteRecipe(recipe.id, recipe.imageUrl);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Recipe deleted successfully!')),
                            );
                            Navigator.of(context).pop(); // Go back after deletion
                          } catch (e) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Failed to delete recipe: $e')),
                            );
                          }
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            if (recipe.imageUrl != null && recipe.imageUrl!.isNotEmpty)
              Container(
                height: 250,
                width: double.infinity,
                child: CachedNetworkImage(
                  imageUrl: recipe.imageUrl!,
                  fit: BoxFit.cover,
                  placeholder: (context, url) => const Center(child: CircularProgressIndicator()),
                  errorWidget: (context, url, error) => const Icon(Icons.error),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    recipe.title,
                    style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.deepOrange),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'By: ${recipe.authorName}',
                    style: TextStyle(fontSize: 16, color: Colors.grey[700]),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Cooking Time: ${recipe.cookingTime}',
                    style: TextStyle(fontSize: 16, fontStyle: FontStyle.italic, color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      StreamBuilder<Recipe>( // Stream to update like count in real-time
                        stream: RecipeService().getRecipeStream(recipe.id), // Utilisez la nouvelle méthode publique
                        builder: (context, snapshot) {
                          if (snapshot.connectionState == ConnectionState.active && snapshot.hasData) {
                            final updatedRecipe = snapshot.data!;
                            return Row(
                              children: [
                                IconButton(
                                  icon: Icon(
                                    updatedRecipe.likedBy.contains(currentUserId) ? Icons.favorite : Icons.favorite_border,
                                    color: updatedRecipe.likedBy.contains(currentUserId) ? Colors.red : Colors.grey,
                                  ),
                                  onPressed: () async {
                                    if (currentUserId != null) {
                                      await RecipeService().toggleLike(recipe.id, currentUserId);
                                    } else {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(content: Text('Please log in to like recipes.')),
                                      );
                                    }
                                  },
                                ),
                                Text('${updatedRecipe.likes} Likes', style: const TextStyle(fontSize: 16)),
                              ],
                            );
                          }
                          return Row(
                            children: [
                              IconButton(
                                icon: Icon(
                                  recipe.likedBy.contains(currentUserId) ? Icons.favorite : Icons.favorite_border,
                                  color: recipe.likedBy.contains(currentUserId) ? Colors.red : Colors.grey,
                                ),
                                onPressed: () {}, // Disabled while loading
                              ),
                              Text('${recipe.likes} Likes', style: const TextStyle(fontSize: 16)),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                  const Divider(height: 30),
                  const Text(
                    'Ingredients:',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: recipe.ingredients.map((ingredient) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4.0),
                      child: Text('• $ingredient', style: const TextStyle(fontSize: 16)),
                    )).toList(),
                  ),
                  const Divider(height: 30),
                  const Text(
                    'Instructions:',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    recipe.description,
                    style: const TextStyle(fontSize: 16, height: 1.5),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}