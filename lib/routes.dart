import 'package:flutter/widgets.dart';

import 'models/rating.dart';
import 'screens/avisos_solicitante_screen.dart';
import 'screens/avisos_transportista_screen.dart';
import 'screens/ayuda_soporte_screen.dart';
import 'screens/bienvenida_screen.dart';
import 'screens/calificacion_screens.dart';
import 'screens/cancelar_servicio_screens.dart';
import 'screens/captura_dni_dorso_screen.dart';
import 'screens/captura_dni_frente_screen.dart';
import 'screens/carga_documento_vehiculo_screen.dart';
import 'screens/carga_pago_screen.dart';
import 'screens/chat_screen.dart';
import 'screens/codigo_verificacion_screen.dart';
import 'screens/comprobante_pago_screen.dart';
import 'screens/confirmacion_transportista_screen.dart';
import 'screens/confirmar_solicitud_screen.dart';
import 'screens/datos_cobro_screen.dart';
import 'screens/datos_personales_screen.dart';
import 'screens/datos_vehiculo_screen.dart';
import 'screens/detalle_servicio_screen.dart';
import 'screens/detalle_servicio_transportista_screen.dart';
import 'screens/detalle_solicitud_screen.dart';
import 'screens/documento_en_revision_screen.dart';
import 'screens/documento_rechazado_screen.dart';
import 'screens/elegir_rol_screen.dart';
import 'screens/estado_documentacion_screen.dart';
import 'screens/estado_screens.dart';
import 'screens/exito_confirmacion_screen.dart';
import 'screens/flete_confirmacion_screen.dart';
import 'screens/flete_paso1_screen.dart';
import 'screens/flete_paso2_screen.dart';
import 'screens/flete_publicado_screen.dart';
import 'screens/formulario_paso1_screen.dart';
import 'screens/formulario_paso2_screen.dart';
import 'screens/home_screen.dart';
import 'screens/identidad_verificada_ok_screen.dart';
import 'screens/listado_ofertas_screen.dart';
import 'screens/login_screen.dart';
import 'screens/mensajeria_confirmacion_screen.dart';
import 'screens/mensajeria_paso1_screen.dart';
import 'screens/mensajeria_paso2_screen.dart';
import 'screens/mensajeria_publicada_screen.dart';
import 'screens/mi_perfil_screens.dart';
import 'screens/mis_cobros_screen.dart';
import 'screens/mis_ofertas_screen.dart';
import 'screens/mis_solicitudes_screen.dart';
import 'screens/notificacion_transportista_screen.dart';
import 'screens/notificaciones_screen.dart';
import 'screens/oferta_enviada_screen.dart';
import 'screens/pago_resultado_screens.dart';
import 'screens/pago_transferencia_screen.dart';
import 'screens/perfil_transportista_screen.dart';
import 'screens/prueba_de_vida_selfie_screen.dart';
import 'screens/publicacion_activa_screen.dart';
import 'screens/reclamo_screens.dart';
import 'screens/resenas_transportista_screen.dart';
import 'screens/resumen_pago_screen.dart';
import 'screens/resumen_precio_screen.dart';
import 'screens/servicio_estado_screens.dart';
import 'screens/splash_screen.dart';
import 'screens/terminos_privacidad_screen.dart';
import 'screens/transportista_solicitudes_screen.dart';
import 'screens/verificacion_intro_screen.dart';
import 'screens/verificacion_procesando_screen.dart';
import 'screens/verificacion_rechazada_screen.dart';
import 'screens/verificando_transferencia_screen.dart';
import 'widgets/profile_menu_widgets.dart' show ProfileMode;

/// Named route paths for the app's screens.
abstract final class AppRoutes {
  static const String login = '/';
  static const String home = '/home';

  // Onboarding: splash + welcome carousel, phone verification + role
  // selection.
  static const String splash = '/splash';
  static const String bienvenida = '/bienvenida';
  static const String codigoVerificacion = '/codigo-verificacion';
  static const String elegirRol = '/elegir-rol';

  // Requester: Mudanza request flow.
  static const String formularioPaso1 = '/mudanza/paso-1';
  static const String formularioPaso2 = '/mudanza/paso-2';
  static const String resumenPrecio = '/mudanza/resumen';
  static const String publicacionActiva = '/mudanza/publicada';

  // Requester: Flete request flow.
  static const String fletePaso1 = '/flete/paso-1';
  static const String fletePaso2 = '/flete/paso-2';
  static const String fleteConfirmacion = '/flete/confirmacion';
  static const String fletePublicado = '/flete/publicado';

