import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../models/request.dart';
import '../models/request_draft.dart';
import '../routes.dart';
import '../services/solicitudes_transportista_service.dart';
import '../theme/theme.dart';
import '../utils/format.dart';
import '../widgets/widgets.dart';

/// Carrier-side request detail, implemented from the Figma
/// "detalle-solicitud-transportista" design (file o7nkeARTqRUSPsNBaYg2nb,
/// node 2:736).
///
/// The exact address isn't shown here: `solicitud_direcciones` only opens up
/// to the carrier once they're chosen (T5), so this screen only has the
/// zone. There's no stored route distance either — the reference price
/// explanation doesn't claim one.
class DetalleSolicitudScreen extends StatefulWidget {
  const DetalleSolicitudScreen({super.key});

  @override
  State<DetalleSolicitudScreen> createState() =>
      _DetalleSolicitudScreenState();
}

class _DetalleSolicitudScreenState extends State<DetalleSolicitudScreen> {
  String? _id;
  Future<(TransportRequest?, List<String>)>? _future;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_id != null) return;
    final argument = ModalRoute.of(context)?.settings.arguments;
    if (argument is! String) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.of(
            context,
          ).pushReplacementNamed(AppRoutes.transportistaSolicitudes);
        }
      });
      return;
    }
    _id = argument;
    _future = _load(argument);
  }

  Future<(TransportRequest?, List<String>)> _load(String id) async {
    final request = await SolicitudesTransportistaService.obtener(id);
    if (request == null || request.fotos.isEmpty) {
      return (request, const <String>[]);
    }
    final fotos = await SolicitudesTransportistaService.fotoUrls(
      request.fotos,
    );
    return (request, fotos);
  }

  void _retry() {
    final id = _id;
    if (id != null) {
      setState(() {
        _future = _load(id);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final future = _future;
    if (future == null) return const SizedBox.shrink();

    return FutureBuilder<(TransportRequest?, List<String>)>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const AppPage(
            title: 'Detalle de solicitud',
            topBarStyle: TopBarStyle.centered,
            children: [
              SizedBox(
                height: 240,
                child: Center(child: CircularProgressIndicator()),
              ),
            ],
          );
        }
        if (snapshot.hasError) {
          final message = snapshot.error is VerSolicitudesFailure
              ? (snapshot.error! as VerSolicitudesFailure).message
              : 'No pudimos cargar la solicitud.';
          return AppPage(
            title: 'Detalle de solicitud',
            topBarStyle: TopBarStyle.centered,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
                child: Column(
                  children: [
                    Text(
                      message,
                      style: AppTypography.body,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TextLinkButton(label: 'Reintentar', onPressed: _retry),
                  ],
                ),
              ),
            ],
          );
        }
        final (request, fotos) = snapshot.data!;
        if (request == null) {
          return AppPage(
            title: 'Detalle de solicitud',
            topBarStyle: TopBarStyle.centered,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
                child: Text(
                  'Esta solicitud ya no está disponible.',
                  style: AppTypography.body,
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          );
        }
        return _DetalleSolicitud(request: request, fotos: fotos);
      },
    );
  }
}

class _DetalleSolicitud extends StatelessWidget {
  const _DetalleSolicitud({required this.request, required this.fotos});

  final TransportRequest request;
  final List<String> fotos;

