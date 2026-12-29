import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../models/request.dart';
import '../models/service_type.dart';
import '../routes.dart';
import '../services/perfiles_service.dart';
import '../services/solicitudes_transportista_service.dart';
import '../theme/theme.dart';
import '../widgets/widgets.dart';

/// Carrier home: available requests marketplace, implemented from the Figma
/// "transportista-solicitudes" design (file o7nkeARTqRUSPsNBaYg2nb,
/// node 2:548).
class TransportistaSolicitudesScreen extends StatefulWidget {
  const TransportistaSolicitudesScreen({super.key});

  @override
  State<TransportistaSolicitudesScreen> createState() =>
      _TransportistaSolicitudesScreenState();
}

class _TransportistaSolicitudesScreenState
    extends State<TransportistaSolicitudesScreen> {
  late Future<List<TransportRequest>> _future;
  late final Future<(String, String?)> _profile;

  /// Null = "Todas".
  ServiceType? _filter;

  /// Null = any zone.
  String? _zona;

  @override
  void initState() {
    super.initState();
    _future = SolicitudesTransportistaService.disponibles();
    _profile = PerfilesService.myNameAndPhoto();
  }

  void _retry() {
    setState(() {
      _future = SolicitudesTransportistaService.disponibles();
    });
  }

  List<TransportRequest> _applyFilters(List<TransportRequest> all) => [
    for (final request in all)
      if ((_filter == null || request.type == _filter) &&
          (_zona == null ||
              request.origenZona == _zona ||
              request.destinoZona == _zona))
        request,
  ];

  Future<void> _openZoneFilter(List<TransportRequest> all) async {
    final zonas =
        {for (final r in all) r.origenZona, for (final r in all) r.destinoZona}
            .toList()
          ..sort();
    final chosen = await showModalBottomSheet<String>(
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
              title: Text('Todas las zonas', style: AppTypography.itemTitle),
              trailing: _zona == null
                  ? const Icon(Icons.check, color: AppColors.accent)
                  : null,
              onTap: () => Navigator.of(sheetContext).pop(''),
            ),
            for (final zona in zonas)
              ListTile(
                title: Text(zona, style: AppTypography.itemTitle),
                trailing: _zona == zona
                    ? const Icon(Icons.check, color: AppColors.accent)
                    : null,
                onTap: () => Navigator.of(sheetContext).pop(zona),
              ),
          ],
        ),
      ),
    );
    if (chosen != null && mounted) {
      setState(() => _zona = chosen.isEmpty ? null : chosen);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      bottomNavigationBar: const CarrierNavBar(current: CarrierTab.solicitudes),
      body: SafeArea(
        bottom: false,
        child: FutureBuilder<List<TransportRequest>>(
          future: _future,
          builder: (context, snapshot) {
            final loading = snapshot.connectionState != ConnectionState.done;
            final all = snapshot.data ?? const <TransportRequest>[];
            final visible = _applyFilters(all);

            return ListView(
              padding: const EdgeInsets.only(
                top: AppSpacing.md,
                bottom: AppSpacing.lg,
              ),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Buscando fletes', style: AppTypography.greeting),
                            const SizedBox(height: 2),
                            FutureBuilder<(String, String?)>(
                              future: _profile,
                              builder: (context, profileSnapshot) {
                                final name = profileSnapshot.data?.$1 ?? '';
                                return Text(
                                  name.isEmpty ? 'Hola 👋' : 'Hola, $name 👋',
                                  style: AppTypography.greetingTitle,
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                      FutureBuilder<(String, String?)>(
                        future: _profile,
                        builder: (context, profileSnapshot) {
                          final (name, photoUrl) =
                              profileSnapshot.data ?? ('', null);
                          return ProfileAvatar(
                            name: name,
                            photoUrl: photoUrl,
                            size: 44,
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                  child: _LocationBanner(onTap: () => _openZoneFilter(all)),
                ),
                const SizedBox(height: AppSpacing.md),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                  child: Row(
                    children: [
                      FilterChipButton(
                        label: 'Todas',
                        selected: _filter == null,
                        onTap: () => setState(() => _filter = null),
                      ),
                      for (final type in ServiceType.values) ...[
                        const SizedBox(width: AppSpacing.xs),
                        FilterChipButton(
                          label: type.label,
                          selected: _filter == type,
                          onTap: () => setState(() => _filter = type),
                        ),
                      ],
                      const SizedBox(width: AppSpacing.xs),
                      FilterChipButton(
                        label: _zona ?? 'Zona',
                        iconAsset: 'assets/icons/sliders.svg',
                        selected: _zona != null,
                        onTap: () => _openZoneFilter(all),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sectionGap),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Solicitudes disponibles', style: AppTypography.userName),
                      if (!loading && !snapshot.hasError)
                        Text(
                          '${visible.length} activas',
                          style: AppTypography.featureLabel,
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                if (loading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (snapshot.hasError)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.lg,
                    ),
                    child: Column(
                      children: [
                        Text(
                          snapshot.error is VerSolicitudesFailure
                              ? (snapshot.error! as VerSolicitudesFailure).message
                              : 'No pudimos cargar las solicitudes.',
                          style: AppTypography.body,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        TextLinkButton(label: 'Reintentar', onPressed: _retry),
                      ],
                    ),
                  )
                else if (visible.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.lg,
                    ),
                    child: Text(
                      all.isEmpty
                          ? 'Todavía no hay solicitudes publicadas en tu zona.'
                          : 'No hay solicitudes con esos filtros.',
                      style: AppTypography.body,
                      textAlign: TextAlign.center,
                    ),
                  )
                else
                  for (final (i, request) in visible.indexed) ...[
                    if (i > 0) const SizedBox(height: AppSpacing.md),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                      ),
                      child: RequestCard(
                        request: request,
                        onOpen: () => Navigator.of(context).pushNamed(
                          AppRoutes.detalleSolicitud,
                          arguments: request.id,
                        ),
                      ),
                    ),
                  ],
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Tappable bar showing the current zone filter (or the default message).
class _LocationBanner extends StatelessWidget {
  const _LocationBanner({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: AppColors.border),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            children: [
              SvgPicture.asset(
                'assets/icons/map_pin_sm.svg',
                width: 16,
                height: 16,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Filtrar por zona',
                  style: AppTypography.pickerValue,
                ),
              ),
              SvgPicture.asset(
                'assets/icons/chevron_right.svg',
                width: 16,
                height: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Rounded filter chip: accent when selected, white with border otherwise.
class FilterChipButton extends StatelessWidget {
  const FilterChipButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.iconAsset,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final String? iconAsset;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: selected ? AppColors.accent : AppColors.surface,
          border: Border.all(
            color: selected ? AppColors.accent : AppColors.border,
            width: 1.5,
          ),
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (iconAsset != null) ...[
              SvgPicture.asset(iconAsset!, width: 14, height: 14),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: AppTypography.featureLabel.copyWith(
                color: selected
                    ? AppColors.textPrimary
                    : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