  // Requester: Mensajería request flow.
  static const String mensajeriaPaso1 = '/mensajeria/paso-1';
  static const String mensajeriaPaso2 = '/mensajeria/paso-2';
  static const String mensajeriaConfirmacion = '/mensajeria/confirmacion';
  static const String mensajeriaPublicada = '/mensajeria/publicada';

  // Requester: offers.
  static const String misSolicitudes = '/solicitudes';
  static const String listadoOfertas = '/ofertas';
  static const String perfilTransportista = '/ofertas/perfil';
  static const String confirmacionTransportista = '/ofertas/confirmar';
  static const String exitoConfirmacion = '/ofertas/confirmada';

  // Requester: payment.
  static const String resumenPago = '/pago/resumen';
  static const String cargaPago = '/pago/procesando';
  static const String pagoConfirmado = '/pago/confirmado';
  static const String pagoRechazado = '/pago/rechazado';
  static const String comprobantePago = '/pago/comprobante';
  static const String pagoTransferencia = '/pago/transferencia';
  static const String verificandoTransferencia =
      '/pago/transferencia/verificando';
  static const String transferenciaConfirmada =
      '/pago/transferencia/confirmada';

  // Chat.
  static const String chat = '/chat';
  static const String chatArchivado = '/chat/archivado';
  static const String reporteProblema = '/chat/reporte';

  // Reports & claims.
  static const String reclamoEnviado = '/chat/reclamo/enviado';
  static const String tuReclamo = '/chat/reclamo';
  static const String reclamoAgregarInfo = '/chat/reclamo/agregar-informacion';
  static const String reclamoResueltoSolicitante = '/reclamo/resuelto';

  // Ratings.
  static const String avisoCalificacionSolicitante = '/calificar/aviso';
  static const String avisoCalificacionTransportista =
      '/transportista/calificar/aviso';
  static const String bloqueoCalificacion = '/calificar/pendiente';

  /// Requester rates the carrier.
  static const String calificacionSolicitante = '/calificar';

  /// Carrier rates the requester.
  static const String calificacionTransportista = '/transportista/calificar';
  static const String confirmacionCalificacion = '/calificar/gracias';
  static const String perfilCalificaciones = '/transportista/calificaciones';
  static const String historialSolicitante = '/servicios';
  static const String historialTransportista = '/transportista/servicios';
  static const String detalleServicio = '/servicios/detalle';
  static const String detalleServicioTransportista =
      '/transportista/servicios/detalle';

  // Active service lifecycle (post-payment through cancellation).
  static const String servicioSolicitante = '/servicio';
  static const String servicioAsignado = '/transportista/servicio/asignado';
  static const String servicioEnCurso = '/transportista/servicio/en-curso';
  static const String servicioFinalizado = '/servicio/finalizado';
  static const String cancelarServicioSolicitante = '/servicio/cancelar';
  static const String cancelarServicioTransportista =
      '/transportista/servicio/cancelar';
  static const String servicioCancelado = '/servicio/cancelado';

  // Notifications.
  static const String avisosSolicitante = '/avisos';
  static const String avisosTransportista = '/transportista/avisos';

  // Requester: own profile ("Mi perfil").
  static const String perfilSolicitante = '/perfil';

  // Shared profile sub-screens (requester & carrier).
  static const String datosPersonales = '/perfil/datos-personales';
  static const String notificaciones = '/perfil/notificaciones';
  static const String ayudaSoporte = '/perfil/ayuda-soporte';
  static const String terminosPrivacidad = '/perfil/terminos-privacidad';
  static const String resenasTransportista = '/transportista/resenas';

  // Shared generic status / permission screens.
  static const String sinConexion = '/estado/sin-conexion';
  static const String algoSalioMal = '/estado/error';
  static const String cuentaSuspendida = '/estado/suspendida';
  static const String permisoCamara = '/estado/permiso-camara';
  static const String permisoUbicacion = '/estado/permiso-ubicacion';

  // Carrier.
  static const String transportistaSolicitudes = '/transportista';
  static const String detalleSolicitud = '/transportista/solicitud';
  static const String confirmarSolicitud = '/transportista/solicitud/tomar';
  static const String confirmacionOfertaEnviada =
      '/transportista/solicitud/enviada';
  static const String misOfertas = '/transportista/ofertas';
  static const String notificacionTransportista =
      '/transportista/notificacion';
  static const String reporteTransportista = '/transportista/reporte';
  static const String reclamoResueltoTransportista =
      '/transportista/reclamo/resuelto';

  /// Carrier's own profile ("Mi perfil").
  static const String miPerfilTransportista = '/transportista/perfil';

