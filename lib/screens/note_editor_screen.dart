import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/note.dart';
import '../services/note_service.dart';

class NoteEditorScreen extends StatefulWidget {
  const NoteEditorScreen({super.key, required this.userId, this.note});

  final String userId;
  final Note? note;

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  final _imagePicker = ImagePicker();

  bool _saving = false;
  final List<XFile> _newImages = [];
  final List<PlatformFile> _newFiles = [];
  final List<String> _existingImageUrls = [];
  final List<Map<String, String>> _existingFileAttachments = [];

  @override
  void initState() {
    super.initState();
    final note = widget.note;
    if (note != null) {
      _titleController.text = note.title;
      _contentController.text = note.content;
      _existingImageUrls.addAll(note.imageUrls);
      _existingFileAttachments.addAll(note.fileAttachments);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    final images = await _imagePicker.pickMultiImage();
    if (images.isEmpty) {
      return;
    }

    setState(() {
      _newImages.addAll(images);
    });
  }

  Future<void> _pickFiles() async {
    final result = await FilePicker.platform.pickFiles(allowMultiple: true);
    if (result == null || result.files.isEmpty) {
      return;
    }

    setState(() {
      _newFiles.addAll(result.files);
    });
  }

  Future<void> _save() async {
    if (_saving) {
      return;
    }

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() {
      _saving = true;
    });

    try {
      final title = _titleController.text.trim();
      final content = _contentController.text.trim();

      final noteId = await NoteService.instance.saveNote(
        userId: widget.userId,
        noteId: widget.note?.id,
        title: title,
        content: content,
        imageUrls: _existingImageUrls,
        fileAttachments: _existingFileAttachments,
      );

      final uploadedImages = <String>[];
      for (final image in _newImages) {
        final url = await NoteService.instance.uploadImage(
          userId: widget.userId,
          noteId: noteId,
          image: image,
        );
        uploadedImages.add(url);
      }

      final uploadedFiles = <Map<String, String>>[];
      for (final file in _newFiles) {
        final item = await NoteService.instance.uploadFile(
          userId: widget.userId,
          noteId: noteId,
          file: file,
        );
        if (item != null) {
          uploadedFiles.add(item);
        }
      }

      if (uploadedImages.isNotEmpty || uploadedFiles.isNotEmpty) {
        await NoteService.instance.saveNote(
          userId: widget.userId,
          noteId: noteId,
          title: title,
          content: content,
          imageUrls: [..._existingImageUrls, ...uploadedImages],
          fileAttachments: [..._existingFileAttachments, ...uploadedFiles],
        );
      }

      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Lưu ghi chú thất bại: $error')));
      }
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.note == null ? 'Thêm ghi chú' : 'Sửa ghi chú'),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Lưu'),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Tiêu đề',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if ((value ?? '').trim().isEmpty) {
                  return 'Vui lòng nhập tiêu đề';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _contentController,
              maxLines: 8,
              decoration: const InputDecoration(
                labelText: 'Nội dung',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: _saving ? null : _pickImages,
                  icon: const Icon(Icons.image),
                  label: const Text('Thêm ảnh'),
                ),
                OutlinedButton.icon(
                  onPressed: _saving ? null : _pickFiles,
                  icon: const Icon(Icons.attach_file),
                  label: const Text('Thêm file'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'Ảnh hiện có (${_existingImageUrls.length})',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            if (_existingImageUrls.isEmpty)
              const Text('Chưa có ảnh.')
            else
              ..._existingImageUrls.asMap().entries.map((entry) {
                final index = entry.key;
                final url = entry.value;
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.image_outlined),
                  title: Text(
                    url,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: IconButton(
                    onPressed: _saving
                        ? null
                        : () => setState(
                            () => _existingImageUrls.removeAt(index),
                          ),
                    icon: const Icon(Icons.delete_outline),
                  ),
                );
              }),
            const Divider(height: 24),
            Text(
              'File hiện có (${_existingFileAttachments.length})',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            if (_existingFileAttachments.isEmpty)
              const Text('Chưa có file.')
            else
              ..._existingFileAttachments.asMap().entries.map((entry) {
                final index = entry.key;
                final item = entry.value;
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.insert_drive_file_outlined),
                  title: Text(item['name'] ?? 'File'),
                  subtitle: Text(
                    item['url'] ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: IconButton(
                    onPressed: _saving
                        ? null
                        : () => setState(
                            () => _existingFileAttachments.removeAt(index),
                          ),
                    icon: const Icon(Icons.delete_outline),
                  ),
                );
              }),
            const Divider(height: 24),
            Text(
              'Ảnh mới sẽ upload (${_newImages.length})',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (_newImages.isEmpty)
              const Text('Chưa chọn ảnh mới.')
            else
              ..._newImages.asMap().entries.map((entry) {
                final index = entry.key;
                final image = entry.value;
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.image),
                  title: Text(image.name),
                  trailing: IconButton(
                    onPressed: _saving
                        ? null
                        : () => setState(() => _newImages.removeAt(index)),
                    icon: const Icon(Icons.close),
                  ),
                );
              }),
            const SizedBox(height: 12),
            Text(
              'File mới sẽ upload (${_newFiles.length})',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (_newFiles.isEmpty)
              const Text('Chưa chọn file mới.')
            else
              ..._newFiles.asMap().entries.map((entry) {
                final index = entry.key;
                final file = entry.value;
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.insert_drive_file),
                  title: Text(file.name),
                  subtitle: Text('${file.size} bytes'),
                  trailing: IconButton(
                    onPressed: _saving
                        ? null
                        : () => setState(() => _newFiles.removeAt(index)),
                    icon: const Icon(Icons.close),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
