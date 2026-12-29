import 'package:flutter/material.dart';

import '../models/received_offer.dart';
import '../theme/theme.dart';
import '../utils/format.dart';
import 'app_card.dart';
import 'app_tag.dart';
import 'rating.dart';

/// Carrier bid card: avatar, name, rating, price, vehicle tag, note and the
/// "Ver perfil completo" / "Elegir" actions.
class OfferCard extends StatelessWidget {
  const OfferCard({
    super.key,
    required this.offer,
    this.highlighted = false,
    this.onViewProfile,
    this.onChoose,
  });

  final ReceivedOffer offer;

  /// Accent 2px border (the chosen offer).
  final bool highlighted;
  final VoidCallback? onViewProfile;
  /// Null hides "Elegir".
  final VoidCallback? onChoose;

  @override
  Widget build(BuildContext context) {
    final carrier = offer.carrier;
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      radius: AppRadius.xl,
      borderColor: highlighted ? AppColors.accent : AppColors.border,
      borderWidth: highlighted ? 2 : 1,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ProfileAvatar(name: carrier.name, photoUrl: carrier.photoUrl),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(carrier.name, style: AppTypography.userName),
                      const SizedBox(height: 2),
                      RatingRow(
                        rating: carrier.rating,
                        suffix: '(${carrier.jobsLabel})',
                      ),
                    ],
                  ),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(formatArs(offer.price), style: AppTypography.priceMedium),
                  const SizedBox(height: 2),
                  Text('FINAL', style: AppTypography.micro),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              if (carrier.vehicle != null)
                AppTag(
                  carrier.vehicle!.title,
                  color: AppColors.neutralSurface,
                  textColor: AppColors.textSecondary,
                ),
              if (offer.arrival != null)
                AppTag(
                  'Llega ${offer.arrival} hs',
                  color: AppColors.neutralSurface,
                  textColor: AppColors.textSecondary,
                ),
            ],
          ),
          if (offer.note.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(offer.note, style: AppTypography.cardDescription),
          ],
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.neutralSurface)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                InkWell(
                  onTap: onViewProfile,
                  child: Text(
                    'Ver perfil completo',
                    style: AppTypography.linkSmall,
                  ),
                ),
                if (onChoose != null)
                  CompactButton(label: 'Elegir', onPressed: onChoose),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Small accent button (px 20, py 8, radius 12) — "Elegir".
class CompactButton extends StatelessWidget {
  const CompactButton({
    super.key,
    required this.label,
    this.onPressed,
    this.color = AppColors.accent,
    this.textColor = AppColors.textPrimary,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color color;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sectionGap,
            vertical: AppSpacing.xs,
          ),
          child: Text(
            label,
            style: AppTypography.buttonSmall.copyWith(color: textColor),
          ),
        ),
      ),
    );
  }
}
