import 'package:cloud_firestore/cloud_firestore.dart';

class Category {
  final String id;
  final String name;
  final String color;

  Category({required this.id, required this.name, required this.color});

  factory Category.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return Category(
      id: doc.id,
      name: d['name'] ?? '',
      color: d['color'] ?? '#3880ff',
    );
  }
}
