import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

import '../models/note.dart';

class NoteService {
  NoteService._();

  static final NoteService instance = NoteService._();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  CollectionReference<Map<String, dynamic>> get _notesRef =>
      _firestore.collection('notes');

  Stream<List<Note>> streamNotes(String userId) {
    return _notesRef
        .where('userId', isEqualTo: userId)
        .orderBy('updatedAt', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map(Note.fromFirestore).toList();
        });
  }

  Future<String> saveNote({
    required String userId,
    String? noteId,
    required String title,
    required String content,
    required List<String> imageUrls,
    required List<Map<String, String>> fileAttachments,
  }) async {
    if (noteId == null) {
      final doc = _notesRef.doc();
      await doc.set({
        'userId': userId,
        'title': title,
        'content': content,
        'imageUrls': imageUrls,
        'fileAttachments': fileAttachments,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return doc.id;
    }

    await _notesRef.doc(noteId).update({
      'title': title,
      'content': content,
      'imageUrls': imageUrls,
      'fileAttachments': fileAttachments,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    return noteId;
  }

  Future<void> deleteNote(String noteId) async {
    await _notesRef.doc(noteId).delete();
  }

  Future<String> uploadImage({
    required String userId,
    required String noteId,
    required XFile image,
  }) async {
    final file = File(image.path);
    final extension = image.path.split('.').last;
    final ref = _storage.ref(
      'users/$userId/notes/$noteId/images/${DateTime.now().millisecondsSinceEpoch}.$extension',
    );

    await ref.putFile(file);
    return ref.getDownloadURL();
  }

  Future<Map<String, String>?> uploadFile({
    required String userId,
    required String noteId,
    required PlatformFile file,
  }) async {
    if (file.path == null || file.path!.isEmpty) {
      return null;
    }

    final localFile = File(file.path!);
    final fileName = file.name;
    final ref = _storage.ref(
      'users/$userId/notes/$noteId/files/${DateTime.now().millisecondsSinceEpoch}_$fileName',
    );

    await ref.putFile(localFile);
    final url = await ref.getDownloadURL();
    return {'name': fileName, 'url': url};
  }
}
