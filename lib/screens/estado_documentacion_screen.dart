import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../models/verificacion.dart';
import '../routes.dart';
import '../services/verificacion_service.dart';
import '../theme/theme.dart';
import '../widgets/widgets.dart';

/// Document-hub screen listing the carrier's four verification requirements
/// and their review status. Implemented from the Figma
/// "estado-documentacion" design (file neRKyJz313WM7CEdoZdgGl, node 23:4),
/// reusing the tokens in `lib/theme/` and [DocumentStatusCard].
class EstadoDocumentacionScreen extends StatefulWidget {
  const EstadoDocumentacionScreen({super.key});

  @override
  State<EstadoDocumentacionScreen> createState() =>
      _EstadoDocumentacionScreenState();
}

class _EstadoDocumentacionScreenState
    extends State<EstadoDocumentacionScreen> {
  late Future<(Transportista, List<Documento>)> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<(Transportista, List<Documento>)> _load() async {
    final transportista = await VerificacionService.myTransportista();
    final documentos = await VerificacionService.myDocumentos();
    return (transportista, documentos);
  }

  void _retry() => setState(() => _future = _load());

  DocumentStatus? _statusOf(List<Documento> docs, TipoDocumento tipo) {
    for (final doc in docs) {
      if (doc.tipo == tipo) {
        return switch (doc.estado) {
          EstadoVerificacion.aprobado => DocumentStatus.approved,
          EstadoVerificacion.rechazado => DocumentStatus.rejected,
          EstadoVerificacion.enRevision => DocumentStatus.inReview,
          EstadoVerificacion.sinIniciar => DocumentStatus.pending,
        };
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      header: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          children: [
            CircleIconButton(
              iconAsset: 'assets/icons/chevron_left_sm.svg',
              onTap: () => Navigator.of(context).maybePop(),
            ),
            Expanded(
              child: Text(
                'Verificación de cuenta',
                style: AppTypography.pageTitle,
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(width: 40),
          ],
        ),
      ),
      bottom: const CarrierNavBar(current: CarrierTab.verificacion),
      elevatedBottom: false,
      bodyPadding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      children: [
        Text(
          'Tu verificación',
          style: AppTypography.display.copyWith(fontSize: 28),
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          'Completá los requisitos para poder salir a la calle a hacer fletes.',
          style: AppTypography.sectionSubtitle,
        ),
        const SizedBox(height: AppSpacing.xs),
        FutureBuilder<(Transportista, List<Documento>)>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            if (snapshot.hasError) {
              final message = snapshot.error is VerificacionFailure
                  ? (snapshot.error! as VerificacionFailure).message
                  : 'No pudimos cargar tu verificación.';
              return Padding(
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
              );
            }
            final (transportista, documentos) = snapshot.data!;
            final identidadDocs = [
              TipoDocumento.dniFrente,
              TipoDocumento.dniDorso,
              TipoDocumento.selfie,
            ].map((tipo) => _statusOf(documentos, tipo)).toList();
            final identidadStatus = identidadDocs.contains(null)
                ? DocumentStatus.pending
                : identidadDocs.contains(DocumentStatus.rejected)
                ? DocumentStatus.rejected
                : identidadDocs.every((s) => s == DocumentStatus.approved)
                ? DocumentStatus.approved
                : DocumentStatus.inReview;
            final seguroStatus =
                _statusOf(documentos, TipoDocumento.seguro) ??
                DocumentStatus.pending;
            final vtvStatus =
                _statusOf(documentos, TipoDocumento.vtv) ??
                DocumentStatus.pending;
            final cedulaStatus =
                _statusOf(documentos, TipoDocumento.cedula) ??
                DocumentStatus.pending;
            final completed = [
              identidadStatus,
              seguroStatus,
              vtvStatus,
              cedulaStatus,
            ].where((s) => s == DocumentStatus.approved).length;
            final aprobado =
                transportista.verificacion == EstadoVerificacion.aprobado;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _ProgressBar(completed: completed, total: 4),
                const SizedBox(height: AppSpacing.lg),
                DocumentStatusCard(
                  iconAsset: 'assets/icons/user_sm.svg',
                  title: 'Identidad',
                  subtitle: switch (identidadStatus) {
                    DocumentStatus.approved => 'DNI + Selfie verificados',
                    DocumentStatus.rejected => 'Revisá el motivo del rechazo',
                    DocumentStatus.inReview => 'DNI + Selfie en revisión',
                    DocumentStatus.pending => 'Subí tu DNI y una selfie',
                  },
                  status: identidadStatus,
                  onTap: identidadStatus == DocumentStatus.pending
                      ? () => Navigator.of(
                          context,
                        ).pushNamed(AppRoutes.verificacionIntro)
                      : null,
                ),
                const SizedBox(height: 14),
                DocumentStatusCard(
                  iconAsset: 'assets/icons/shield_check.svg',
                  title: 'Seguro del vehículo',
                  subtitle: 'Póliza vigente obligatoria',
                  status: seguroStatus,
                  onTap: () => Navigator.of(context).pushNamed(
                    AppRoutes.cargaSeguroVehiculo,
                    arguments: TipoDocumento.seguro,
                  ),
                ),
                const SizedBox(height: 14),
                DocumentStatusCard(
                  iconAsset: 'assets/icons/truck.svg',
                  title: 'VTV / RTO',
                  subtitle: 'Verificación técnica vehicular',
                  status: vtvStatus,
                  onTap: () => Navigator.of(context).pushNamed(
                    AppRoutes.cargaVtvVehiculo,
                    arguments: TipoDocumento.vtv,
                  ),
                ),
                const SizedBox(height: 14),
                DocumentStatusCard(
                  iconAsset: 'assets/icons/file_text.svg',
                  title: 'Cédula verde o azul',
                  subtitle: 'Titularidad del vehículo',
                  status: cedulaStatus,
                  onTap: () => Navigator.of(context).pushNamed(
                    AppRoutes.cargaCedulaVehiculo,
                    arguments: TipoDocumento.cedula,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    border: Border.all(color: AppColors.border),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.iconSurface,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: SvgPicture.asset(
                          'assets/icons/clock.svg',
                          width: 16,
                          height: 16,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            style: AppTypography.cardDescription.copyWith(
                              height: 1.5,
                            ),
                            children: const [
                              TextSpan(
                                text:
                                    'La revisión de los papeles del vehículo la '
                                    'hace nuestro equipo y puede demorar hasta ',
                              ),
                              TextSpan(
                                text: '24 horas hábiles',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                              TextSpan(text: '.'),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.iconSurface.withValues(alpha: 0.25),
                    border: Border.all(color: AppColors.accent, width: 1.5),
                    borderRadius: BorderRadius.circular(AppRadius.xl),
                  ),
                  child: Opacity(
                    opacity: aprobado ? 1 : 0.7,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SvgPicture.asset(
                              'assets/icons/rocket.svg',
                              width: 20,
                              height: 20,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Expanded(
                              child: Text(
                                aprobado
                                    ? '¡Ya podés empezar a tomar solicitudes!'
                                    : 'Todavía no podés tomar solicitudes',
                                style: AppTypography.cardHeading,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          aprobado
                              ? 'Tu cuenta está aprobada. ¡A salir a trabajar!'
                              : 'Completá todos los documentos para activar '
                                    'tu cuenta y comenzar a recibir fletes en '
                                    'tu zona.',
                          style: AppTypography.cardDescription.copyWith(
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.completed, required this.total});

  final int completed;
  final int total;

  @override
  Widget build(BuildContext context) {
    final fraction = completed / total;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Progreso: ${(fraction * 100).round()}%',
              style: AppTypography.caps.copyWith(color: AppColors.textPrimary),
            ),
            Text(
              '$completed de $total aprobados',
              style: AppTypography.micro.copyWith(fontSize: 12),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          child: LinearProgressIndicator(
            value: fraction,
            minHeight: 6,
            backgroundColor: AppColors.border,
            valueColor: const AlwaysStoppedAnimation(AppColors.accent),
          ),
        ),
      ],
    );
  }
}