  @override
  Widget build(BuildContext context) {
    final objetos = request.detalle['objetos'] as List<dynamic>?;
    final paquete = request.detalle['paquete'] as String?;

    return AppPage(
      title: 'Detalle de solicitud',
      topBarStyle: TopBarStyle.centered,
      trailing: ServiceBadge(request.type, pill: true),
      elevatedBottom: true,
      bodyPadding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 52,
            child: PrimaryButton(
              label: 'Tomar solicitud',
              onPressed: () => Navigator.of(context).pushNamed(
                AppRoutes.confirmarSolicitud,
                arguments: request.id,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'El solicitante verá tu perfil junto a otros interesados y '
            'elegirá a quién asignarle el trabajo.',
            style: AppTypography.micro.copyWith(height: 1.4),
            textAlign: TextAlign.center,
          ),
        ],
      ),
      children: [
        Text('Solicitud #${request.numero}', style: AppTypography.helper),
        const SizedBox(height: AppSpacing.sectionGap),
        _DetailCard(
          title: 'Recorrido',
          child: Column(
            children: [
              RouteTimelineStop(
                letter: 'A',
                caption: 'Origen',
                zone: request.origenZona,
              ),
              const SizedBox(height: AppSpacing.md),
              RouteTimelineStop(
                letter: 'B',
                caption: 'Destino',
                zone: request.destinoZona,
                isLast: true,
                markerColor: AppColors.successSurface,
                markerTextColor: AppColors.success,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'La dirección exacta la vas a ver si el solicitante te elige.',
          style: AppTypography.micro,
        ),
        if (objetos != null && objetos.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sectionGap),
          _DetailCard(
            title: 'Objetos a trasladar',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (fotos.isNotEmpty) ...[
                  GridView.count(
                    crossAxisCount: 2,
                    mainAxisSpacing: AppSpacing.xs,
                    crossAxisSpacing: AppSpacing.xs,
                    childAspectRatio: 168 / 110,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    children: [
                      for (final foto in fotos)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                          child: Image.network(foto, fit: BoxFit.cover),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                for (final (i, objeto) in objetos.indexed) ...[
                  if (i > 0) const SizedBox(height: 10),
                  BulletText(_objetoResumen(objeto as Map<String, dynamic>)),
                ],
              ],
            ),
          ),
        ] else if (paquete != null) ...[
          const SizedBox(height: AppSpacing.sectionGap),
          _DetailCard(
            title: 'Paquete a enviar',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BulletText(_paqueteResumen(request.detalle)),
                if ((request.detalle['instrucciones'] as String?)
                    case final instrucciones?) ...[
                  const SizedBox(height: 10),
                  Text(instrucciones, style: AppTypography.fieldValue),
                ],
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.sectionGap),
        _DetailCard(
          title: 'Necesidades especiales',
          spacing: 14,
          child: request.necesidades.isEmpty
              ? Text(
                  'No pidió ayudantes ni equipo extra.',
                  style: AppTypography.cardDescription,
                )
              : Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    for (final (icon, label) in request.requirements)
                      FeatureChip(iconAsset: icon, label: label),
                  ],
                ),
        ),
        const SizedBox(height: AppSpacing.sectionGap),
        _DetailCard(
          title: 'Programación',
          spacing: 14,
          child: request.loAntesPosible
              ? const _ScheduleItem(
                  iconAsset: 'assets/icons/clock.svg',
                  label: 'Cuándo',
                  value: 'Lo antes posible',
                )
              : Row(
                  children: [
                    Expanded(
                      child: _ScheduleItem(
                        iconAsset: 'assets/icons/calendar.svg',
                        label: 'Fecha',
                        value: formatDateShort(request.fecha!),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: _ScheduleItem(
                        iconAsset: 'assets/icons/clock.svg',
                        label: 'Franja horaria',
                        value: request.franja!.label,
                      ),
                    ),
                  ],
                ),
        ),
        const SizedBox(height: AppSpacing.sectionGap),
        Container(
          padding: const EdgeInsets.all(AppSpacing.sectionGap),
          decoration: BoxDecoration(
            color: AppColors.iconSurface,
            border: Border.all(color: AppColors.accent, width: 1.5),
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  SvgPicture.asset(
                    'assets/icons/info.svg',
                    width: 16,
                    height: 16,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Precio de referencia',
                    style: AppTypography.priceCaption,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Center(
                child: Text(
                  formatArs(request.precio),
                  style: AppTypography.priceAmount.copyWith(fontSize: 28),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Sugerido según el tipo de servicio y lo que pidió el '
                'solicitante.',
                style: AppTypography.helper,
              ),
            ],
          ),
        ),
      ],
    );
  }

  static String _objetoResumen(Map<String, dynamic> objeto) {
    final cantidad = objeto['cantidad'] as int;
    final nombre = objeto['nombre'] as String;
    final tamano = CargoSize.values.byName(objeto['tamano'] as String);
    return '${cantidad > 1 ? '$cantidad x ' : ''}$nombre (${tamano.label})';
  }

  static String _paqueteResumen(Map<String, dynamic> detalle) {
    final tipo = PackageType.values.byName(detalle['paquete'] as String);
    final pesoKg = detalle['peso_kg'] as int;
    return '${tipo.label} · $pesoKg kg';
  }
}

/// White card with a 16px Rubik title and body below.
class _DetailCard extends StatelessWidget {
  const _DetailCard({
    required this.title,
    required this.child,
    this.spacing = AppSpacing.md,
  });

  final String title;
  final Widget child;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      shadow: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: AppTypography.userName),
          SizedBox(height: spacing),
          child,
        ],
      ),
    );
  }
}

/// One stop in a vertical route timeline: marker + connector on the left,
/// caption / zone on the right. The exact address isn't shown here — see
/// [DetalleSolicitudScreen]'s doc comment.
class RouteTimelineStop extends StatelessWidget {
  const RouteTimelineStop({
    super.key,
    required this.letter,
    required this.caption,
    required this.zone,
    this.isLast = false,
    this.markerColor,
    this.markerTextColor,
  });

  final String letter;
  final String caption;
  final String zone;
  final bool isLast;
  final Color? markerColor;
  final Color? markerTextColor;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                markerColor == null
                    ? RouteMarker(letter)
                    : Container(
                        width: 24,
                        height: 24,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: markerColor,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          letter,
                          style: AppTypography.marker.copyWith(
                            color: markerTextColor,
                          ),
                        ),
                      ),
                if (!isLast) ...[
                  const SizedBox(height: AppSpacing.xxs),
                  Expanded(
                    child: RotatedBox(
                      quarterTurns: 1,
                      child: Image.asset(
                        'assets/images/timeline_line.png',
                        height: 2,
                        fit: BoxFit.fill,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(caption.toUpperCase(), style: AppTypography.caps),
                const SizedBox(height: AppSpacing.xxs),
                Text(zone, style: AppTypography.addressTitle),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 6px dark dot + text.
class BulletText extends StatelessWidget {
  const BulletText(this.text, {super.key, this.style});

  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: const BoxDecoration(
            color: AppColors.textPrimary,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(child: Text(text, style: style ?? AppTypography.fieldValue)),
      ],
    );
  }
}

class _ScheduleItem extends StatelessWidget {
  const _ScheduleItem({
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
      children: [
        Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.border,
            borderRadius: BorderRadius.circular(10),
          ),
          child: SvgPicture.asset(iconAsset, width: 18, height: 18),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label.toUpperCase(),
                style: AppTypography.micro.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: AppTypography.buttonSmall,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
