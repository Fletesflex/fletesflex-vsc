# Base de datos: el acuerdo entre las dos partes

Es lo que permite trabajar en paralelo: Luciano y Tiago programan contra estos nombres
y estados aunque el otro no haya terminado. **Para cambiar algo de acá, lo acuerdan los
dos** y se actualiza este archivo en el mismo pull request.

Las tablas, los permisos y los buckets los crea la migración `base_inicial` (L1). Las
funciones las agrega cada tarea.

## Recorrido principal

```
solicitud publicada → ofertas → el solicitante elige una → servicio
   → pago aprobado → en camino → en curso → finalizado → calificaciones
```

| Qué | Estados |
|---|---|
| `solicitudes.estado` | `publicada` → `asignada`, o `cancelada` / `vencida` |
| `ofertas.estado` | `pendiente` → `elegida` / `rechazada` / `retirada` |
| `servicios.estado` | `pendiente_pago` → `confirmado` → `en_camino` → `en_curso` → `finalizado`, o `cancelado` |
| `pagos.estado` | `pendiente` → `en_revision` → `aprobado` / `rechazado`; `devuelto` |
| `transportistas.verificacion` y `documentos.estado` | `sin_iniciar` (solo transportistas), `en_revision`, `aprobado`, `rechazado` |

Un reclamo no cambia el estado del servicio: vive en su propia tabla.

## Tablas

Todas llevan `creado_en timestamptz default now()`. Salvo que se aclare, `id` es `uuid`.

### Personas

| Tabla | Columnas | Quién la lee |
|---|---|---|
| `perfiles` | `id` (= `auth.users.id`), `nombre`, `foto_path`, `promedio`, `cantidad_calificaciones` | Cualquier usuario con sesión |
| `datos_privados` | `id` (= perfil), `apellido`, `telefono` | Solo su dueño |
| `transportistas` | `id` (= perfil), `verificacion`, `motivo_rechazo`, `en_servicio`, `trabajos_completados` | Cualquier usuario con sesión, salvo `motivo_rechazo` |
| `vehiculos` | `transportista_id`, `tipo`, `modelo`, `patente`, `volumen_m3`, `carga_kg`, `equipo text[]`, `fotos text[]` | Cualquier usuario con sesión, salvo `patente` |
| `documentos` | `transportista_id`, `tipo` (`dni_frente`, `dni_dorso`, `selfie`, `cedula`, `seguro`, `vtv`), `archivo_path`, `estado`, `motivo_rechazo`, `vence_el` | Solo su dueño |
| `datos_cobro` | `transportista_id`, `titular`, `cuil`, `cbu_alias` | Solo su dueño |

Un disparador crea `perfiles` y `datos_privados` al registrarse. RLS protege filas, no
columnas: los "salvo" se resuelven quitando el permiso de lectura sobre esa columna, y
el dueño la obtiene con una función.

### Pedidos

| Tabla | Columnas | Quién la lee |
|---|---|---|
| `solicitudes` | `numero` (el "#9482"), `solicitante_id`, `tipo` (`mudanza`, `flete`, `mensajeria`), `estado`, `fecha`, `franja`, `lo_antes_posible`, `origen_zona`, `destino_zona`, `precio`, `necesidades text[]`, `detalle jsonb`, `fotos text[]` | Su dueño; los transportistas aprobados si está `publicada`; y quien haya ofertado |
| `solicitud_direcciones` | `solicitud_id`, `origen`, `origen_detalle`, `destino`, `destino_detalle` | Su dueño y el transportista **elegido** |
| `ofertas` | `solicitud_id`, `transportista_id`, `precio`, `llegada`, `nota`, `estado` | El transportista que la hizo y el dueño de la solicitud |

La dirección exacta va aparte para que un transportista vea solo la zona hasta que lo
elijan. `ofertas` es única por `solicitud_id` + `transportista_id`.

### Servicio

| Tabla | Columnas | Quién la lee |
|---|---|---|
| `servicios` | `solicitud_id` (único), `oferta_id`, `solicitante_id`, `transportista_id`, `precio`, `estado`, `cancelado_por`, `motivo_cancelacion`, `comentario_cancelacion` | Las dos partes |
| `servicio_historial` | `servicio_id`, `estado` | Las dos partes |
| `pagos` | `servicio_id`, `metodo` (`transferencia`, `mercado_pago`), `monto`, `estado`, `comprobante_path`, `referencia_externa` | Solo quien pagó |
| `mensajes` | `servicio_id`, `autor_id`, `texto`, `foto_path`, `leido_en` | Las dos partes |
| `calificaciones` | `servicio_id`, `autor_id`, `destinatario_id`, `estrellas` (1 a 5), `etiquetas text[]`, `comentario` | Cualquier usuario con sesión |
| `reclamos` | `numero`, `servicio_id`, `autor_id`, `motivo`, `descripcion`, `fotos text[]`, `estado` (`abierto`, `resuelto`), `resolucion` | Las dos partes |
| `reclamo_aportes` | `reclamo_id`, `autor_id`, `texto`, `fotos text[]` | Las dos partes |
| `avisos` | `usuario_id`, `tipo`, `titulo`, `cuerpo`, `solicitud_id`, `servicio_id`, `leido_en` | Solo su dueño |

