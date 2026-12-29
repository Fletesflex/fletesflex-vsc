import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../models/request_draft.dart';
import '../routes.dart';
import '../theme/theme.dart';
import '../utils/format.dart';
import '../widgets/widgets.dart';
import 'request_flow.dart';

/// Step 3 of the "Mensajería" request form (confirmation), implemented from
/// the Figma "mensajeria-confirmacion" design (file neRKyJz313WM7CEdoZdgGl,
/// node 44:5), reusing the tokens in `lib/theme/`.
class MensajeriaConfirmacionScreen extends StatefulWidget {
  const MensajeriaConfirmacionScreen({super.key});

  @override
  State<MensajeriaConfirmacionScreen> createState() =>
      _MensajeriaConfirmacionScreenState();
}

class _MensajeriaConfirmacionScreenState extends State<MensajeriaConfirmacionScreen>
    with RequestStep, RequestConfirmation {
  @override
  String get publishedRoute => AppRoutes.mensajeriaPublicada;

  @override
  Widget build(BuildContext context) {
    final draft = this.draft;
    if (draft == null) return const Scaffold();
    return AppPage(
      title: 'Confirmar envío',
      topBarStyle: TopBarStyle.centered,
      bodyPadding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      children: [
        const StepIndicator(
          current: 2,
          total: 3,
          style: StepIndicatorStyle.bars,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text('Paso 3: Confirmación', style: AppTypography.textAction),
        const SizedBox(height: AppSpacing.sectionGap),
        _RouteCard(draft: draft),
        const SizedBox(height: AppSpacing.md),
        _DetailsCard(draft: draft),
        if (draft.photos.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          PhotoPreviews(draft.photos),
        ],
        const SizedBox(height: AppSpacing.md),
        buildPrice((price) => _PriceCard(price: price)),
        const SizedBox(height: AppSpacing.sectionGap),
        PillButton(
          label: publishing ? 'Publicando…' : 'Confirmar y publicar envío',
          onPressed: canPublish ? publish : null,
        ),
        const SizedBox(height: AppSpacing.sm),
        Center(
          child: TextLinkButton(
            label: 'Editar datos',
            color: AppColors.textPrimary,
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ),
      ],
    );
  }
}

/// "Recorrido del envío" card: pickup and delivery, each as an icon + muted caption + value row, separated by hairlines.
class _RouteCard extends StatelessWidget {
  const _RouteCard({required this.draft});

  final RequestDraft draft;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      borderWidth: 0,
      borderColor: Colors.transparent,
      radius: AppRadius.xl,
      elevatedShadow: true,
      padding: const EdgeInsets.all(AppSpacing.sectionGap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Recorrido del envío', style: AppTypography.cardHeading),
          const SizedBox(height: AppSpacing.sectionGap),
          _InfoRow(
            iconAsset: 'assets/icons/map_pin.svg',
            label: 'Retiro',
            value: draft.origin.summary,
          ),
          const SizedBox(height: AppSpacing.sm),
          const SizedBox(width: double.infinity, child: AppDivider()),
          const SizedBox(height: AppSpacing.sm),
          _InfoRow(
            iconAsset: 'assets/icons/flag_triangle_right.svg',
            label: 'Entrega',
            value: draft.destination.summary,
          ),
        ],
      ),
    );
  }
}

/// 18px icon + muted caption + value, shared by [_RouteCard] and
/// [_DetailsCard].
class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.iconAsset,
    required this.label,
    required this.value,
    this.valueBold = false,
  });

  final String iconAsset;
  final String label;
  final String value;
  final bool valueBold;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SvgPicture.asset(iconAsset, width: 18, height: 18),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: AppTypography.itemSubtitle),
              const SizedBox(height: 2),
              Text(
                value,
                style: valueBold
                    ? AppTypography.addressValue.copyWith(
                        fontWeight: FontWeight.bold,
                      )
                    : AppTypography.addressValue,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// "Detalle del envío" card: package type/weight and pickup time window.
class _DetailsCard extends StatelessWidget {
  const _DetailsCard({required this.draft});

  final RequestDraft draft;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      borderWidth: 0,
      borderColor: Colors.transparent,
      radius: AppRadius.xl,
      elevatedShadow: true,
      padding: const EdgeInsets.all(AppSpacing.sectionGap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Detalle del envío', style: AppTypography.cardHeading),
          const SizedBox(height: AppSpacing.sectionGap),
          _PackageTypeRow(package: draft.package!),
          const SizedBox(height: AppSpacing.sm),
          const SizedBox(width: double.infinity, child: AppDivider()),
          const SizedBox(height: AppSpacing.sm),
          _InfoRow(
            iconAsset: 'assets/icons/clock.svg',
            label: 'Horario de retiro',
            value: draft.scheduleLabel,
            valueBold: true,
          ),
          if (draft.package!.instructions.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            const SizedBox(width: double.infinity, child: AppDivider()),
            const SizedBox(height: AppSpacing.sm),
            _InfoRow(
              iconAsset: 'assets/icons/info.svg',
              label: 'Instrucciones',
              value: draft.package!.instructions,
            ),
          ],
        ],
      ),
    );
  }
}

/// Icon + package type and weight, baseline-aligned row.
class _PackageTypeRow extends StatelessWidget {
  const _PackageTypeRow({required this.package});

  final PackageDetails package;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SvgPicture.asset('assets/icons/box.svg', width: 18, height: 18),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                package.type.label,
                style: AppTypography.addressValue.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: AppSpacing.xxs),
              Text('(~${package.weightKg} kg)', style: AppTypography.caption),
            ],
          ),
        ),
      ],
    );
  }
}

/// Soft-yellow "Tarifa del envío" card with the total.
class _PriceCard extends StatelessWidget {
  const _PriceCard({required this.price});

  final int price;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.sectionGap),
      decoration: BoxDecoration(
        color: AppColors.iconSurface,
        border: Border.all(color: AppColors.accent, width: 1.5),
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Tarifa del envío', style: AppTypography.cardHeading),
          const SizedBox(height: AppSpacing.sectionGap),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Total', style: AppTypography.vehicleTitle),
              Text(formatArs(price), style: AppTypography.priceHero),
            ],
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            'Precio final — sin cargos ocultos',
            style: AppTypography.itemSubtitle,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
