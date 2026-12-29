import 'package:flutter/material.dart';

import '../models/received_offer.dart';
import '../routes.dart';
import '../services/ofertas_service.dart';
import '../services/solicitudes_service.dart';
import '../theme/theme.dart';
import '../widgets/widgets.dart';
import 'request_flow.dart';

/// Offers received for a published request, implemented from the Figma
/// "listado-de-ofertas" design (file o7nkeARTqRUSPsNBaYg2nb, node 2:316).
/// Receives the request's id as the route argument.
class ListadoOfertasScreen extends StatefulWidget {
  const ListadoOfertasScreen({super.key});

  @override
  State<ListadoOfertasScreen> createState() => _ListadoOfertasScreenState();
}

class _ListadoOfertasScreenState extends State<ListadoOfertasScreen>
    with RouteId {
  late Future<(PublishedRequest, List<ReceivedOffer>)> _data;
  bool _cancelling = false;

  @override
  void onIdReady() {
    _data = OfertasService.forRequest(id!)..ignore();
  }

  void _reload() => setState(onIdReady);

  Future<void> _open(String route, ReceivedOffer offer) async {
    await Navigator.of(context).pushNamed(route, arguments: offer.id);
    // Something may have changed meanwhile (e.g. the offer was withdrawn).
    if (mounted) _reload();
  }

  Future<void> _cancel() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Cancelar la solicitud?'),
        content: const Text(
          'Los transportistas dejan de verla y se rechazan las ofertas.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Volver'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Sí, cancelar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _cancelling = true);
    try {
      await SolicitudesService.cancel(id!);
      if (!mounted) return;
      showFormMessage(context, 'Cancelaste la solicitud.');
      Navigator.of(context).pop();
    } on RequestFailure catch (failure) {
      if (!mounted) return;
      setState(() => _cancelling = false);
      showFormMessage(context, failure.message);
      _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (id == null) return const Scaffold();
    return AppPage(
      title: 'Ofertas recibidas',
      topBarStyle: TopBarStyle.centered,
      children: [
        LoadedView(
          future: _data,
          onRetry: _reload,
          builder: (data) => _buildOffers(data.$1, data.$2),
        ),
      ],
    );
  }

  Widget _buildOffers(PublishedRequest request, List<ReceivedOffer> offers) {
    final open = request.status == RequestStatus.publicada;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${request.route} • ${request.dateLabel}',
                style: AppTypography.routeText,
              ),
            ),
            if (open && offers.isNotEmpty)
              AppTag(
                offers.length == 1 ? '1 oferta' : '${offers.length} ofertas',
                color: AppColors.successSurface,
                textColor: AppColors.success,
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        if (!open)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: Text(
              switch (request.status) {
                RequestStatus.asignada => 'Ya elegiste transportista.',
                RequestStatus.cancelada => 'Cancelaste esta solicitud.',
                _ => 'Esta solicitud venció.',
              },
              style: AppTypography.body,
            ),
          )
        else if (offers.isEmpty)
          EmptyMessage(
            text: 'Todavía no hay ofertas. Volvé a mirar en un rato.',
            actionLabel: 'Actualizar',
            onAction: _reload,
          ),
        for (final offer in offers) ...[
          OfferCard(
            offer: offer,
            highlighted: offer.chosen,
            onViewProfile: () => _open(AppRoutes.perfilTransportista, offer),
            onChoose: open
                ? () => _open(AppRoutes.confirmacionTransportista, offer)
                : null,
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        if (open) ...[
          if (offers.isNotEmpty)
            Center(
              child: TextLinkButton(label: 'Actualizar', onPressed: _reload),
            ),
          const SizedBox(height: AppSpacing.md),
          Center(
            child: TextLinkButton(
              label: _cancelling ? 'Cancelando…' : 'Cancelar solicitud',
              color: AppColors.danger,
              onPressed: _cancelling ? () {} : _cancel,
            ),
          ),
        ],
      ],
    );
  }
}
