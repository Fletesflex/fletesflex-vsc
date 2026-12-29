import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../models/request_draft.dart';
import '../routes.dart';
import '../theme/theme.dart';
import '../utils/photo_picker.dart';
import '../utils/format.dart';
import '../widgets/widgets.dart';
import 'request_flow.dart';

/// Step 2 of the "Mudanza" request form (inventory, extra services and
/// date/time), implemented from the Figma "formulario-paso-2" design
/// (file o7nkeARTqRUSPsNBaYg2nb, node 2:156), reusing the tokens in
/// `lib/theme/`.
class FormularioPaso2Screen extends StatefulWidget {
  const FormularioPaso2Screen({super.key});

  @override
  State<FormularioPaso2Screen> createState() => _FormularioPaso2ScreenState();
}

class _FormularioPaso2ScreenState extends State<FormularioPaso2Screen>
    with RequestStep {
  final List<CargoItem> _items = [];
  final Set<RequestExtra> _extras = {};
  List<PickedPhoto> _photos = const [];

  DateTime _date = DateTime.now().add(const Duration(days: 7));
  TimeSlot _timeSlot = TimeSlot.manana;

  Future<void> _handleAddItem() async {
    if (_items.length >= CargoItem.maxItems) {
      showFormMessage(context, 'Llegaste al máximo de objetos.');
      return;
    }
    final item = await addCargoItem(context);
    if (item != null && mounted) setState(() => _items.add(item));
  }

  Future<void> _pickDate() async {
    final picked = await pickServiceDate(context, _date);
    if (picked != null && mounted) setState(() => _date = picked);
  }

  Future<void> _pickTimeSlot() async {
    final picked = await pickTimeSlot(context, _timeSlot);
    if (picked != null && mounted) setState(() => _timeSlot = picked);
  }

  void _handleViewSummary() {
    if (_items.isEmpty) {
      showFormMessage(context, 'Agregá al menos un objeto.');
      return;
    }
    Navigator.of(context).pushNamed(
      AppRoutes.resumenPrecio,
      arguments: draft?.copyWith(
        date: _date,
        slot: _timeSlot,
        items: List.of(_items),
        extras: Set.of(_extras),
        photos: _photos,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'Paso 2: Inventario',
      trailing: const StepIndicator(current: 1, total: 2),
      bottom: PrimaryButton(
        label: 'Ver resumen',
        onPressed: _handleViewSummary,
      ),
      children: [
        _buildInventorySection(),
        const _SectionDivider(),
        _buildServicesSection(),
        const _SectionDivider(),
        _buildDateTimeSection(),
      ],
    );
  }

  Widget _buildInventorySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Objetos a trasladar', style: AppTypography.groupTitle),
        const SizedBox(height: 10),
        for (var i = 0; i < _items.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.xs),
          _InventoryItemTile(
            item: _items[i],
            onRemove: () => setState(() => _items.removeAt(i)),
          ),
        ],
        if (_items.isNotEmpty) const SizedBox(height: 14),
        _SoftButton(
          iconAsset: 'assets/icons/plus_circle_sm.svg',
          label: 'Agregar objeto',
          onTap: _handleAddItem,
        ),
        const SizedBox(height: AppSpacing.md),
        Text('Fotos (opcional)', style: AppTypography.itemTitle),
        const SizedBox(height: AppSpacing.xs),
        PhotoSlots(onChanged: (photos) => _photos = photos),
      ],
    );
  }

  Widget _buildServicesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Servicios adicionales', style: AppTypography.groupTitle),
        const SizedBox(height: AppSpacing.sm),
        for (final (i, (extra, label)) in const [
          (
            RequestExtra.ayudantes,
            'Necesito ayudantes/peones (Carga/Descarga)',
          ),
          (RequestExtra.sogas, 'Elevación con sogas por balcón'),
          (RequestExtra.escalera, 'Subida/bajada por escalera'),
        ].indexed) ...[
          if (i > 0) const SizedBox(height: AppSpacing.sm),
          ToggleRow(
            label: label,
            value: _extras.contains(extra),
            onChanged: (on) => setState(
              () => on ? _extras.add(extra) : _extras.remove(extra),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildDateTimeSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Fecha y Horario estimado', style: AppTypography.groupTitle),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: PickerField(
                iconAsset: 'assets/icons/calendar.svg',
                value: formatDateShort(_date),
                onTap: _pickDate,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: PickerField(
                iconAsset: 'assets/icons/clock.svg',
                value: _timeSlot.label,
                onTap: _pickTimeSlot,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SectionDivider extends StatelessWidget {
  const _SectionDivider();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: AppSpacing.sectionGap),
      child: AppDivider(),
    );
  }
}

class _InventoryItemTile extends StatelessWidget {
  const _InventoryItemTile({required this.item, required this.onRemove});

  final CargoItem item;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Row(
        children: [
          SvgPicture.asset('assets/icons/box.svg', width: 20, height: 20),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.name, style: AppTypography.itemTitle),
                const SizedBox(height: AppSpacing.badgeVertical),
                Text(
                  '${item.size.label} · Cantidad: ${item.quantity}',
                  style: AppTypography.itemSubtitle,
                ),
              ],
            ),
          ),
          InkResponse(
            onTap: onRemove,
            radius: 20,
            child: SvgPicture.asset(
              'assets/icons/trash.svg',
              width: 20,
              height: 20,
            ),
          ),
        ],
      ),
    );
  }
}

/// Soft-yellow compact button with a leading icon.
class _SoftButton extends StatelessWidget {
  const _SoftButton({
    required this.iconAsset,
    required this.label,
    required this.onTap,
  });

  final String iconAsset;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.iconSurface,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SvgPicture.asset(iconAsset, width: 16, height: 16),
              const SizedBox(width: 6),
              Text(
                label,
                style: AppTypography.smallAction.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
