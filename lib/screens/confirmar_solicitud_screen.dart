import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../models/request.dart';
import '../routes.dart';
import '../services/mis_ofertas_service.dart';
import '../services/solicitudes_transportista_service.dart';
import '../theme/theme.dart';
import '../utils/format.dart';
import '../widgets/widgets.dart';

/// Carrier-side: send a fixed-price offer after confirming requirements,
/// implemented from the Figma "confirmar-solicitud-precio-fijo" design
/// (file o7nkeARTqRUSPsNBaYg2nb, node 25:5). Receives the request's id as
/// the route argument.
class ConfirmarSolicitudScreen extends StatefulWidget {
  const ConfirmarSolicitudScreen({super.key});

  @override
  State<ConfirmarSolicitudScreen> createState() =>
      _ConfirmarSolicitudScreenState();
}

class _ConfirmarSolicitudScreenState extends State<ConfirmarSolicitudScreen> {
  static const _slots = ['08:00', '08:30', '09:00', '09:30'];
  static const _requirementLabels = {
    'ayudantes': 'Confirmo que cuento con ayudantes para este servicio',
    'escalera': 'Dispongo de escalera o rampa para subida y bajada',
    'sogas': 'Cuento con sogas para asegurar la carga',
  };

  String? _id;
  late Future<TransportRequest?> _future;
  Map<String, bool> _requirements = const {};
  String _slot = _slots[1];
  bool _sending = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_id != null) return;
    final arg = ModalRoute.of(context)?.settings.arguments;
    if (arg is! String) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.of(context)
              .pushReplacementNamed(AppRoutes.transportistaSolicitudes);
        }
      });
      return;
    }
    _id = arg;
    _future = _load(arg);
  }

  Future<TransportRequest?> _load(String id) async {
    final request = await SolicitudesTransportistaService.obtener(id);
    if (request != null) {
      _requirements = {
        for (final codigo in request.necesidades) ?_requirementLabels[codigo]: false,
      };
      if (_requirements.isEmpty) {
        _requirements = {'Confirmo que puedo cumplir con este servicio': false};
      }
    }
    return request;
  }

  void _retry() => setState(() {
        _future = _load(_id!);
      });

  bool get _allChecked =>
      _requirements.isNotEmpty && _requirements.values.every((v) => v);

  Future<void> _handleTake(TransportRequest request) async {
    setState(() => _sending = true);
    try {
      final ofertaId = await MisOfertasService.enviar(
        request.id,
        llegada: '$_slot:00',
      );
      if (!mounted) return;
      await Navigator.of(context).pushNamed(
        AppRoutes.confirmacionOfertaEnviada,
        arguments: ofertaId,
      );
    } on MisOfertasFailure catch (failure) {
      if (!mounted) return;
      showFormMessage(context, failure.message);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<TransportRequest?>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const AppPage(
            title: 'Confirmar solicitud',
            topBarStyle: TopBarStyle.centered,
            children: [
              SizedBox(
                height: 200,
                child: Center(child: CircularProgressIndicator()),
              ),
            ],
          );
        }
        if (snapshot.hasError) {
          return AppPage(
            title: 'Confirmar solicitud',
            topBarStyle: TopBarStyle.centered,
            children: [
              const SizedBox(height: 60),
              const Center(
                child: Text('No pudimos cargar esta solicitud.'),
              ),
              const SizedBox(height: AppSpacing.sm),
              Center(
                child: TextLinkButton(label: 'Reintentar', onPressed: _retry),
              ),
            ],
          );
        }
        final request = snapshot.data;
        if (request == null) {
          return const AppPage(
            title: 'Confirmar solicitud',
            topBarStyle: TopBarStyle.centered,
            children: [
              SizedBox(height: 60),
              Center(child: Text('Esta solicitud ya no está disponible.')),
            ],
          );
        }
        return _ConfirmarSolicitud(
          request: request,
          requirements: _requirements,
          onRequirementChanged: (k, v) =>
              setState(() => _requirements = {..._requirements, k: v}),
          slot: _slot,
          onSlotChanged: (v) => setState(() => _slot = v),
          allChecked: _allChecked,
          sending: _sending,
          onTake: () => _handleTake(request),
        );
      },
    );
  }
}

class _ConfirmarSolicitud extends StatelessWidget {
  const _ConfirmarSolicitud({
    required this.request,
    required this.requirements,
    required this.onRequirementChanged,
    required this.slot,
    required this.onSlotChanged,
    required this.allChecked,
    required this.sending,
    required this.onTake,
  });

  final TransportRequest request;
  final Map<String, bool> requirements;
  final void Function(String, bool) onRequirementChanged;
  final String slot;
  final ValueChanged<String> onSlotChanged;
  final bool allChecked;
  final bool sending;
  final VoidCallback onTake;

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'Confirmar solicitud',
      topBarStyle: TopBarStyle.centered,
      elevatedBottom: true,
      bodyPadding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 52,
            child: PrimaryButton(
              label: 'Tomar solicitud',
              loading: sending,
              onPressed: allChecked && !sending ? onTake : null,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'El solicitante verá tu perfil junto a otros interesados y '
            'elegirá a quién asignarle el trabajo.',
            style: AppTypography.micro.copyWith(height: 1.4),
            textAlign: TextAlign.center,
          ),
        ],
      ),
      children: [
        RequestSummaryCard(
          type: request.type,
          reference: '#${request.numero}',
          route: request.route,
          schedule: request.schedule,
        ),
        const SizedBox(height: AppSpacing.sectionGap),
        Container(
          padding: const EdgeInsets.all(AppSpacing.sectionGap),
          decoration: BoxDecoration(
            color: AppColors.iconSurface,
            border: Border.all(color: AppColors.accent, width: 1.5),
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SvgPicture.asset(
                    'assets/icons/info.svg',
                    width: 16,
                    height: 16,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Precio fijo de la plataforma',
                    style: AppTypography.priceCaption,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                formatArs(request.precio),
                style: AppTypography.priceAmount.copyWith(fontSize: 36),
              ),
              const SizedBox(height: 10),
              Text(
                'Este precio fue calculado por la plataforma y no es '
                'negociable.',
                style: AppTypography.helper.copyWith(height: 1.4),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sectionGap),
        Text(
          'Confirmá que cumplís estos requisitos',
          style: AppTypography.groupTitle,
        ),
        const SizedBox(height: 10),
        for (final (i, entry) in requirements.entries.indexed) ...[
          if (i > 0) const SizedBox(height: 10),
          CheckTile(
            label: entry.key,
            value: entry.value,
            onChanged: (v) => onRequirementChanged(entry.key, v),
          ),
        ],
        const SizedBox(height: AppSpacing.sectionGap),
        Text('Horario estimado de llegada', style: AppTypography.groupTitle),
        const SizedBox(height: 10),
        SlotPicker(
          options: _ConfirmarSolicitudScreenState._slots,
          selected: slot,
          onChanged: onSlotChanged,
        ),
        const SizedBox(height: 10),
        Text(
          'Elegí el horario más cercano a tu disponibilidad',
          style: AppTypography.itemSubtitle,
        ),
      ],
    );
  }
}