  // Carrier: identity & document verification.
  static const String verificacionIntro = '/transportista/verificacion';
  static const String capturaDniFrente =
      '/transportista/verificacion/dni-frente';
  static const String capturaDniDorso =
      '/transportista/verificacion/dni-dorso';
  static const String pruebaDeVidaSelfie =
      '/transportista/verificacion/selfie';
  static const String verificacionProcesando =
      '/transportista/verificacion/procesando';
  static const String identidadVerificada =
      '/transportista/verificacion/aprobada';
  static const String verificacionRechazada =
      '/transportista/verificacion/rechazada';

  // Carrier: vehicle & document verification (sub-flow B).
  static const String datosVehiculo = '/transportista/verificacion/vehiculo';
  static const String estadoDocumentacion =
      '/transportista/verificacion/documentos';
  static const String cargaSeguroVehiculo =
      '/transportista/verificacion/documentos/seguro';
  static const String documentoEnRevision =
      '/transportista/verificacion/documentos/en-revision';
  static const String documentoRechazado =
      '/transportista/verificacion/documentos/rechazado';
  static const String cargaCedulaVehiculo =
      '/transportista/verificacion/documentos/cedula';
  static const String cargaVtvVehiculo =
      '/transportista/verificacion/documentos/vtv';

  // Carrier: earnings.
  static const String misCobros = '/transportista/cobros';
  static const String datosCobro = '/transportista/cobros/datos';

