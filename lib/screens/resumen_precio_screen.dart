import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../models/request_draft.dart';
import '../routes.dart';
import '../theme/theme.dart';
import '../widgets/widgets.dart';
import 'request_flow.dart';

/// Request summary with the suggested price, implemented from the Figma
/// "resumen-y-precio" design (file o7nkeARTqRUSPsNBaYg2nb, node 2:234).
class ResumenPrecioScreen extends StatefulWidget {
  const ResumenPrecioScreen({super.key});

  @override
  State<ResumenPrecioScreen> createState() => _ResumenPrecioScreenState();
}

class _ResumenPrecioScreenState extends State<ResumenPrecioScreen>
    with RequestStep, RequestConfirmation {
  @override
  String get publishedRoute => AppRoutes.publicacionActiva;

  @override
  Widget build(BuildContext context) {
    final draft = this.draft;
    if (draft == null) return const Scaffold();
    return AppPage(
      title: 'Confirmá tu mudanza',
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PrimaryButton(
            label: publishing ? 'Publicando…' : 'Confirmar y publicar',
            onPressed: canPublish ? publish : null,
          ),
          const SizedBox(height: AppSpacing.sm),
          TextLinkButton(
            label: 'Editar datos',
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ],
      ),
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RouteSummary(
                origin: draft.origin.summary,
                destination: draft.destination.summary,
              ),
              const SizedBox(height: AppSpacing.md),
              const AppDivider(thin: true),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  SvgPicture.asset(
                    'assets/icons/calendar.svg',
                    width: 18,
                    height: 18,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      draft.scheduleLabel,
                      style: AppTypography.itemTitle,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              const AppDivider(thin: true),
              const SizedBox(height: AppSpacing.md),
              Text('INVENTARIO DE MUDANZA', style: AppTypography.overline),
              const SizedBox(height: AppSpacing.xs),
              Text(
                draft.items.map((item) => '• ${item.summary}').join('\n'),
                style: AppTypography.fieldValue,
              ),
              if (draft.extras.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                const AppDivider(thin: true),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'SERVICIOS COMPLEMENTARIOS',
                  style: AppTypography.overline,
                ),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final extra in RequestExtra.values)
                      if (draft.extras.contains(extra)) AppTag(extra.label),
                  ],
                ),
              ],
            ],
          ),
        ),
        if (draft.photos.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          PhotoPreviews(draft.photos),
        ],
        const SizedBox(height: AppSpacing.sectionGap),
        buildPrice(
          (price) => PriceBox(
            caption: 'Precio de tu mudanza',
            amount: price,
            helper: 'Precio fijo. Después elegís al transportista.',
          ),
        ),
      ],
    );
  }
}
