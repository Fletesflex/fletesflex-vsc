import 'package:flutter/material.dart';

import '../models/received_offer.dart';
import '../services/ofertas_service.dart';
import '../theme/theme.dart';
import '../utils/format.dart';
import '../widgets/widgets.dart';
import 'request_flow.dart';

/// Shown after the requester picks an offer, implemented from the Figma
/// "exito-confirmacion-solicitante" design (file o7nkeARTqRUSPsNBaYg2nb,
/// node 30:221). Receives the id of the chosen offer as the route argument.
class ExitoConfirmacionScreen extends StatefulWidget {
  const ExitoConfirmacionScreen({super.key});

  @override
  State<ExitoConfirmacionScreen> createState() =>
      _ExitoConfirmacionScreenState();
}

class _ExitoConfirmacionScreenState extends State<ExitoConfirmacionScreen>
    with RouteId {
  late Future<(PublishedRequest, ReceivedOffer)> _data;

  @override
  void onIdReady() {
    _data = OfertasService.byId(id!)..ignore();
  }

  @override
  Widget build(BuildContext context) {
    if (id == null) return const Scaffold();
    return AppPage(
      bodyPadding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.sectionGap,
      ),
      // TODO(L4): bring back "Ir a pagar" once the payment screens are real.
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PrimaryButton(
            label: 'Volver al inicio',
            onPressed: () => goToRequesterHome(context),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'El pago desde la app todavía no está habilitado.',
            style: AppTypography.helper,
            textAlign: TextAlign.center,
          ),
        ],
      ),
      children: [
        LoadedView(
          future: _data,
          onRetry: () => setState(onIdReady),
          builder: (data) => _buildSummary(data.$1, data.$2),
        ),
      ],
    );
  }

  Widget _buildSummary(PublishedRequest request, ReceivedOffer offer) {
    final name = offer.carrier.name;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Center(child: SuccessBurst()),
        const SizedBox(height: 28),
        Text(
          '¡Listo, confirmaste a $name!',
          style: AppTypography.display,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Ya puede ver las direcciones exactas de tu servicio.',
          style: AppTypography.body,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 28),
        AppCard(
          borderWidth: 0,
          borderColor: Colors.transparent,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Resumen del servicio',
                style: AppTypography.userName,
              ),
              const SizedBox(height: AppSpacing.md),
              const AppDivider(thin: true),
              const SizedBox(height: AppSpacing.md),
              InfoRow(
                iconAsset: 'assets/icons/box_md.svg',
                label: 'Servicio',
                value: '${request.type.label} · ${request.route}',
              ),
              const SizedBox(height: 14),
              InfoRow(
                iconAsset: 'assets/icons/calendar_md.svg',
                label: 'Fecha',
                value: request.schedule,
              ),
              const SizedBox(height: 14),
              InfoRow(
                iconAsset: 'assets/icons/banknote.svg',
                label: 'Precio',
                value: formatArs(offer.price),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