  /// Route table for [MaterialApp.routes].
  static Map<String, WidgetBuilder> get table => {
    login: (_) => const LoginScreen(),
    home: (_) => const HomeScreen(),
    splash: (_) => const SplashScreen(),
    bienvenida: (_) => const BienvenidaScreen(),
    codigoVerificacion: (_) => const CodigoVerificacionScreen(),
    elegirRol: (_) => const ElegirRolScreen(),
    fletePaso1: (_) => const FletePaso1Screen(),
    fletePaso2: (_) => const FletePaso2Screen(),
    fleteConfirmacion: (_) => const FleteConfirmacionScreen(),
    fletePublicado: (_) => const FletePublicadoScreen(),
    mensajeriaPaso1: (_) => const MensajeriaPaso1Screen(),
    mensajeriaPaso2: (_) => const MensajeriaPaso2Screen(),
    mensajeriaConfirmacion: (_) => const MensajeriaConfirmacionScreen(),
    mensajeriaPublicada: (_) => const MensajeriaPublicadaScreen(),
    formularioPaso1: (_) => const FormularioPaso1Screen(),
    formularioPaso2: (_) => const FormularioPaso2Screen(),
    resumenPrecio: (_) => const ResumenPrecioScreen(),
    publicacionActiva: (_) => const PublicacionActivaScreen(),
    misSolicitudes: (_) => const MisSolicitudesScreen(),
    listadoOfertas: (_) => const ListadoOfertasScreen(),
    perfilTransportista: (_) => const PerfilTransportistaScreen(),
    confirmacionTransportista: (_) => const ConfirmacionTransportistaScreen(),
    exitoConfirmacion: (_) => const ExitoConfirmacionScreen(),
    resumenPago: (_) => const ResumenPagoScreen(),
    cargaPago: (_) => const CargaPagoScreen(),
    pagoConfirmado: (_) => const PagoConfirmadoScreen(),
    pagoRechazado: (_) => const PagoRechazadoScreen(),
    comprobantePago: (_) => const ComprobantePagoScreen(),
    pagoTransferencia: (_) => const PagoTransferenciaScreen(),
    verificandoTransferencia: (_) => const VerificandoTransferenciaScreen(),
    transferenciaConfirmada: (_) =>
        const PagoConfirmadoScreen(byTransfer: true),
    chat: (_) => const ChatScreen(),
    chatArchivado: (_) => const ChatScreen(archived: true),
    reporteProblema: (_) => const ChatScreen(openReportOnStart: true),
    reclamoEnviado: (_) => const ReporteEnviadoScreen(),
    tuReclamo: (_) => const TuReclamoScreen(),
    reclamoAgregarInfo: (_) => const AgregarInformacionScreen(),
    reclamoResueltoSolicitante: (_) =>
        const ReclamoResueltoSolicitanteScreen(),
    avisoCalificacionSolicitante: (_) => const RatingPromptHost(
      target: RatingTarget.carrier,
      child: HomeScreen(),
    ),
    avisoCalificacionTransportista: (_) => const RatingPromptHost(
      target: RatingTarget.requester,
      child: TransportistaSolicitudesScreen(),
    ),
    bloqueoCalificacion: (_) => const BloqueoCalificacionScreen(),
    calificacionSolicitante: (_) =>
        const CalificarScreen(target: RatingTarget.carrier),
    calificacionTransportista: (_) =>
        const CalificarScreen(target: RatingTarget.requester),
    confirmacionCalificacion: (_) => const ConfirmacionCalificacionScreen(),
    perfilCalificaciones: (_) => const PerfilCalificacionesScreen(),
    historialSolicitante: (_) =>
        const HistorialServiciosScreen(target: RatingTarget.carrier),
    historialTransportista: (_) =>
        const HistorialServiciosScreen(target: RatingTarget.requester),
    detalleServicio: (_) => const DetalleServicioScreen(),
    detalleServicioTransportista: (_) =>
        const DetalleServicioTransportistaScreen(),
    servicioSolicitante: (_) => const ServicioSolicitanteScreen(),
    servicioAsignado: (_) => const ServicioAsignadoScreen(),
    servicioEnCurso: (_) => const ServicioEnCursoScreen(),
    servicioFinalizado: (_) => const ServicioFinalizadoScreen(),
    cancelarServicioSolicitante: (_) =>
        const CancelarServicioScreen(role: ProfileMode.solicitante),
    cancelarServicioTransportista: (_) =>
        const CancelarServicioScreen(role: ProfileMode.transportista),
    servicioCancelado: (_) => const ServicioCanceladoScreen(),
    avisosSolicitante: (_) => const AvisosSolicitanteScreen(),
    avisosTransportista: (_) => const AvisosTransportistaScreen(),
    perfilSolicitante: (_) => const PerfilSolicitanteScreen(),
    datosPersonales: (_) => const DatosPersonalesScreen(),
    notificaciones: (_) => const NotificacionesScreen(),
    ayudaSoporte: (_) => const AyudaSoporteScreen(),
    terminosPrivacidad: (_) => const TerminosPrivacidadScreen(),
    resenasTransportista: (_) => const ResenasTransportistaScreen(),
    sinConexion: (_) => const SinConexionScreen(),
    algoSalioMal: (_) => const AlgoSalioMalScreen(),
    cuentaSuspendida: (_) => const CuentaSuspendidaScreen(),
    permisoCamara: (_) => const PermisoCamaraScreen(),
    permisoUbicacion: (_) => const PermisoUbicacionScreen(),
    transportistaSolicitudes: (_) => const TransportistaSolicitudesScreen(),
    detalleSolicitud: (_) => const DetalleSolicitudScreen(),
    confirmarSolicitud: (_) => const ConfirmarSolicitudScreen(),
    confirmacionOfertaEnviada: (_) => const OfertaEnviadaScreen(),
    misOfertas: (_) => const MisOfertasScreen(),
    notificacionTransportista: (_) => const NotificacionTransportistaScreen(),
    reporteTransportista: (_) => const ReporteTransportistaScreen(),
    reclamoResueltoTransportista: (_) =>
        const ReclamoResueltoTransportistaScreen(),
    miPerfilTransportista: (_) => const MiPerfilTransportistaScreen(),
    verificacionIntro: (_) => const VerificacionIntroScreen(),
    capturaDniFrente: (_) => const CapturaDniFrenteScreen(),
    capturaDniDorso: (_) => const CapturaDniDorsoScreen(),
    pruebaDeVidaSelfie: (_) => const PruebaDeVidaSelfieScreen(),
    verificacionProcesando: (_) => const VerificacionProcesandoScreen(),
    identidadVerificada: (_) => const IdentidadVerificadaOkScreen(),
    verificacionRechazada: (_) => const VerificacionRechazadaScreen(),
    datosVehiculo: (_) => const DatosVehiculoScreen(),
    estadoDocumentacion: (_) => const EstadoDocumentacionScreen(),
    cargaSeguroVehiculo: (_) => const CargaDocumentoVehiculoScreen(),
    documentoEnRevision: (context) => DocumentoEnRevisionScreen(
      documentTitle:
          ModalRoute.of(context)?.settings.arguments as String? ??
          'Seguro del vehículo',
    ),
    documentoRechazado: (_) => const DocumentoRechazadoScreen(),
    cargaCedulaVehiculo: (_) => const CargaDocumentoVehiculoScreen(),
    cargaVtvVehiculo: (_) => const CargaDocumentoVehiculoScreen(),
    misCobros: (_) => const MisCobrosScreen(),
    datosCobro: (_) => const DatosCobroScreen(),
  };
}