`calificaciones` es única por `servicio_id` + `autor_id`.

## Funciones

La app **no** escribe directamente en `ofertas`, `servicios`, `pagos` ni `avisos`: llama
a estas funciones, que controlan quién es el usuario (`auth.uid()`) y si el paso es válido.

| Función | Quién la llama | La hace | Qué hace |
|---|---|---|---|
| `cotizar_solicitud(tipo, necesidades)` | Solicitante | L2 | Devuelve el precio según la tabla `tarifas` |
| `publicar_solicitud(datos jsonb)` | Solicitante | L2 | Calcula el precio, y guarda la solicitud y las direcciones. Falla si no coincide con `precio_visto` |
| `guardar_fotos_solicitud(solicitud_id, fotos)` | Su dueño | L2b | Registra hasta 5 archivos ya subidos a `solicitudes/{solicitud_id}/` |
| `cancelar_solicitud(solicitud_id)` | Su dueño | L2 | Solo si está `publicada` |
| `enviar_oferta(solicitud_id, llegada, nota)` | Transportista aprobado | T4 | Copia el precio de la solicitud; no permite ofertar en una propia |
| `retirar_oferta(oferta_id)` | Su autor | T4 | Solo si está `pendiente` |
| `elegir_oferta(oferta_id)` | Dueño de la solicitud | L3 | En un solo paso: elige una, rechaza el resto y crea el servicio |
| `informar_transferencia(servicio_id, comprobante_path)` | Solicitante | L4 | Deja el pago `en_revision` |
| `avanzar_servicio(servicio_id)` | Transportista del servicio | T5 | `confirmado` → `en_camino` → `en_curso` → `finalizado`, sin saltear pasos |
| `cancelar_servicio(servicio_id, motivo, comentario)` | Cualquiera de las dos partes | L5 | Solo antes de `en_curso` |
| `calificar(servicio_id, estrellas, etiquetas, comentario)` | Cualquiera de las dos partes | L7 | Solo si está `finalizado`; actualiza el promedio |

`tarifas` (`concepto`, `monto`) tiene los precios: `base_<tipo>` y `extra_<necesidad>`. Los
usuarios la leen; los montos se cambian desde el Table Editor.

El formato de `datos` está en `supabase/pruebas/solicitud_ejemplo.json`. Queda así en
`solicitudes`, que es lo que ve el transportista:

- `franja`: `manana`, `tarde` o `noche`. `necesidades`: `ayudantes`, `escalera`, `sogas`
  (solo mudanza).
- `detalle` en mudanza y flete: `{ objetos: [{ nombre, tamano, cantidad }] }`, con `tamano`
  `chico`, `mediano` o `grande`.
- `detalle` en mensajería: `{ paquete, peso_kg, instrucciones }`, con `paquete`
  `documentos`, `cajaChica`, `bolsaMochila` u `otro`.

En `vehiculos`, el perfil que ve el solicitante espera estos códigos (los guarda T2):
`tipo` `camioneta`, `camion_chico`, `camion_grande` o `utilitario`; `equipo` `ayudantes`,
`sogas`, `escalera` y `mantas`. `fotos` son rutas del bucket `vehiculos`.

Las funciones con `security definer` llevan `set search_path = ''`, verifican
`auth.uid()` y no se pueden ejecutar sin sesión.

Los avisos los crean disparadores de la base (L6), no la app. Otro disparador (L4) pasa el
servicio a `confirmado` cuando su pago queda `aprobado` desde el panel.

### Dos trampas conocidas

- **Políticas que se consultan entre sí.** Si la de `solicitudes` mira `ofertas` y la de
  `ofertas` mira `solicitudes`, Postgres falla por recursión infinita. Esas consultas van en
  funciones auxiliares `security definer`.
- **Columnas ocultas.** En las tablas con columnas sin permiso (`transportistas`,
  `vehiculos`), `select()` sin lista falla: hay que nombrar las columnas.

## Archivos

| Bucket | Acceso | Ruta |
|---|---|---|
| `fotos-perfil` | Público | `{usuario_id}/...` |
| `vehiculos` | Público | `{usuario_id}/...` |
| `documentos` | Privado, solo su dueño | `{usuario_id}/...` |
| `solicitudes` | Privado, quien puede ver la solicitud | `{solicitud_id}/...` |
| `servicios` | Privado, las dos partes (chat y reclamos) | `{servicio_id}/...` |
| `comprobantes` | Privado, quien pagó | `{servicio_id}/...` |

## Cómo se cambia la base

1. `npx supabase migration new nombre_del_cambio` y escribir el SQL en ese archivo.
2. Probarlo sin tocar la base real: en `supabase/pruebas`, `npm install` la primera vez y
   después `npm test`. Aplica todas las migraciones en memoria y comprueba los permisos.
   Si agregás una tabla o una función, agregá también su prueba.
   Cada migración otorga sus permisos (`grant`): por defecto la app no puede leer nada.
3. Pull request, y que el otro lo revise.
4. Ya en `main`, el autor avisa y lo aplica: primero `npx supabase db push --remote --dry-run`
   y después `npx supabase db push --remote`.

No apliquen migraciones los dos a la vez.
