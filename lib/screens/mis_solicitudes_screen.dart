import 'package:flutter/material.dart';

import '../models/received_offer.dart';
import '../routes.dart';
import '../services/ofertas_service.dart';
import '../theme/theme.dart';
import '../utils/format.dart';
import '../widgets/widgets.dart';
import 'request_flow.dart';

/// The requester's active requests; opens the offers of each one. Not in
/// Figma: "Ver mis solicitudes" had no screen of its own. Built from the
/// shared [RequestSummaryCard].
class MisSolicitudesScreen extends StatefulWidget {
  const MisSolicitudesScreen({super.key});

  @override
  State<MisSolicitudesScreen> createState() => _MisSolicitudesScreenState();
}

class _MisSolicitudesScreenState extends State<MisSolicitudesScreen> {
  late Future<List<PublishedRequest>> _requests = OfertasService.myRequests()..ignore();

  void _reload() => setState(() {
        _requests = OfertasService.myRequests()..ignore();
      });

  Future<void> _open(PublishedRequest request) async {
    await Navigator.of(context)
        .pushNamed(AppRoutes.listadoOfertas, arguments: request.id);
    if (mounted) _reload();
  }

  static String _status(PublishedRequest request) =>
      switch ((request.status, request.pendingOffers)) {
        (RequestStatus.asignada, _) => 'Transportista elegido',
        (_, 0) => 'Sin ofertas todavía',
        (_, 1) => '1 oferta',
        (_, final count) => '$count ofertas',
      };

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'Mis solicitudes',
      topBarStyle: TopBarStyle.centered,
      children: [
        LoadedView(
          future: _requests,
          onRetry: _reload,
          builder: (requests) => requests.isEmpty
              ? EmptyMessage(
                  text: 'Todavía no publicaste ninguna solicitud.',
                  actionLabel: 'Publicar una',
                  onAction: () => goToRequesterHome(context),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final request in requests) ...[
                      InkWell(
                        onTap: () => _open(request),
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                        child: RequestSummaryCard(
                          type: request.type,
                          reference: '#${request.number}',
                          route: request.route,
                          schedule: request.schedule,
                          footer: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                formatArs(request.price),
                                style: AppTypography.priceSmall,
                              ),
                              AppTag(_status(request)),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}
