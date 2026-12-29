import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../models/received_offer.dart';
import '../routes.dart';
import '../services/ofertas_service.dart';
import '../theme/theme.dart';
import '../utils/format.dart';
import '../widgets/widgets.dart';
import 'request_flow.dart';

/// Carrier public profile, implemented from the Figma
/// "perfil-publico-transportista" design (file o7nkeARTqRUSPsNBaYg2nb,
/// node 4:58). Receives the id of the offer being viewed as the route
/// argument.
class PerfilTransportistaScreen extends StatefulWidget {
  const PerfilTransportistaScreen({super.key});

  @override
  State<PerfilTransportistaScreen> createState() =>
      _PerfilTransportistaScreenState();
}

class _PerfilTransportistaScreenState extends State<PerfilTransportistaScreen>
    with RouteId {
  late Future<(bool, CarrierProfile, List<CarrierReview>)> _data;

  @override
  void onIdReady() {
    _data = _load()..ignore();
  }

  Future<(bool, CarrierProfile, List<CarrierReview>)> _load() async {
    final (request, offer) = await OfertasService.byId(id!);
    final reviews = await OfertasService.reviews(offer.carrier.id);
    return (
      request.status == RequestStatus.publicada,
      offer.carrier,
      reviews,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (id == null) return const Scaffold();
    return AppPage(
      title: 'Perfil del transportista',
      topBarStyle: TopBarStyle.centered,
      bodyPadding: EdgeInsets.zero,
      elevatedBottom: true,
      bottom: FutureBuilder(
        future: _data,
        builder: (context, snapshot) => snapshot.data?.$1 != true
            ? const SizedBox.shrink()
            : SizedBox(
                height: 52,
                child: PrimaryButton(
                  label: 'Elegir esta oferta',
                  onPressed: () => Navigator.of(context).pushNamed(
                    AppRoutes.confirmacionTransportista,
                    arguments: id,
                  ),
                ),
              ),
      ),
      children: [
        LoadedView(
          future: _data,
          onRetry: () => setState(onIdReady),
          builder: (data) => _Profile(carrier: data.$2, reviews: data.$3),
        ),
      ],
    );
  }
}

class _Profile extends StatelessWidget {
  const _Profile({required this.carrier, required this.reviews});

  final CarrierProfile carrier;
  final List<CarrierReview> reviews;

  @override
  Widget build(BuildContext context) {
    final vehicle = carrier.vehicle;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Hero(carrier: carrier),
        const AppDivider(),
        Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (vehicle != null) ...[
                ProfileSection(
                  iconAsset: 'assets/icons/truck_sm.svg',
                  title: 'Vehículo',
                  child: _VehicleCard(vehicle: vehicle),
                ),
                const SizedBox(height: AppSpacing.lg),
              ],
              ProfileSection(
                iconAsset: 'assets/icons/briefcase.svg',
                title: 'Experiencia',
                child: _ExperienceCard(since: carrier.since),
              ),
              if (vehicle != null && vehicle.equipment.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.lg),
                ProfileSection(
                  iconAsset: 'assets/icons/toolbox.svg',
                  title: 'Equipo disponible',
                  child: _EquipmentCard(equipment: vehicle.equipment),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              ProfileSection(
                iconAsset: 'assets/icons/star_section.svg',
                title: 'Reseñas',
                count: carrier.reviewCount,
                child: reviews.isEmpty
                    ? Text(
                        'Todavía no tiene comentarios.',
                        style: AppTypography.cardDescription,
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final (i, review) in reviews.indexed) ...[
                            if (i > 0) const SizedBox(height: AppSpacing.sm),
                            ReviewCard(
                              author: review.author,
                              photoUrl: review.photoUrl,
                              when: formatDateShort(review.date),
                              stars: review.stars,
                              text: review.text,
                            ),
                          ],
                        ],
                      ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.carrier});

  final CarrierProfile carrier;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        children: [
          ProfileAvatar(
            name: carrier.name,
            photoUrl: carrier.photoUrl,
            size: 100,
            ringColor: AppColors.accent,
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xxs,
            children: [
              Text(carrier.name, style: AppTypography.sectionTitle),
              if (carrier.verified) const VerifiedBadge(),
            ],
          ),
          const SizedBox(height: 6),
          RatingRow(
            rating: carrier.rating,
            suffix: '• ${carrier.jobsLabel}',
            large: true,
          ),
        ],
      ),
    );
  }
}

class _VehicleCard extends StatelessWidget {
  const _VehicleCard({required this.vehicle});

  final Vehicle vehicle;

  @override
  Widget build(BuildContext context) {
    final photoUrl = vehicle.photoUrl;
    final capacity = vehicle.capacity;
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      radius: AppRadius.xl,
      shadow: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (photoUrl != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.sm),
              child: Image.network(
                photoUrl,
                height: 160,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
            const SizedBox(height: 14),
          ],
          Text(vehicle.title, style: AppTypography.cardTitle),
          const SizedBox(height: AppSpacing.xxs),
          Text(vehicle.typeLabel, style: AppTypography.itemTitle),
          if (capacity != null) ...[
            const SizedBox(height: AppSpacing.xxs),
            Text('Capacidad: $capacity', style: AppTypography.routeText),
          ],
        ],
      ),
    );
  }
}

class _ExperienceCard extends StatelessWidget {
  const _ExperienceCard({required this.since});

  final DateTime since;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      radius: AppRadius.xl,
      shadow: false,
      child: Row(
        children: [
          SvgPicture.asset('assets/icons/calendar.svg', width: 18, height: 18),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              'En FletesFlex desde ${formatMonthYear(since)}',
              style: AppTypography.itemTitle.copyWith(
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EquipmentCard extends StatelessWidget {
  const _EquipmentCard({required this.equipment});

  final List<String> equipment;

  /// Codes agreed in docs/BASE_DE_DATOS.md → icon and label.
  static const _known = {
    'ayudantes': ('assets/icons/users.svg', 'Ayudantes'),
    'sogas': ('assets/icons/anchor.svg', 'Sogas'),
    'escalera': ('assets/icons/trending_up.svg', 'Escalera'),
    'mantas': ('assets/icons/shield.svg', 'Mantas de protección'),
  };

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      radius: AppRadius.xl,
      shadow: false,
      child: Wrap(
        spacing: AppSpacing.xs,
        runSpacing: AppSpacing.xs,
        children: [
          for (final code in equipment)
            FeatureChip(
              iconAsset: _known[code]?.$1 ?? 'assets/icons/toolbox.svg',
              label: _known[code]?.$2 ?? code,
            ),
        ],
      ),
    );
  }
}
