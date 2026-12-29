# Plan para que FletesFlex funcione de verdad

**Meta de la primera versión:** Luciano publica una mudanza desde su celular, Tiago la ve
en el suyo y se ofrece, Luciano lo elige, coordinan por chat, Tiago hace el servicio y se
califican. Todo con datos guardados y sin gastar plata.

## Cómo nos dividimos

Cada uno se ocupa de **un lado de la app** de punta a punta: pantallas, servicio y base.
Así casi nunca tocan los mismos archivos.

- **Luciano: el solicitante.** Publicar, recibir ofertas, elegir, pagar.
- **Tiago: el transportista.** Verificarse, encontrar trabajos, ofrecerse, hacer el servicio.

Se encuentran en la base de datos, ya acordada en [BASE_DE_DATOS.md](BASE_DE_DATOS.md).

## Decisiones para tomar juntos

El plan asume la columna "Propuesta". Si quieren otra cosa, avisen antes de esa tarea.

| # | Pregunta | Propuesta | Antes de |
|---|---|---|---|
| D1 | ¿Quién pone el precio? Hoy la app se contradice: una pantalla dice "precio fijo, no negociable" y otra "los transportistas ofertarán". | **Precio fijo** calculado por la app. El solicitante elige por perfil, vehículo y horario. | L2 |
| D2 | ¿Cómo se calcula? | Base por tipo de servicio + extras (ayudantes, escalera, sogas). La distancia, más adelante: requiere un servicio de mapas. **Los valores los definen ustedes.** | L2 |
| D3 | ¿Cómo se paga al principio? | Transferencia con comprobante, revisada a mano. Mercado Pago, después. | L4 |
| D4 | ¿Quién aprueba documentos y pagos? | Ustedes, desde el panel de Supabase. Sin RENAPER por ahora. | T2 |
| D5 | ¿Qué pasa con la plata si se cancela? La app promete retener el pago y devolver el 50 %. | No prometerlo hasta definirlo y consultarlo con un contador o abogado. | L4 |

## Etapa 0: la base

- [x] **L0 · Login** con mail y Google, y sitio publicado en Netlify.
- [x] **L1 · Luciano: crear la base.** Todas las tablas, permisos (RLS) y buckets de
  BASE_DE_DATOS.md, el disparador que crea el perfil, y `http://localhost:5317/` en las
  direcciones permitidas de Supabase.
  *Listo cuando:* un usuario nuevo tiene su perfil y se comprobó que un usuario no puede
  leer los datos privados de otro.
- [ ] **T1 · Tiago: preparar su PC y subir fotos.** Los pasos están en
  [PARA_TIAGO.md](PARA_TIAGO.md). Después, un componente compartido para elegir una foto
  de la cámara o la galería, achicarla y mostrar la vista previa. No necesita la base.
  *Listo cuando:* funciona en Chrome y en un Android.

L1 y T1 se hacen en paralelo. **L1 desbloquea casi todo lo demás: va primero.**

## Etapa 1: del pedido a la elección

| Luciano (solicitante) | Tiago (transportista) |
|---|---|
| **L2 · Publicar** | **T2 · Verificación y vehículo** |
| **L3 · Ver ofertas y elegir** | **T3 · Ver solicitudes** |
| | **T4 · Ofrecerse** |

- [x] **L2 · Publicar una solicitud.** Primero mudanza; después flete y mensajería, con el
  mismo servicio. Los pasos juntan los datos, el resumen los muestra y "Confirmar" guarda.
  *Pantallas:* `formulario_paso1/2`, `resumen_precio`, `publicacion_activa`, `flete_*`,
  `mensajeria_*`, `home`.
  *Listo cuando:* la solicitud queda en Supabase y el precio lo calculó la base.
  *Faltan:* los montos definitivos (D2; hoy son provisorios, en la tabla `tarifas`).
- [x] **L2b · Fotos de la solicitud.** Hasta 3, con el componente de T1. Se suben después de
  publicar. Las paradas intermedias quedaron ocultas: la base todavía no las guarda.
- [x] **T2 · Verificación y vehículo.** DNI, selfie, cédula, seguro y VTV al bucket privado,
  datos del vehículo, y estado real de cada documento. Quitar la aprobación automática.
  *Pantallas:* `verificacion_*`, `captura_dni_*`, `prueba_de_vida_selfie`,
  `identidad_verificada_ok`, `datos_vehiculo`, `estado_documentacion`, `carga_*_vehiculo`,
  `documento_*`.
  *Listo cuando:* al aprobar en el panel, la app muestra al transportista como aprobado.
- [ ] **T3 · Ver solicitudes.** Lista real con filtros por tipo y zona, y el detalle sin la
  dirección exacta. Puede empezar con solicitudes cargadas a mano, sin esperar a L2.
  *Pantallas:* `transportista_solicitudes`, `detalle_solicitud`.
  *Listo cuando:* una solicitud de Luciano aparece en el celular de Tiago.
