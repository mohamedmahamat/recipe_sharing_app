import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

// ... dans votre widget (par exemple, Add Recipe screen) ...

XFile? _pickedImage; // Le fichier image sélectionné

// Dummy _pickImage function for error-free code. Replace with your actual implementation.
Future<void> _pickImage() async {
  // TODO: Implement image picking logic
}

// ...
Widget _buildImagePreview() {
  if (_pickedImage == null) {
    // Placeholder UI for "Tap to add photo"
    return GestureDetector(
      onTap: _pickImage,
      child: Container(
        height: 200,
        width: double.infinity,
        color: Colors.grey[300],
        child: const Center(
          child: Text('Tap to add photo'),
        ),
      ),
    );
  } else {
    return GestureDetector(
      onTap: _pickImage, // Permet de re-sélectionner l'image
      child: kIsWeb // Vérifie si l'application s'exécute sur le web
          ? FutureBuilder<Uint8List>(
              future: _pickedImage!.readAsBytes(), // Lire l'image en octets pour le web
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.done && snapshot.hasData) {
                  return Image.memory(
                    snapshot.data!,
                    fit: BoxFit.cover,
                    height: 200,
                    width: double.infinity,
                  );
                }
                return const CircularProgressIndicator(); // Afficher un indicateur de chargement
              },
            )
          : Image.file(
              File(_pickedImage!.path), // Utiliser Image.file pour les plateformes non-web
              fit: BoxFit.cover,
              height: 200,
              width: double.infinity,
            ),
    );
  }
}