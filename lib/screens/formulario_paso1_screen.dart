import 'package:flutter/material.dart';

import '../models/request_draft.dart';
import '../models/service_type.dart';
import '../routes.dart';
import '../theme/theme.dart';
import '../widgets/widgets.dart';

/// Step 1 of the "Mudanza" request form (origin and destination addresses),
/// implemented from the Figma "formulario-paso-1" design
/// (file o7nkeARTqRUSPsNBaYg2nb, node 2:95), reusing the tokens in
/// `lib/theme/`.
class FormularioPaso1Screen extends StatefulWidget {
  const FormularioPaso1Screen({super.key});

  @override
  State<FormularioPaso1Screen> createState() => _FormularioPaso1ScreenState();
}

class _FormularioPaso1ScreenState extends State<FormularioPaso1Screen> {
  final _origin = _AddressFields();
  final _destination = _AddressFields();

  @override
  void dispose() {
    _origin.dispose();
    _destination.dispose();
    super.dispose();
  }

  void _handleNext() {
    final origin = _origin.toAddress();
    final destination = _destination.toAddress();
    final problem = origin.problem('origen') ??
        (_origin.type == null ? 'Elegí si el origen es casa o depto.' : null) ??
        destination.problem('destino') ??
        (_destination.type == null
            ? 'Elegí si el destino es casa o depto.'
            : null);
    if (problem != null) {
      showFormMessage(context, problem);
      return;
    }
    Navigator.of(context).pushNamed(
      AppRoutes.formularioPaso2,
      arguments: RequestDraft(
        type: ServiceType.mudanza,
        origin: origin,
        destination: destination,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'Paso 1: Direcciones',
      trailing: const StepIndicator(current: 0, total: 2),
      bottom: PrimaryButton(label: 'Siguiente', onPressed: _handleNext),
      children: [
        _AddressSection(
          marker: 'A',
          title: 'Origen de la Mudanza',
          hintText: 'Ingresá dirección de origen',
          pinAsset: 'assets/icons/map_pin.svg',
          fields: _origin,
          onTypeChanged: (type) => setState(() => _origin.type = type),
        ),
        const SizedBox(height: AppSpacing.sectionGap),
        const AppDivider(),
        const SizedBox(height: AppSpacing.sectionGap),
        _AddressSection(
          marker: 'B',
          title: 'Destino de la Mudanza',
          hintText: 'Ingresá dirección de destino',
          pinAsset: 'assets/icons/map_pin_accent.svg',
          fields: _destination,
          onTypeChanged: (type) => setState(() => _destination.type = type),
        ),
      ],
    );
  }
}

/// Controllers + selected property type for one address.
class _AddressFields {
  final address = TextEditingController();
  final zone = TextEditingController();
  final floor = TextEditingController();
  final apartment = TextEditingController();
  PropertyType? type;

  RequestAddress toAddress() {
    final floorText = floor.text.trim();
    final apartmentText = apartment.text.trim();
    return RequestAddress(
      zone: zone.text.trim(),
      street: address.text.trim(),
      detail: [
        if (type != null) type!.label,
        if (type == PropertyType.departamento) ...[
          if (floorText.isNotEmpty) 'piso $floorText',
          if (apartmentText.isNotEmpty) 'depto $apartmentText',
        ],
      ].join(', '),
    );
  }

  void dispose() {
    address.dispose();
    zone.dispose();
    floor.dispose();
    apartment.dispose();
  }
}

class _AddressSection extends StatelessWidget {
  const _AddressSection({
    required this.marker,
    required this.title,
    required this.hintText,
    required this.pinAsset,
    required this.fields,
    required this.onTypeChanged,
  });

  final String marker;
  final String title;
  final String hintText;
  final String pinAsset;
  final _AddressFields fields;
  final ValueChanged<PropertyType> onTypeChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            RouteMarker(marker),
            const SizedBox(width: AppSpacing.xs),
            Text(title, style: AppTypography.groupTitle),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        FormTextField(
          controller: fields.address,
          hintText: hintText,
          leadingIconAsset: pinAsset,
          keyboardType: TextInputType.streetAddress,
        ),
        const SizedBox(height: AppSpacing.sm),
        FormTextField(
          controller: fields.zone,
          hintText: 'Barrio o localidad (ej: Palermo)',
        ),
        const SizedBox(height: AppSpacing.sm),
        OptionChipGroup<PropertyType>(
          options: {
            for (final type in PropertyType.values) type: type.label,
          },
          selected: fields.type,
          onChanged: onTypeChanged,
        ),
        if (fields.type == PropertyType.departamento) ...[
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: FormTextField(
                  label: 'Piso',
                  controller: fields.floor,
                  padding: const EdgeInsets.all(10),
                  keyboardType: TextInputType.number,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: FormTextField(
                  label: 'Depto / Of',
                  controller: fields.apartment,
                  padding: const EdgeInsets.all(10),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
