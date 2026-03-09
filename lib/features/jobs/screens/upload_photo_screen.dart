import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../auth/providers/auth_providers.dart';
import '../models/job_event_model.dart';
import '../providers/job_providers.dart';
import '../widgets/photo_upload_button.dart';

/// Screen to upload before/after job photos via camera.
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
  String? _successMessage;

  /// Opens camera and returns the captured image file, or null if cancelled.
  Future<File?> pickImageFromCamera() async {
    final XFile? file = await _picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 85,
    );
    if (file == null) return null;
    return File(file.path);
  }

  Future<void> _uploadPhoto(String type) async {
    setState(() {
      _error = null;
      _successMessage = null;
      _uploading = true;
    });

    try {
      final File? image = await pickImageFromCamera();
      if (image == null || !mounted) {
        setState(() => _uploading = false);
        return;
      }

      await ref
          .read(jobPhotoRepositoryProvider)
          .uploadPhoto(image, widget.jobId, type);

      ref.invalidate(jobPhotosProvider(widget.jobId));
      ref.invalidate(jobDetailProvider(widget.jobId));

      final userId = ref.read(currentAuthUserProvider)?.id;
      if (userId != null) {
        try {
          final eventType = type == SupabaseConstants.photoTypeBefore
              ? JobEventType.beforePhotoUploaded
              : JobEventType.afterPhotoUploaded;
          await ref.read(jobEventRepositoryProvider).insertEvent(
                jobId: widget.jobId,
                userId: userId,
                eventType: eventType,
              );
          ref.invalidate(jobEventsProvider(widget.jobId));
        } catch (_) {
          // Event insert is non-critical
        }
      }

      if (mounted) {
        setState(() {
          _uploading = false;
          _successMessage = '$type photo uploaded successfully.';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_successMessage!),
            backgroundColor: Theme.of(context).colorScheme.primary,
          ),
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
        title: const Text('Upload Job Photo'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppTheme.pagePadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_error != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
                child: Text(
                  _error!,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onErrorContainer,
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
            if (_successMessage != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.check_circle_rounded,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _successMessage!,
                        style: TextStyle(
                          color: Theme.of(
                            context,
                          ).colorScheme.onPrimaryContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
            Text(
              'Take a photo for this job. Add a before and/or after photo.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            photosAsync.when(
              data: (photos) {
                final beforeList = photos
                    .where(
                      (p) => p.type.value == SupabaseConstants.photoTypeBefore,
                    )
                    .toList();
                final afterList = photos
                    .where(
                      (p) => p.type.value == SupabaseConstants.photoTypeAfter,
                    )
                    .toList();
                final before = beforeList.isNotEmpty ? beforeList.first : null;
                final after = afterList.isNotEmpty ? afterList.first : null;
                return Column(
                  children: [
                    PhotoUploadButton(
                      label: 'Upload BEFORE photo',
                      imageUrl: before?.imageUrl,
                      isLoading: _uploading,
                      onUpload: () =>
                          _uploadPhoto(SupabaseConstants.photoTypeBefore),
                    ),
                    const SizedBox(height: AppTheme.sectionSpacing),
                    PhotoUploadButton(
                      label: 'Upload AFTER photo',
                      imageUrl: after?.imageUrl,
                      isLoading: _uploading,
                      onUpload: () =>
                          _uploadPhoto(SupabaseConstants.photoTypeAfter),
                    ),
                  ],
                );
              },
              loading: () => Column(
                children: [
                  PhotoUploadButton(
                    label: 'Upload BEFORE photo',
                    isLoading: true,
                    onUpload: () {},
                  ),
                  const SizedBox(height: AppTheme.sectionSpacing),
                  PhotoUploadButton(
                    label: 'Upload AFTER photo',
                    isLoading: true,
                    onUpload: () {},
                  ),
                ],
              ),
              error: (_, _) => Column(
                children: [
                  PhotoUploadButton(
                    label: 'Upload BEFORE photo',
                    isLoading: _uploading,
                    onUpload: () =>
                        _uploadPhoto(SupabaseConstants.photoTypeBefore),
                  ),
                  const SizedBox(height: AppTheme.sectionSpacing),
                  PhotoUploadButton(
                    label: 'Upload AFTER photo',
                    isLoading: _uploading,
                    onUpload: () =>
                        _uploadPhoto(SupabaseConstants.photoTypeAfter),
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
