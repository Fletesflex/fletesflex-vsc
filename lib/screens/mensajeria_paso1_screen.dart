import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../models/request_draft.dart';
import '../models/service_type.dart';
import '../routes.dart';
import '../theme/theme.dart';
import '../widgets/widgets.dart';

/// When the delivery should happen.
enum _DeliveryTiming { now, scheduled }

/// Step 1 of the "Mensajería" request form (pickup/delivery addresses and
/// timing), implemented from the Figma "mensajeria-paso-1-direcciones"
/// design (file neRKyJz313WM7CEdoZdgGl, node 42:4), reusing the tokens in
/// `lib/theme/`.
class MensajeriaPaso1Screen extends StatefulWidget {
  const MensajeriaPaso1Screen({super.key});

  @override
  State<MensajeriaPaso1Screen> createState() => _MensajeriaPaso1ScreenState();
}

class _MensajeriaPaso1ScreenState extends State<MensajeriaPaso1Screen> {
  final _pickupAddress = TextEditingController();
  final _pickupReference = TextEditingController();
  final _deliveryAddress = TextEditingController();
  final _deliveryReference = TextEditingController();
  final _pickupZone = TextEditingController();
  final _deliveryZone = TextEditingController();
  var _timing = _DeliveryTiming.now;
  DateTime? _date;
  TimeSlot? _slot;

  @override
  void dispose() {
    _pickupAddress.dispose();
    _pickupReference.dispose();
    _deliveryAddress.dispose();
    _deliveryReference.dispose();
    _pickupZone.dispose();
    _deliveryZone.dispose();
    super.dispose();
  }

  void _handleNext() {
    final pickup = RequestAddress(
      zone: _pickupZone.text.trim(),
      street: _pickupAddress.text.trim(),
      detail: _pickupReference.text.trim(),
    );
    final delivery = RequestAddress(
      zone: _deliveryZone.text.trim(),
      street: _deliveryAddress.text.trim(),
      detail: _deliveryReference.text.trim(),
    );
    final scheduled = _timing == _DeliveryTiming.scheduled;
    final problem = pickup.problem('retiro') ??
        delivery.problem('entrega') ??
        (scheduled && (_date == null || _slot == null)
            ? 'Elegí la fecha y el horario.'
            : null);
    if (problem != null) {
      showFormMessage(context, problem);
      return;
    }
    Navigator.of(context).pushNamed(
      AppRoutes.mensajeriaPaso2,
      arguments: RequestDraft(
        type: ServiceType.mensajeria,
        origin: pickup,
        destination: delivery,
        date: scheduled ? _date : null,
        slot: scheduled ? _slot : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'Nueva mensajería',
      topBarStyle: TopBarStyle.centered,
      children: [
        const StepIndicator(
          current: 0,
          total: 3,
          style: StepIndicatorStyle.bars,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text('Paso 1: Direcciones', style: AppTypography.textAction),
        const SizedBox(height: AppSpacing.sectionGap),
        Text('¿A dónde llevamos tu envío?', style: AppTypography.headline),
        const SizedBox(height: AppSpacing.sectionGap),
        FormSectionCard(
          icon: SvgPicture.asset(
            'assets/icons/icon_bg_pin.svg',
            width: 28,
            height: 28,
          ),
          title: 'Dirección de retiro',
          children: [
            LabeledField(
              label: 'DIRECCIÓN',
              child: FormTextField(
                controller: _pickupAddress,
                hintText: 'Ej: Av. Córdoba 1234',
                leadingIconAsset: 'assets/icons/map_pin.svg',
                fillColor: AppColors.background,
                keyboardType: TextInputType.streetAddress,
              ),
            ),
            LabeledField(
              label: 'BARRIO O LOCALIDAD',
              child: FormTextField(
                controller: _pickupZone,
                hintText: 'Ej: Palermo',
                fillColor: AppColors.background,
              ),
            ),
            LabeledField(
              label: 'REFERENCIA (OPCIONAL)',
              child: FormTextField(
                controller: _pickupReference,
                hintText: 'Ej: Depto 4B, timbre 2',
                fillColor: AppColors.background,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sectionGap),
        FormSectionCard(
          icon: Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.iconSurface,
              shape: BoxShape.circle,
            ),
            child: SvgPicture.asset(
              'assets/icons/flag_triangle_right.svg',
              width: 14,
              height: 14,
            ),
          ),
          title: 'Dirección de entrega',
          children: [
            LabeledField(
              label: 'DIRECCIÓN',
              child: FormTextField(
                controller: _deliveryAddress,
                hintText: 'Ej: Av. Libertador 5678',
                leadingIconAsset: 'assets/icons/flag_triangle_right.svg',
                fillColor: AppColors.background,
                keyboardType: TextInputType.streetAddress,
              ),
            ),
            LabeledField(
              label: 'BARRIO O LOCALIDAD',
              child: FormTextField(
                controller: _deliveryZone,
                hintText: 'Ej: Palermo',
                fillColor: AppColors.background,
              ),
            ),
            LabeledField(
              label: 'REFERENCIA (OPCIONAL)',
              child: FormTextField(
                controller: _deliveryReference,
                hintText: 'Ej: Portería, preguntar por Ana',
                fillColor: AppColors.background,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sectionGap),
        FormSectionCard(
          icon: SvgPicture.asset(
            'assets/icons/icon_bg_calendar.svg',
            width: 28,
            height: 28,
          ),
          title: 'Fecha y horario',
          children: [
            Row(
              children: [
                Expanded(
                  child: _TimingChip(
                    iconAsset: 'assets/icons/bolt.svg',
                    label: 'Lo antes posible',
                    selected: _timing == _DeliveryTiming.now,
                    onTap: () => setState(() => _timing = _DeliveryTiming.now),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _TimingChip(
                    iconAsset: 'assets/icons/calendar_xs.svg',
                    label: 'Programar',
                    selected: _timing == _DeliveryTiming.scheduled,
                    onTap: () =>
                        setState(() => _timing = _DeliveryTiming.scheduled),
                  ),
                ),
              ],
            ),
            if (_timing == _DeliveryTiming.scheduled)
              ScheduleFields(
                date: _date,
                slot: _slot,
                onDateChanged: (date) => setState(() => _date = date),
                onSlotChanged: (slot) => setState(() => _slot = slot),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sectionGap),
        PillButton(label: 'Siguiente', onPressed: _handleNext),
      ],
    );
  }
}

/// Equal-width timing option with a leading icon (e.g. "Lo antes posible" /
/// "Programar"); the selected one is solid accent, the rest white-bordered.
class _TimingChip extends StatelessWidget {
  const _TimingChip({
    required this.iconAsset,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String iconAsset;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: selected ? AppColors.accent : AppColors.surface,
          border: selected
              ? null
              : Border.all(color: AppColors.border, width: 1.5),
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            SvgPicture.asset(iconAsset, width: 16, height: 16),
            const SizedBox(width: AppSpacing.xs),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: selected
                    ? AppTypography.chipSelected
                    : AppTypography.chip,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
