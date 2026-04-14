import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/category.dart';

class CategoryService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Stream<List<Category>> getCategories(String userId) {
    return _db
        .collection('users')
        .doc(userId)
        .collection('categories')
        .snapshots()
        .map((snap) => snap.docs.map((d) => Category.fromFirestore(d)).toList());
  }

  Future<void> addCategory(String userId, String name, String color) async {
    await _db
        .collection('users')
        .doc(userId)
        .collection('categories')
        .add({'name': name, 'color': color});
  }

  Future<void> updateCategory(String userId, String categoryId, Map<String, dynamic> changes) async {
    await _db
        .collection('users')
        .doc(userId)
        .collection('categories')
        .doc(categoryId)
        .update(changes);
  }

  Future<void> deleteCategory(String userId, String categoryId) async {
    await _db
        .collection('users')
        .doc(userId)
        .collection('categories')
        .doc(categoryId)
        .delete();
  }
}
