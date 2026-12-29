import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../models/received_offer.dart';
import '../routes.dart';
import '../services/ofertas_service.dart';
import '../services/solicitudes_service.dart';
import '../theme/theme.dart';
import '../utils/format.dart';
import '../widgets/widgets.dart';
import 'comprobante_pago_screen.dart' show ShadowBackButton;
import 'request_flow.dart';

/// Confirmation step shown right after the requester picks an offer and
/// before the success screen, implemented from the Figma
/// "confirmacion-transportista" design (file neRKyJz313WM7CEdoZdgGl, node
/// 30:4). Receives the id of the chosen offer as the route argument.
class ConfirmacionTransportistaScreen extends StatefulWidget {
  const ConfirmacionTransportistaScreen({super.key});

  @override
  State<ConfirmacionTransportistaScreen> createState() =>
      _ConfirmacionTransportistaScreenState();
}

class _ConfirmacionTransportistaScreenState
    extends State<ConfirmacionTransportistaScreen>
    with RouteId {
  late Future<(PublishedRequest, ReceivedOffer)> _data;
  bool _confirming = false;

  @override
  void onIdReady() {
    _data = OfertasService.byId(id!)..ignore();
  }

  Future<void> _handleConfirm() async {
    setState(() => _confirming = true);
    try {
      await OfertasService.choose(id!);
      if (!mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil(
        AppRoutes.exitoConfirmacion,
        (route) => route.settings.name == AppRoutes.home,
        arguments: id,
      );
    } on RequestFailure catch (failure) {
      if (!mounted) return;
      setState(() => _confirming = false);
      showFormMessage(context, failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (id == null) return const Scaffold();
    return AppPage(
      header: const Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.xs,
        ),
        child: Row(children: [ShadowBackButton()]),
      ),
      bodyPadding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      children: [
        Text('Confirmá tu elección', style: AppTypography.display),
        const SizedBox(height: AppSpacing.md),
        LoadedView(
          future: _data,
          onRetry: () => setState(onIdReady),
          builder: (data) => _buildSummary(data.$1, data.$2),
        ),
      ],
    );
  }

  Widget _buildSummary(PublishedRequest request, ReceivedOffer offer) {
    final carrier = offer.carrier;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _CarrierCard(carrier: carrier),
        const SizedBox(height: AppSpacing.sectionGap),
        AppCard(
          borderWidth: 0,
          borderColor: Colors.transparent,
          radius: AppRadius.xl,
          elevatedShadow: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Resumen del servicio', style: AppTypography.userName),
              const SizedBox(height: AppSpacing.md),
              const AppDivider(thin: true),
              const SizedBox(height: AppSpacing.md),
              InfoRow(
                iconAsset: 'assets/icons/box_md.svg',
                label: 'Tipo',
                value: request.type.label,
              ),
              const SizedBox(height: 14),
              InfoRow(
                iconAsset: 'assets/icons/map_pin.svg',
                label: 'Ruta',
                value: request.route,
              ),
              const SizedBox(height: 14),
              InfoRow(
                iconAsset: 'assets/icons/calendar_md.svg',
                label: 'Fecha',
                value: request.dateLabel,
              ),
              if (request.slot != null) ...[
                const SizedBox(height: 14),
                InfoRow(
                  iconAsset: 'assets/icons/clock_md.svg',
                  label: 'Horario',
                  value: request.slot!.label,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sectionGap),
        _PriceBlock(price: offer.price),
        const SizedBox(height: AppSpacing.sectionGap),
        Text(
          'Al confirmar, ${carrier.name} va a ver las direcciones exactas y '
          'se rechazan las demás ofertas.',
          style: AppTypography.routeText.copyWith(height: 1.4),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.md),
        PillButton(
          label: _confirming ? 'Confirmando…' : 'Confirmar y continuar',
          onPressed: _confirming ? null : _handleConfirm,
        ),
        const SizedBox(height: AppSpacing.md),
        Center(
          child: TextLinkButton(
            label: 'Elegir otro transportista',
            color: AppColors.textPrimary,
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ),
      ],
    );
  }
}

/// Avatar + name + rating + vehicle, mirroring the compact header used by
/// [OfferCard] and the profile hero.
class _CarrierCard extends StatelessWidget {
  const _CarrierCard({required this.carrier});

  final CarrierProfile carrier;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      radius: AppRadius.xl,
      borderWidth: 0,
      borderColor: Colors.transparent,
      elevatedShadow: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          ProfileAvatar(
            name: carrier.name,
            photoUrl: carrier.photoUrl,
            size: 64,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  carrier.name,
                  style: AppTypography.userName.copyWith(fontSize: 18),
                ),
                const SizedBox(height: 4),
                RatingRow(
                  rating: carrier.rating,
                  suffix: '(${carrier.jobsLabel})',
                ),
                if (carrier.vehicle != null) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      SvgPicture.asset(
                        'assets/icons/truck_muted_xs.svg',
                        width: 14,
                        height: 14,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          carrier.vehicle!.title,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.routeText.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Centered hero price with a muted "precio fijo" caption.
class _PriceBlock extends StatelessWidget {
  const _PriceBlock({required this.price});

  final int price;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          formatArs(price),
          style: AppTypography.priceAmount.copyWith(fontSize: 42),
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          'Precio fijo del servicio'.toUpperCase(),
          style: AppTypography.priceEstimateLabel.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
