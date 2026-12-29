import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:image_picker/image_picker.dart';

import '../models/verificacion.dart';
import '../routes.dart';
import '../services/verificacion_service.dart';
import '../theme/theme.dart';
import '../utils/photo_picker.dart';
import '../widgets/widgets.dart';

/// Upload screen for one of the vehicle documents (seguro, cédula o VTV),
/// chosen by the [TipoDocumento] passed as the route argument — generic
/// version of what used to be `CargaSeguroVehiculoScreen` and
/// `CargaCedulaVehiculoScreen`, reusing the Figma "carga-seguro-vehiculo"
/// layout (file neRKyJz313WM7CEdoZdgGl, node 23:156) for all three.
class CargaDocumentoVehiculoScreen extends StatefulWidget {
  const CargaDocumentoVehiculoScreen({super.key});

  @override
  State<CargaDocumentoVehiculoScreen> createState() =>
      _CargaDocumentoVehiculoScreenState();
}

class _CargaDocumentoVehiculoScreenState
    extends State<CargaDocumentoVehiculoScreen> {
  TipoDocumento? _tipo;
  Documento? _documento;
  bool _loadingDoc = true;
  bool _uploading = false;
  String? _loadError;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_tipo != null) return;
    final argument = ModalRoute.of(context)?.settings.arguments;
    _tipo = argument is TipoDocumento ? argument : TipoDocumento.seguro;
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loadingDoc = true;
      _loadError = null;
    });
    try {
      final documentos = await VerificacionService.myDocumentos();
      Documento? found;
      for (final documento in documentos) {
        if (documento.tipo == _tipo) found = documento;
      }
      if (!mounted) return;
      setState(() {
        _documento = found;
        _loadingDoc = false;
      });
    } on VerificacionFailure catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = error.message;
        _loadingDoc = false;
      });
    }
  }

  Future<void> _pickAndUpload(ImageSource source) async {
    if (_uploading) return;
    final photo = await pickAndResizePhoto(source);
    if (photo == null || !mounted) return;
    setState(() => _uploading = true);
    try {
      await VerificacionService.uploadDocumento(_tipo!, photo);
      if (!mounted) return;
      await _load();
    } on VerificacionFailure catch (error) {
      if (!mounted) return;
      showFormMessage(context, error.message);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  void _handleSubmit() {
    Navigator.of(context).pushReplacementNamed(
      AppRoutes.documentoEnRevision,
      arguments: _title,
    );
  }

  String get _title => switch (_tipo!) {
    TipoDocumento.seguro => 'Seguro del vehículo',
    TipoDocumento.cedula => 'Cédula del vehículo',
    TipoDocumento.vtv => 'VTV / RTO',
    _ => 'Documento',
  };

  String get _description => switch (_tipo!) {
    TipoDocumento.seguro =>
      'Subí una foto clara de tu póliza de seguro vigente. Asegurate de '
          'que se vean bien los datos del vehículo y la fecha de '
          'vencimiento.',
    TipoDocumento.cedula =>
      'Subí una foto clara de la cédula verde o azul del vehículo. '
          'Asegurate de que se vean todos los datos y que esté vigente.',
    TipoDocumento.vtv =>
      'Subí una foto clara de la VTV o RTO vigente del vehículo.',
    _ => '',
  };

  DocumentStatus get _status {
    final documento = _documento;
    if (documento == null) return DocumentStatus.pending;
    return switch (documento.estado) {
      EstadoVerificacion.aprobado => DocumentStatus.approved,
      EstadoVerificacion.rechazado => DocumentStatus.rejected,
      EstadoVerificacion.enRevision => DocumentStatus.inReview,
      EstadoVerificacion.sinIniciar => DocumentStatus.pending,
    };
  }

  @override
  Widget build(BuildContext context) {
    if (_tipo == null || _loadingDoc) {
      return const AppPage(
        children: [
          SizedBox(
            height: 240,
            child: Center(child: CircularProgressIndicator()),
          ),
        ],
      );
    }
    if (_loadError != null) {
      return AppPage(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
            child: Column(
              children: [
                Text(
                  _loadError!,
                  style: AppTypography.body,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.sm),
                TextLinkButton(label: 'Reintentar', onPressed: _load),
              ],
            ),
          ),
        ],
      );
    }
    return AppPage(
      header: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          children: [
            CircleIconButton(
              iconAsset: 'assets/icons/arrow_left_sm.svg',
              onTap: () => Navigator.of(context).maybePop(),
            ),
            Expanded(
              child: Text(
                _title,
                style: AppTypography.appBarTitle,
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(width: 40),
          ],
        ),
      ),
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PrimaryButton(
            label: 'Guardar y enviar a revisión',
            onPressed: _documento == null ? null : _handleSubmit,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Nuestro equipo revisa los documentos en hasta 24 hs hábiles.',
            style: AppTypography.helper,
            textAlign: TextAlign.center,
          ),
        ],
      ),
      children: [
        Container(
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: BoxDecoration(
            color: AppColors.iconSurface,
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          child: Row(
            children: [
              Text(
                'Estado del documento:',
                style: AppTypography.itemTitle.copyWith(
                  color: AppColors.warning,
                ),
              ),
              const Spacer(),
              DocumentStatusChip(
                status: _status,
                uppercase: true,
                bordered: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sectionGap),
        Text(_description, style: AppTypography.sectionSubtitle.copyWith(height: 1.5)),
        if (_documento?.motivoRechazo case final motivo?) ...[
          const SizedBox(height: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: AppColors.dangerSurface,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Text(
              'Motivo del rechazo: $motivo',
              style: AppTypography.body.copyWith(
                fontSize: 13,
                color: AppColors.danger,
              ),
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.sectionGap),
        if (_uploading)
          const SizedBox(
            height: 160,
            child: Center(child: CircularProgressIndicator()),
          )
        else
          _UploadDropzone(
            onTakePhoto: () => _pickAndUpload(ImageSource.camera),
            onPickFromGallery: () => _pickAndUpload(ImageSource.gallery),
          ),
        if (_documento != null) ...[
          const SizedBox(height: AppSpacing.sectionGap),
          Text('Documento actual', style: AppTypography.groupTitle),
          const SizedBox(height: AppSpacing.xs),
          UploadedFileCard(
            fileName: _documento!.archivoPath.split('/').last,
            metaLines: const ['Ya subido, pendiente de revisión'],
            badgeIconAsset: 'assets/icons/check_sm.svg',
            badgeColor: AppColors.success,
          ),
        ],
      ],
    );
  }
}

class _UploadDropzone extends StatelessWidget {
  const _UploadDropzone({
    required this.onTakePhoto,
    required this.onPickFromGallery,
  });

  final VoidCallback onTakePhoto;
  final VoidCallback onPickFromGallery;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: const DashedBorderPainter(
        color: AppColors.accent,
        radius: AppRadius.xl,
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          children: [
            Container(
              width: 64,
              height: 64,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.iconSurface,
                borderRadius: BorderRadius.circular(32),
              ),
              child: SvgPicture.asset(
                'assets/icons/camera.svg',
                width: 28,
                height: 28,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: _DropzoneButton(
                    label: 'Sacar foto',
                    iconAsset: 'assets/icons/camera.svg',
                    filled: true,
                    onTap: onTakePhoto,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _DropzoneButton(
                    label: 'Elegir de galería',
                    iconAsset: 'assets/icons/image.svg',
                    filled: false,
                    onTap: onPickFromGallery,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'JPG o PNG — máx. 10 MB',
              style: AppTypography.helper,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _DropzoneButton extends StatelessWidget {
  const _DropzoneButton({
    required this.label,
    required this.iconAsset,
    required this.filled,
    required this.onTap,
  });

  final String label;
  final String iconAsset;
  final bool filled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: filled ? AppColors.iconSurface : AppColors.surface,
          border: filled
              ? null
              : Border.all(color: AppColors.border, width: 1.5),
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            SvgPicture.asset(iconAsset, width: 16, height: 16),
            const SizedBox(width: AppSpacing.xs),
            Flexible(
              child: Text(
                label,
                style: AppTypography.featureLabel,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
