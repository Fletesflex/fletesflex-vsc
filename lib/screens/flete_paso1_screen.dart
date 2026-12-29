import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../models/request_draft.dart';
import '../models/service_type.dart';
import '../routes.dart';
import '../theme/theme.dart';
import '../widgets/widgets.dart';

/// Step 1 of the "Flete" request form (pickup/delivery addresses and
/// schedule), implemented from the Figma "flete-paso-1-direcciones" design
/// (file neRKyJz313WM7CEdoZdgGl, node 37:4), reusing the tokens in
/// `lib/theme/`.
class FletePaso1Screen extends StatefulWidget {
  const FletePaso1Screen({super.key});

  @override
  State<FletePaso1Screen> createState() => _FletePaso1ScreenState();
}

class _FletePaso1ScreenState extends State<FletePaso1Screen> {
  final _originAddress = TextEditingController();
  final _originFloor = TextEditingController();
  final _destinationAddress = TextEditingController();
  final _destinationFloor = TextEditingController();
  final _originZone = TextEditingController();
  final _destinationZone = TextEditingController();
  PropertyType? _originType;
  PropertyType? _destinationType;
  DateTime? _date;
  TimeSlot? _slot;

  @override
  void dispose() {
    _originAddress.dispose();
    _originFloor.dispose();
    _destinationAddress.dispose();
    _destinationFloor.dispose();
    _originZone.dispose();
    _destinationZone.dispose();
    super.dispose();
  }

  Future<PropertyType?> _pickType(PropertyType? current) => pickOption(
        context,
        {for (final type in PropertyType.values) type: type.label},
        current,
      );

  Future<void> _handleOriginTypeTap() async {
    final type = await _pickType(_originType);
    if (type != null && mounted) setState(() => _originType = type);
  }

  Future<void> _handleDestinationTypeTap() async {
    final type = await _pickType(_destinationType);
    if (type != null && mounted) setState(() => _destinationType = type);
  }

  RequestAddress _address(
    TextEditingController street,
    TextEditingController zone,
    TextEditingController floor,
    PropertyType? type,
  ) =>
      RequestAddress(
        zone: zone.text.trim(),
        street: street.text.trim(),
        detail: [
          if (type != null) type.label,
          if (floor.text.trim().isNotEmpty) floor.text.trim(),
        ].join(', '),
      );

  void _handleNext() {
    final origin =
        _address(_originAddress, _originZone, _originFloor, _originType);
    final destination = _address(
      _destinationAddress,
      _destinationZone,
      _destinationFloor,
      _destinationType,
    );
    final problem = origin.problem('retiro') ??
        (_originType == null ? 'Elegí el tipo de domicilio de retiro.' : null) ??
        destination.problem('entrega') ??
        (_destinationType == null
            ? 'Elegí el tipo de domicilio de entrega.'
            : null) ??
        (_date == null || _slot == null ? 'Elegí la fecha y el horario.' : null);
    if (problem != null) {
      showFormMessage(context, problem);
      return;
    }
    Navigator.of(context).pushNamed(
      AppRoutes.fletePaso2,
      arguments: RequestDraft(
        type: ServiceType.flete,
        origin: origin,
        destination: destination,
        date: _date,
        slot: _slot,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'Nuevo flete',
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
        FormSectionCard(
          icon: SvgPicture.asset(
            'assets/icons/icon_bg_pin.svg',
            width: 28,
            height: 28,
          ),
          title: 'Origen',
          children: [
            LabeledField(
              label: 'DIRECCIÓN DE RETIRO',
              child: FormTextField(
                controller: _originAddress,
                hintText: 'Ingresá la dirección de retiro',
                leadingIconAsset: 'assets/icons/map_pin.svg',
                fillColor: AppColors.background,
                keyboardType: TextInputType.streetAddress,
              ),
            ),
            LabeledField(
              label: 'BARRIO O LOCALIDAD',
              child: FormTextField(
                controller: _originZone,
                hintText: 'Ej: Palermo',
                fillColor: AppColors.background,
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: LabeledField(
                    label: 'TIPO DE DOMICILIO',
                    child: PickerField(
                      hintText: 'Casa / Depto',
                      value: _originType?.label,
                      fillColor: AppColors.background,
                      trailingIconAsset: 'assets/icons/chevron_down.svg',
                      onTap: _handleOriginTypeTap,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: LabeledField(
                    label: 'PISO / DEPTO',
                    child: FormTextField(
                      controller: _originFloor,
                      hintText: 'Ej: 4to B',
                      fillColor: AppColors.background,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sectionGap),
        FormSectionCard(
          icon: SvgPicture.asset(
            'assets/icons/icon_bg_pin.svg',
            width: 28,
            height: 28,
          ),
          title: 'Destino',
          children: [
            LabeledField(
              label: 'DIRECCIÓN DE ENTREGA',
              child: FormTextField(
                controller: _destinationAddress,
                hintText: 'Ingresá la dirección de entrega',
                leadingIconAsset: 'assets/icons/map_pin.svg',
                fillColor: AppColors.background,
                keyboardType: TextInputType.streetAddress,
              ),
            ),
            LabeledField(
              label: 'BARRIO O LOCALIDAD',
              child: FormTextField(
                controller: _destinationZone,
                hintText: 'Ej: Palermo',
                fillColor: AppColors.background,
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: LabeledField(
                    label: 'TIPO DE DOMICILIO',
                    child: PickerField(
                      hintText: 'Casa / Depto',
                      value: _destinationType?.label,
                      fillColor: AppColors.background,
                      trailingIconAsset: 'assets/icons/chevron_down.svg',
                      onTap: _handleDestinationTypeTap,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: LabeledField(
                    label: 'PISO / DEPTO',
                    child: FormTextField(
                      controller: _destinationFloor,
                      hintText: 'Ej: PB',
                      fillColor: AppColors.background,
                    ),
                  ),
                ),
              ],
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
