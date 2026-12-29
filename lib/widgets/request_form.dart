import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../models/request_draft.dart';
import '../theme/theme.dart';
import '../utils/format.dart';
import '../utils/photo_picker.dart';
import 'app_card.dart';
import 'form_text_field.dart';
import 'option_chip.dart';
import 'photo_picker_field.dart';
import 'primary_button.dart';

/// Shows [message] in a snack bar, replacing the current one.
void showFormMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        // Above the buttons pinned at the bottom of the form.
        margin: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          140,
        ),
      ),
    );
}

/// Date picker limited to what the database accepts: today to a year ahead.
Future<DateTime?> pickServiceDate(BuildContext context, DateTime? current) {
  final now = DateTime.now();
  return showDatePicker(
    context: context,
    initialDate: current ?? now,
    firstDate: now,
    lastDate: now.add(const Duration(days: 364)),
  );
}

/// Bottom sheet to choose one of [options] (value → label).
Future<T?> pickOption<T>(
  BuildContext context,
  Map<T, String> options,
  T? current,
) {
  return showModalBottomSheet<T>(
    context: context,
    backgroundColor: AppColors.surface,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final MapEntry(key: value, value: label) in options.entries)
            ListTile(
              title: Text(label, style: AppTypography.itemTitle),
              trailing: value == current
                  ? const Icon(Icons.check, color: AppColors.textPrimary)
                  : null,
              onTap: () => Navigator.of(context).pop(value),
            ),
        ],
      ),
    ),
  );
}

Future<TimeSlot?> pickTimeSlot(BuildContext context, TimeSlot? current) =>
    pickOption(
      context,
      {for (final slot in TimeSlot.values) slot: slot.label},
      current,
    );

/// Bordered tappable field showing the picked [value], or [hintText] while
/// there is none.
class PickerField extends StatelessWidget {
  const PickerField({
    super.key,
    required this.value,
    required this.onTap,
    this.hintText = '',
    this.iconAsset,
    this.trailingIconAsset,
    this.fillColor = AppColors.surface,
  });

  final String? value;
  final String hintText;
  final VoidCallback onTap;
  final String? iconAsset;
  final String? trailingIconAsset;
  final Color fillColor;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: fillColor,
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: AppColors.border, width: 1.5),
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Row(
            children: [
              if (iconAsset != null) ...[
                SvgPicture.asset(iconAsset!, width: 18, height: 18),
                const SizedBox(width: AppSpacing.xs),
              ],
              Expanded(
                child: Text(
                  value ?? hintText,
                  style: value == null
                      ? AppTypography.pickerValue
                          .copyWith(color: AppColors.textMuted)
                      : AppTypography.pickerValue,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (trailingIconAsset != null)
                SvgPicture.asset(trailingIconAsset!, width: 14, height: 14),
            ],
          ),
        ),
      ),
    );
  }
}

/// "FECHA" and "HORARIO ESTIMADO" side by side.
class ScheduleFields extends StatelessWidget {
  const ScheduleFields({
    super.key,
    required this.date,
    required this.slot,
    required this.onDateChanged,
    required this.onSlotChanged,
  });

  final DateTime? date;
  final TimeSlot? slot;
  final ValueChanged<DateTime> onDateChanged;
  final ValueChanged<TimeSlot> onSlotChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: LabeledField(
            label: 'FECHA',
            child: PickerField(
              iconAsset: 'assets/icons/calendar_sm.svg',
              hintText: 'Elegí la fecha',
              value: date == null ? null : formatDateShort(date!),
              fillColor: AppColors.background,
              onTap: () async {
                final picked = await pickServiceDate(context, date);
                if (picked != null) onDateChanged(picked);
              },
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: LabeledField(
            label: 'HORARIO ESTIMADO',
            child: PickerField(
              iconAsset: 'assets/icons/clock.svg',
              hintText: 'Elegí el horario',
              value: slot?.label,
              fillColor: AppColors.background,
              onTap: () async {
                final picked = await pickTimeSlot(context, slot);
                if (picked != null) onSlotChanged(picked);
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// Bottom sheet to describe an object. Returns null if it's dismissed.
Future<CargoItem?> addCargoItem(BuildContext context) {
  return showModalBottomSheet<CargoItem>(
    context: context,
    backgroundColor: AppColors.surface,
    isScrollControlled: true,
    builder: (_) => const _CargoItemSheet(),
  );
}

class _CargoItemSheet extends StatefulWidget {
  const _CargoItemSheet();

  @override
  State<_CargoItemSheet> createState() => _CargoItemSheetState();
}

class _CargoItemSheetState extends State<_CargoItemSheet> {
  final _name = TextEditingController();
  var _size = CargoSize.mediano;
  var _quantity = 1;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _handleAdd() {
    final name = _name.text.trim();
    if (name.isEmpty || name.length > CargoItem.maxNameLength) {
      setState(
        () => _error = name.isEmpty
            ? 'Escribí qué objeto es.'
            : 'Usá un nombre más corto.',
      );
      return;
    }
    Navigator.of(context)
        .pop(CargoItem(name: name, size: _size, quantity: _quantity));
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Agregar objeto', style: AppTypography.groupTitle),
            const SizedBox(height: AppSpacing.md),
            FormTextField(controller: _name, hintText: 'Ej: Heladera'),
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.xxs),
              Text(
                _error!,
                style: AppTypography.helper.copyWith(color: AppColors.danger),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            OptionChipGroup<CargoSize>(
              options: {for (final size in CargoSize.values) size: size.label},
              selected: _size,
              onChanged: (size) => setState(() => _size = size),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: Text('Cantidad', style: AppTypography.itemTitle),
                ),
                IconButton(
                  tooltip: 'Quitar uno',
                  onPressed: _quantity > 1
                      ? () => setState(() => _quantity--)
                      : null,
                  icon: const Icon(Icons.remove),
                ),
                Text('$_quantity', style: AppTypography.itemTitle),
                IconButton(
                  tooltip: 'Sumar uno',
                  onPressed: _quantity < CargoItem.maxQuantity
                      ? () => setState(() => _quantity++)
                      : null,
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            PrimaryButton(label: 'Agregar', onPressed: _handleAdd),
          ],
        ),
      ),
    );
  }
}

/// Row of [count] optional photo slots. Reports the photos picked so far.
class PhotoSlots extends StatefulWidget {
  const PhotoSlots({super.key, this.count = 3, required this.onChanged});

  final int count;
  final ValueChanged<List<PickedPhoto>> onChanged;

  @override
  State<PhotoSlots> createState() => _PhotoSlotsState();
}

class _PhotoSlotsState extends State<PhotoSlots> {
  late final _photos = List<PickedPhoto?>.filled(widget.count, null);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < widget.count; i++) ...[
          if (i > 0) const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: PhotoPickerField(
              label: widget.count == 1 ? 'Foto' : 'Foto ${i + 1}',
              onChanged: (photo) {
                _photos[i] = photo;
                widget.onChanged(_photos.nonNulls.toList());
              },
            ),
          ),
        ],
      ],
    );
  }
}

/// Small previews of the photos about to be published.
class PhotoPreviews extends StatelessWidget {
  const PhotoPreviews(this.photos, {super.key});

  final List<PickedPhoto> photos;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: [
        for (final photo in photos)
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            child: Image.memory(
              photo.bytes,
              width: 64,
              height: 64,
              fit: BoxFit.cover,
            ),
          ),
      ],
    );
  }
}
