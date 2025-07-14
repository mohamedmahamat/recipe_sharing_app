import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb; // Nécessaire pour le web

// ... (dans votre logique RecipeService ou AddRecipeScreen) ...

Future<String?> uploadImage(XFile? imageFile) async {
  if (imageFile == null) return null;

  try {
    final storageRef = FirebaseStorage.instance.ref();
    // Créez un chemin unique pour l'image
    final String fileName = '${DateTime.now().millisecondsSinceEpoch}_${imageFile.name}';
    final imageRef = storageRef.child('recipe_images/$fileName'); // Exemple de chemin

    UploadTask uploadTask;

    if (kIsWeb) {
      // Pour le web, lire en octets
      final bytes = await imageFile.readAsBytes();
      uploadTask = imageRef.putData(bytes);
    } else {
      // Pour mobile/desktop, utiliser File
      uploadTask = imageRef.putFile(File(imageFile.path));
    }

    final snapshot = await uploadTask.whenComplete(() {}); // Attendre la fin du téléchargement
    if (snapshot.state == TaskState.success) {
      final downloadUrl = await snapshot.ref.getDownloadURL();
      print('Image téléchargée avec succès. URL de téléchargement : $downloadUrl'); // Ligne de débogage
      return downloadUrl;
    } else {
      print('Le téléchargement de l\'image a échoué avec l\'état : ${snapshot.state}'); // Ligne de débogage
      return null;
    }
  } catch (e) {
    print('Erreur lors du téléchargement de l\'image vers Firebase Storage : $e'); // Ligne de débogage
    return null;
  }
}