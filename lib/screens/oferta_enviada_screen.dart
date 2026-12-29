import 'package:flutter/material.dart';

import '../models/my_offer.dart';
import '../routes.dart';
import '../services/mis_ofertas_service.dart';
import '../theme/theme.dart';
import '../utils/format.dart';
import '../widgets/widgets.dart';

/// Carrier-side "offer sent" confirmation, implemented from the Figma
/// "confirmacion-oferta-enviada" design (file o7nkeARTqRUSPsNBaYg2nb,
/// node 4:4). Receives the just-sent offer's id as the route argument.
class OfertaEnviadaScreen extends StatefulWidget {
  const OfertaEnviadaScreen({super.key});

  @override
  State<OfertaEnviadaScreen> createState() => _OfertaEnviadaScreenState();
}

class _OfertaEnviadaScreenState extends State<OfertaEnviadaScreen> {
  String? _id;
  late Future<MyOffer?> _future;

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
    _future = MisOfertasService.obtener(arg);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<MyOffer?>(
      future: _future,
      builder: (context, snapshot) {
        final offer = snapshot.data;
        return AppPage(
          bodyPadding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            40,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          bottom: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 52,
                child: PrimaryButton(
                  label: 'Ver mis ofertas',
                  variant: ButtonVariant.soft,
                  onPressed: () =>
                      Navigator.of(context).pushNamedAndRemoveUntil(
                    AppRoutes.misOfertas,
                    (route) => false,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sectionGap),
              TextLinkButton(
                label: 'Volver a solicitudes',
                onPressed: () =>
                    Navigator.of(context).pushNamedAndRemoveUntil(
                  AppRoutes.transportistaSolicitudes,
                  (route) => false,
                ),
              ),
            ],
          ),
          children: [
            const Center(
              child: OrbitIllustration(
                size: 200,
                rings: [
                  ('assets/icons/orbit_ring_lg.svg', 180, 1),
                  ('assets/icons/orbit_ring_md.svg', 140, 1),
                  ('assets/icons/burst_ring.svg', 100, 1),
                ],
                centerSize: 72,
                iconAsset: 'assets/icons/check_md.svg',
                decorations: [
                  OrbitDecoration('assets/icons/dot_dark_8.svg', 30, 40, 8),
                  OrbitDecoration('assets/icons/dot_accent_6.svg', 160, 50, 6),
                  OrbitDecoration('assets/icons/dot_accent_6.svg', 25, 130, 6),
                  OrbitDecoration(
                    'assets/icons/dot_dark_8.svg',
                    155,
                    145,
                    8,
                  ),
                  OrbitDecoration(
                    'assets/icons/sparkle_polygon.svg',
                    160,
                    92,
                    10,
                    rotation: 45,
                  ),
                  OrbitDecoration(
                    'assets/icons/sparkle_polygon_sm.svg',
                    39,
                    96,
                    8,
                    rotation: 15,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            Text(
              '¡Oferta enviada!',
              style: AppTypography.sectionTitle.copyWith(fontSize: 26),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'El solicitante verá tu oferta junto a las demás y elegirá la '
              'que más le convenga. Te notificaremos cuando haya una '
              'respuesta.',
              style: AppTypography.body.copyWith(fontSize: 14),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            if (offer != null)
              RequestSummaryCard(
                type: offer.type,
                reference: '#${offer.numero}',
                route: offer.route,
                schedule: offer.schedule,
                footer: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Precio de la oferta',
                      style: AppTypography.itemTitle.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    Text(
                      formatArs(offer.precio),
                      style: AppTypography.pageTitle,
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
