import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../models/request_draft.dart';
import '../routes.dart';
import '../theme/theme.dart';
import '../utils/format.dart';
import '../widgets/widgets.dart';
import 'request_flow.dart';

/// Step 3 of the "Flete" request form (confirmation), implemented from the
/// Figma "flete-confirmacion" design (file neRKyJz313WM7CEdoZdgGl, node
/// 41:4), reusing the tokens in `lib/theme/`.
class FleteConfirmacionScreen extends StatefulWidget {
  const FleteConfirmacionScreen({super.key});

  @override
  State<FleteConfirmacionScreen> createState() =>
      _FleteConfirmacionScreenState();
}

class _FleteConfirmacionScreenState extends State<FleteConfirmacionScreen>
    with RequestStep, RequestConfirmation {
  @override
  String get publishedRoute => AppRoutes.fletePublicado;

  @override
  Widget build(BuildContext context) {
    final draft = this.draft;
    if (draft == null) return const Scaffold();
    return AppPage(
      title: 'Confirmar flete',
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
        _RouteScheduleCard(draft: draft),
        const SizedBox(height: AppSpacing.md),
        _ObjectsCard(items: draft.items),
        if (draft.photos.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          PhotoPreviews(draft.photos),
        ],
        const SizedBox(height: AppSpacing.md),
        buildPrice((price) => _PriceSection(price: price)),
        const SizedBox(height: AppSpacing.sectionGap),
        PillButton(
          label: publishing ? 'Publicando…' : 'Confirmar y publicar flete',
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

/// "Recorrido y horario" card: origin, destination and scheduled date/time,
/// each as an icon + muted caption + value row, separated by hairlines.
class _RouteScheduleCard extends StatelessWidget {
  const _RouteScheduleCard({required this.draft});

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
          Text('Recorrido y horario', style: AppTypography.cardHeading),
          const SizedBox(height: AppSpacing.sectionGap),
          _RouteInfoRow(
            iconAsset: 'assets/icons/map_pin.svg',
            label: 'Origen',
            value: draft.origin.summary,
          ),
          const SizedBox(height: AppSpacing.sm),
          const SizedBox(width: double.infinity, child: AppDivider()),
          const SizedBox(height: AppSpacing.sm),
          _RouteInfoRow(
            iconAsset: 'assets/icons/flag_triangle_right.svg',
            label: 'Destino',
            value: draft.destination.summary,
          ),
          const SizedBox(height: AppSpacing.sm),
          const SizedBox(width: double.infinity, child: AppDivider()),
          const SizedBox(height: AppSpacing.sm),
          _RouteInfoRow(
            iconAsset: 'assets/icons/calendar_days.svg',
            label: 'Fecha y hora programada',
            value: draft.scheduleLabel,
          ),
        ],
      ),
    );
  }
}

/// 18px icon + muted caption + value, used inside [_RouteScheduleCard].
class _RouteInfoRow extends StatelessWidget {
  const _RouteInfoRow({
    required this.iconAsset,
    required this.label,
    required this.value,
  });

  final String iconAsset;
  final String label;
  final String value;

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
              Text(value, style: AppTypography.addressValue),
            ],
          ),
        ),
      ],
    );
  }
}

/// Cargo summary card: how many objects and which ones.
class _ObjectsCard extends StatelessWidget {
  const _ObjectsCard({required this.items});

  final List<CargoItem> items;

  @override
  Widget build(BuildContext context) {
    final count = items.fold(0, (sum, item) => sum + item.quantity);
    return AppCard(
      borderWidth: 0,
      borderColor: Colors.transparent,
      radius: AppRadius.xl,
      elevatedShadow: true,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          SvgPicture.asset('assets/icons/box.svg', width: 24, height: 24),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  count == 1 ? '1 objeto' : '$count objetos',
                  style: AppTypography.cardHeading,
                ),
                const SizedBox(height: 2),
                Text(
                  items.map((item) => item.summary).join(', '),
                  style: AppTypography.cardCaption,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Centered price hero.
class _PriceSection extends StatelessWidget {
  const _PriceSection({required this.price});

  final int price;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text('Precio del flete', style: AppTypography.priceEstimateLabel),
        const SizedBox(height: AppSpacing.xxs),
        Text(formatArs(price), style: AppTypography.priceHero),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          'Precio fijo. Después elegís al transportista.',
          style: AppTypography.itemSubtitle,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
