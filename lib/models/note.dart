import 'package:cloud_firestore/cloud_firestore.dart';

class Note {
  const Note({
    required this.id,
    required this.userId,
    required this.title,
    required this.content,
    required this.imageUrls,
    required this.fileAttachments,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String userId;
  final String title;
  final String content;
  final List<String> imageUrls;
  final List<Map<String, String>> fileAttachments;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory Note.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};

    final images = (data['imageUrls'] as List<dynamic>? ?? <dynamic>[])
        .map((item) => item.toString())
        .toList();

    final filesRaw = data['fileAttachments'] as List<dynamic>? ?? <dynamic>[];
    final files = filesRaw
        .whereType<Map>()
        .map(
          (item) => {
            'name': (item['name'] ?? '').toString(),
            'url': (item['url'] ?? '').toString(),
          },
        )
        .toList();

    return Note(
      id: doc.id,
      userId: (data['userId'] ?? '').toString(),
      title: (data['title'] ?? '').toString(),
      content: (data['content'] ?? '').toString(),
      imageUrls: images,
      fileAttachments: files,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'title': title,
      'content': content,
      'imageUrls': imageUrls,
      'fileAttachments': fileAttachments,
      'createdAt': createdAt != null ? Timestamp.fromDate(createdAt!) : null,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}
