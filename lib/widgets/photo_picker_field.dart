import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:image_picker/image_picker.dart';

import '../theme/theme.dart';
import '../utils/photo_picker.dart';
import 'upload_drop_zone.dart';

/// Shared "upload a photo" slot: tapping it offers the camera or the
/// gallery, shrinks whatever comes back and shows it as the preview. Tap the
/// preview to replace it, or the corner badge to remove it.
///
/// Used by any screen that needs one photo at a time (DNI, selfie, vehicle
/// photos, a document). For several photos, drop a few of these in a row —
/// each manages its own picture independently.
class PhotoPickerField extends StatefulWidget {
  const PhotoPickerField({
    super.key,
    required this.label,
    this.onChanged,
    this.height = 128,
  });

  /// Caption shown under the camera icon while empty (e.g. "Frente").
  final String label;

  /// Called with the new photo, or null when it's removed.
  final ValueChanged<PickedPhoto?>? onChanged;

  final double height;

  @override
  State<PhotoPickerField> createState() => _PhotoPickerFieldState();
}

class _PhotoPickerFieldState extends State<PhotoPickerField> {
  PickedPhoto? _photo;
  bool _loading = false;

  Future<void> _pick() async {
    final source = await _choosePhotoSource(context);
    if (source == null) return;

    setState(() => _loading = true);
    try {
      final photo = await pickAndResizePhoto(source);
      if (!mounted || photo == null) return;
      setState(() => _photo = photo);
      widget.onChanged?.call(photo);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _remove() {
    setState(() => _photo = null);
    widget.onChanged?.call(null);
  }

  @override
  Widget build(BuildContext context) {
    final photo = _photo;
    if (photo == null) {
      return InkWell(
        onTap: _loading ? null : _pick,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: _EmptySlot(
          label: widget.label,
          height: widget.height,
          loading: _loading,
        ),
      );
    }

    return SizedBox(
      height: widget.height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          InkWell(
            onTap: _loading ? null : _pick,
            borderRadius: BorderRadius.circular(AppRadius.xl),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.xl),
              child: Image.memory(photo.bytes, fit: BoxFit.cover),
            ),
          ),
          Positioned(
            right: 6,
            top: 6,
            child: _RemoveBadge(onTap: _remove),
          ),
        ],
      ),
    );
  }
}

class _EmptySlot extends StatelessWidget {
  const _EmptySlot({
    required this.label,
    required this.height,
    required this.loading,
  });

  final String label;
  final double height;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: const DashedBorderPainter(
        color: AppColors.accent,
        radius: AppRadius.xl,
      ),
      child: Container(
        height: height,
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: AppColors.iconSurface,
                borderRadius: BorderRadius.all(Radius.circular(10)),
              ),
              child: loading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : SvgPicture.asset(
                      'assets/icons/camera.svg',
                      width: 20,
                      height: 20,
                    ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              '+ Subir',
              style: AppTypography.badgeLabel.copyWith(fontSize: 12),
            ),
            Text(
              label,
              style: AppTypography.featureLabel,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _RemoveBadge extends StatelessWidget {
  const _RemoveBadge({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Container(
        width: 24,
        height: 24,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: AppColors.scrim,
          shape: BoxShape.circle,
        ),
        child: SvgPicture.asset(
          'assets/icons/x_sm.svg',
          width: 12,
          height: 12,
          colorFilter: const ColorFilter.mode(
            AppColors.surface,
            BlendMode.srcIn,
          ),
        ),
      ),
    );
  }
}

/// Bottom sheet offering "Tomar foto" / "Elegir de la galería". Returns null
/// if the user dismisses it without choosing.
Future<ImageSource?> _choosePhotoSource(BuildContext context) {
  return showModalBottomSheet<ImageSource>(
    context: context,
    backgroundColor: AppColors.surface,
    barrierColor: AppColors.scrim,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
    ),
    builder: (sheetContext) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: SvgPicture.asset(
              'assets/icons/camera.svg',
              width: 20,
              height: 20,
            ),
            title: Text('Tomar foto', style: AppTypography.itemTitle),
            onTap: () => Navigator.of(sheetContext).pop(ImageSource.camera),
          ),
          ListTile(
            leading: SvgPicture.asset(
              'assets/icons/image.svg',
              width: 20,
              height: 20,
            ),
            title: Text(
              'Elegir de la galería',
              style: AppTypography.itemTitle,
            ),
            onTap: () => Navigator.of(sheetContext).pop(ImageSource.gallery),
          ),
        ],
      ),
    ),
  );
}