- [ ] **T4 · Ofrecerse.** Enviar y retirar una oferta, y verlas por estado.
  *Pantallas:* `confirmar_solicitud`, `oferta_enviada`, `mis_ofertas`.
  *Listo cuando:* no se puede ofertar dos veces ni sin estar aprobado.
- [x] **L3 · Ver ofertas y elegir.** Puede empezar con ofertas cargadas a mano, sin esperar a T4.
  *Pantallas:* `listado_ofertas`, `perfil_transportista`, `confirmacion_transportista`,
  `exito_confirmacion`.
  *Listo cuando:* al elegir una, las demás quedan rechazadas y se crea el servicio.
  *Se agregó* `mis_solicitudes`. "Ir a pagar" quedó oculto hasta L4, porque esas pantallas
  tienen datos bancarios inventados.

**Prueba juntos:** publicar, ofertar y elegir entre dos celulares.

## Etapa 2: hacer el servicio

- [ ] **L4 · Pago por transferencia.** Subir el comprobante y esperar la aprobación.
  Reemplazar los datos bancarios inventados y revisar lo que se promete (D5).
  *Pantallas:* `resumen_pago`, `pago_transferencia`, `verificando_transferencia`,
  `pago_resultado`, `comprobante_pago`. Ocultar el botón de Mercado Pago hasta L8.
  *Listo cuando:* al aprobar el pago en el panel, el servicio pasa a `confirmado`.
- [ ] **T5 · Avance del servicio.** Botones para pasar de confirmado a finalizado.
  *Pantallas:* lado transportista de `servicio_estado_screens`, `notificacion_transportista`.
  *Listo cuando:* no se pueden saltear pasos y el cambio queda guardado.
- [ ] **T6 · Chat** en tiempo real, con fotos, para las dos partes de un servicio.
  *Pantallas:* `chat_screen`.
  *Listo cuando:* un mensaje llega al otro celular sin recargar y nadie más lo puede leer.
- [ ] **L5 · Seguimiento y cancelación.** El solicitante ve el estado en vivo, y las dos
  partes pueden cancelar.
  *Pantallas:* lado solicitante de `servicio_estado_screens`, `cancelar_servicio_screens`.
  *Listo cuando:* un cambio de Tiago se ve en el celular de Luciano sin recargar.

`servicio_estado_screens.dart` lo usan los dos. Antes de T5 y L5, el primero que llegue lo
separa en un archivo por lado, en un pull request aparte.

**Prueba juntos:** un servicio completo, desde publicarlo hasta finalizarlo.

## Etapa 3: completar la experiencia

- [ ] **L6 · Avisos** dentro de la app, creados por la base.
  *Pantallas:* `avisos_solicitante`, `avisos_transportista`, `notificaciones`.
- [ ] **L7 · Calificaciones e historial** de los dos lados.
  *Pantallas:* `calificacion_screens`, `detalle_servicio`, `detalle_servicio_transportista`,
  `resenas_transportista`.
- [ ] **T7 · Perfiles.** Datos personales, foto y pasar de un rol al otro según lo que tenga
  la cuenta.
  *Pantallas:* `mi_perfil_screens`, `datos_personales`, `elegir_rol`, `estado_screens`.
- [ ] **T8 · Cobros del transportista.** Datos de cobro y lo ganado por servicio. Las
  transferencias las hacen ustedes a mano.
  *Pantallas:* `mis_cobros`, `datos_cobro`.
- [ ] **T9 · Reclamos** con fotos, respuesta de la otra parte y resolución desde el panel.
  *Pantallas:* `reclamo_screens`.

Con esto, la primera versión está completa.

## Etapa 4: antes de abrirla al público

- [ ] **L8 · Mercado Pago**, primero en modo de prueba. Usa una función de Supabase, porque
  el token no puede estar en la app. Mercado Pago cobra comisión en los pagos reales.
  *Pantallas:* `carga_pago`, `resumen_pago`.
- [ ] **L9 · Google abierto a todos.** Requiere una página y una política de privacidad reales.
  *Pantallas:* `terminos_privacidad`, `ayuda_soporte`.
- [ ] **T10 · App de Android.** Identificador definitivo (hoy es `com.example.fletesflex`),
  firma propia e ícono. Publicar en Google Play tiene un costo.
- [ ] **T11 · Borrar la cuenta y los documentos** cuando el usuario lo pida.
- [ ] **Los dos:** una base separada para pruebas, y revisar juntos los permisos de cada tabla.

## Cómo trabajamos

1. Una tarea a la vez, cada una en su rama.
2. Pull request al terminar. El otro la prueba y la aprueba.
3. Se marca la casilla acá, en el mismo pull request.
4. Lo que se une a `main` se publica solo en https://fletesflexapp.netlify.app.

Si uno se traba esperando al otro, carga datos a mano en Supabase y sigue.

**Para pedirle una tarea a Claude**, alcanza con esto:

> Soy Luciano. Hacé la tarea L1 de docs/PLAN.md. Antes de programar, contame en pocas
> líneas qué vas a hacer y qué necesitás de mí.
