import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/constants/supabase_constants.dart';
import '../models/job_photo_model.dart';
import '../providers/job_providers.dart';

class UploadPhotoScreen extends ConsumerStatefulWidget {
  const UploadPhotoScreen({super.key, required this.jobId});

  final String jobId;

  @override
  ConsumerState<UploadPhotoScreen> createState() => _UploadPhotoScreenState();
}

class _UploadPhotoScreenState extends ConsumerState<UploadPhotoScreen> {
  final ImagePicker _picker = ImagePicker();
  bool _uploading = false;
  String? _error;

  Future<void> _pickAndUpload(String type) async {
    setState(() {
      _error = null;
      _uploading = true;
    });
    try {
      final source = await showModalBottomSheet<ImageSource>(
        context: context,
        builder: (context) => SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt),
                title: const Text('Camera'),
                onTap: () => Navigator.pop(context, ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text('Gallery'),
                onTap: () => Navigator.pop(context, ImageSource.gallery),
              ),
            ],
          ),
        ),
      );
      if (source == null || !mounted) {
        setState(() => _uploading = false);
        return;
      }
      final XFile? file = await _picker.pickImage(source: source, imageQuality: 85);
      if (file == null || !mounted) {
        setState(() => _uploading = false);
        return;
      }
      await ref.read(jobRepositoryProvider).uploadJobPhoto(
            jobId: widget.jobId,
            filePath: file.path,
            type: type,
          );
      ref.invalidate(jobPhotosProvider(widget.jobId));
      ref.invalidate(jobDetailProvider(widget.jobId));
      if (mounted) {
        setState(() => _uploading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$type photo uploaded')),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString().replaceFirst('Exception: ', '');
          _uploading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final photosAsync = ref.watch(jobPhotosProvider(widget.jobId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Job photos'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_error != null) ...[
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
              const SizedBox(height: 16),
            ],
            _PhotoSection(
              title: 'Before',
              type: SupabaseConstants.photoTypeBefore,
              photosAsync: photosAsync,
              onUpload: () => _pickAndUpload(SupabaseConstants.photoTypeBefore),
              uploading: _uploading,
            ),
            const SizedBox(height: 24),
            _PhotoSection(
              title: 'After',
              type: SupabaseConstants.photoTypeAfter,
              photosAsync: photosAsync,
              onUpload: () => _pickAndUpload(SupabaseConstants.photoTypeAfter),
              uploading: _uploading,
            ),
          ],
        ),
      ),
    );
  }
}

class _PhotoSection extends StatelessWidget {
  const _PhotoSection({
    required this.title,
    required this.type,
    required this.photosAsync,
    required this.onUpload,
    required this.uploading,
  });

  final String title;
  final String type;
  final AsyncValue<List<JobPhotoModel>> photosAsync;
  final VoidCallback onUpload;
  final bool uploading;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$title photo',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
        const SizedBox(height: 12),
        photosAsync.when(
          data: (photos) {
            final filtered =
                photos.where((p) => p.type.value == type).toList();
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ...filtered.map((p) => _PhotoThumb(url: p.imageUrl)),
                _AddPhotoCard(
                  onTap: uploading ? null : onUpload,
                  loading: uploading,
                ),
              ],
            );
          },
          loading: () => _AddPhotoCard(onTap: null, loading: true),
          error: (_, __) => _AddPhotoCard(
            onTap: uploading ? null : onUpload,
            loading: uploading,
          ),
        ),
      ],
    );
  }
}

class _PhotoThumb extends StatelessWidget {
  const _PhotoThumb({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image.network(
        url,
        width: 100,
        height: 100,
        fit: BoxFit.cover,
      ),
    );
  }
}

class _AddPhotoCard extends StatelessWidget {
  const _AddPhotoCard({this.onTap, required this.loading});

  final VoidCallback? onTap;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 100,
        height: 100,
        decoration: BoxDecoration(
          border: Border.all(color: Theme.of(context).colorScheme.outline),
          borderRadius: BorderRadius.circular(8),
        ),
        child: loading
            ? const Center(child: CircularProgressIndicator())
            : const Center(child: Icon(Icons.add_photo_alternate, size: 32)),
      ),
    );
  }
}
