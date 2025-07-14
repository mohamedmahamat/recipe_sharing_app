import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/recipe_service.dart';
import '../models/recipe.dart'; // For editing existing recipes

class AddRecipeScreen extends StatefulWidget {
  final Recipe? recipeToEdit; // Optional, for editing
  const AddRecipeScreen({super.key, this.recipeToEdit});

  @override
  State<AddRecipeScreen> createState() => _AddRecipeScreenState();
}

class _AddRecipeScreenState extends State<AddRecipeScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _cookingTimeController = TextEditingController();
  final List<TextEditingController> _ingredientControllers = [];
  File? _pickedImage;
  String? _existingImageUrl; // For editing

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.recipeToEdit != null) {
      _titleController.text = widget.recipeToEdit!.title;
      _descriptionController.text = widget.recipeToEdit!.description;
      _cookingTimeController.text = widget.recipeToEdit!.cookingTime;
      _existingImageUrl = widget.recipeToEdit!.imageUrl;
      for (var ingredient in widget.recipeToEdit!.ingredients) {
        _ingredientControllers.add(TextEditingController(text: ingredient));
      }
      if (_ingredientControllers.isEmpty) {
        _ingredientControllers.add(TextEditingController()); // Add at least one empty
      }
    } else {
      _ingredientControllers.add(TextEditingController()); // Add initial empty ingredient field
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _cookingTimeController.dispose();
    for (var controller in _ingredientControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _addIngredientField() {
    setState(() {
      _ingredientControllers.add(TextEditingController());
    });
  }

  void _removeIngredientField(int index) {
    setState(() {
      _ingredientControllers[index].dispose();
      _ingredientControllers.removeAt(index);
    });
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedImageFile = await picker.pickImage(source: ImageSource.gallery, imageQuality: 50);
    setState(() {
      if (pickedImageFile != null) {
        _pickedImage = File(pickedImageFile.path);
      }
    });
  }

  Future<void> _submitRecipe() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    _formKey.currentState!.save();

    if (_pickedImage == null && _existingImageUrl == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add a photo for your recipe.')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    final recipeService = RecipeService();
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You must be logged in to add/edit recipes.')),
      );
      setState(() {
        _isLoading = false;
      });
      return;
    }

    final List<String> ingredients = _ingredientControllers
        .map((controller) => controller.text.trim())
        .where((text) => text.isNotEmpty)
        .toList();

    try {
      if (widget.recipeToEdit == null) {
        // Add new recipe
        await recipeService.addRecipe(
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          cookingTime: _cookingTimeController.text.trim(),
          ingredients: ingredients,
          imageFile: _pickedImage,
          authorId: currentUser.uid,
          authorName: currentUser.displayName ?? currentUser.email!.split('@')[0], // Use display name or part of email
        );
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Recipe added successfully!')),
        );
      } else {
        // Edit existing recipe
        Map<String, dynamic> updatedData = {
          'title': _titleController.text.trim(),
          'description': _descriptionController.text.trim(),
          'cookingTime': _cookingTimeController.text.trim(),
          'ingredients': ingredients,
          // imageUrl handled by service based on _pickedImage
        };
        await recipeService.updateRecipe(
          widget.recipeToEdit!.id,
          updatedData,
          newImageFile: _pickedImage,
          oldImageUrl: _existingImageUrl,
        );
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Recipe updated successfully!')),
        );
      }
      Navigator.pop(context); // Go back after success
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to save recipe: ${e.toString()}')),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.recipeToEdit == null ? 'Add New Recipe' : 'Edit Recipe'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(labelText: 'Recipe Title'),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a title.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(labelText: 'Description/Instructions'),
                maxLines: 5,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a description.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _cookingTimeController,
                decoration: const InputDecoration(labelText: 'Cooking Time (e.g., "60 minutes")'),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter cooking time.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              const Text('Ingredients:', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _ingredientControllers.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8.0),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _ingredientControllers[index],
                            decoration: InputDecoration(
                              labelText: 'Ingredient ${index + 1}',
                              prefixIcon: const Icon(Icons.food_bank),
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Ingredient cannot be empty.';
                              }
                              return null;
                            },
                          ),
                        ),
                        if (_ingredientControllers.length > 1)
                          IconButton(
                            icon: const Icon(Icons.remove_circle, color: Colors.red),
                            onPressed: () => _removeIngredientField(index),
                          ),
                      ],
                    ),
                  );
                },
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: _addIngredientField,
                  icon: const Icon(Icons.add, color: Colors.deepOrange),
                  label: const Text('Add Ingredient', style: TextStyle(color: Colors.deepOrange)),
                ),
              ),
              const SizedBox(height: 20),
              GestureDetector(
                onTap: _pickImage,
                child: Container(
                  height: 200,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey),
                  ),
                  child: _pickedImage != null
                      ? Image.file(_pickedImage!, fit: BoxFit.cover)
                      : (_existingImageUrl != null && _existingImageUrl!.isNotEmpty
                          ? Image.network(_existingImageUrl!, fit: BoxFit.cover)
                          : Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.camera_alt, size: 50, color: Colors.grey[600]),
                                const SizedBox(height: 8),
                                Text('Tap to add photo', style: TextStyle(color: Colors.grey[600])),
                              ],
                            )),
                ),
              ),
              const SizedBox(height: 30),
              _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _submitRecipe,
                        child: Text(widget.recipeToEdit == null ? 'Add Recipe' : 'Update Recipe'),
                      ),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}