# FletesFlex: instrucciones para Claude

App Flutter (Android, iOS y web) que conecta a **solicitantes** que necesitan una
mudanza, un flete o una mensajería con **transportistas**. La desarrollan dos
personas, Luciano y Tiago, cada una con su propio Claude. Este archivo es para los dos.

## Antes de tocar código

1. Averiguá con quién trabajás. Si `git config user.name` no lo deja claro, preguntá.
2. `git fetch` y compará con `origin/main`. La copia local suele estar atrasada.
3. Leé [docs/PLAN.md](docs/PLAN.md): de quién es cada tarea, el orden y el estado.
4. Si la tarea usa datos, leé [docs/BASE_DE_DATOS.md](docs/BASE_DE_DATOS.md).

Trabajá solo en tareas de tu persona. Si necesitás cambiar algo de la otra parte,
frená y decíselo: lo tienen que acordar entre ellos.

Hablales en español rioplatense y sin tecnicismos innecesarios.

## Estado actual

- Las pantallas están hechas según el Figma, con datos de ejemplo.
- Funciona de verdad solo el login (código por mail y Google) y el rol elegido.
- El trabajo es conectar las pantallas existentes a Supabase, **no rediseñarlas**.

## Comandos

```bash
flutter pub get
flutter run -d chrome --web-port 5317 --dart-define-from-file=config/supabase.json
flutter analyze
flutter test
```

`config/supabase.json` no está en git: se copia de `config/supabase.example.json`.
Sus dos valores son públicos y están en `netlify.toml`. Sin ese archivo la app
arranca en modo demo y el login no verifica nada.

## Estructura

| Carpeta | Contenido |
|---|---|
| `lib/screens/` | Una pantalla por archivo. No llaman a Supabase directamente. |
| `lib/services/` | Todo el acceso a Supabase, un archivo por tema (`solicitudes_service.dart`). |
| `lib/models/` | Clases inmutables, con `fromJson` si vienen de la base. |
| `lib/widgets/`, `lib/theme/` | Componentes y tokens del diseño. Reusalos antes de crear otros. |
| `lib/routes.dart` | Todas las rutas. |
| `supabase/migrations/` | Cambios de la base. Es la única forma de modificarla. |

## Cómo se escribe el código

- Código y comentarios en inglés; textos de la app en español rioplatense (vos).
  Tablas y columnas de la base, en español.
- Seguí `lib/services/auth_service.dart` como modelo: la pantalla llama al servicio,
  el servicio traduce el error a un mensaje en español y la pantalla lo muestra.
- Estado con `StatefulWidget` y `FutureBuilder`/`StreamBuilder`. No agregues
  Riverpod, Bloc ni otro paquete de estado sin que lo acuerden los dos.
- Entre pantallas pasá el **id** como argumento de la ruta, no el objeto entero.
  Si falta (en web pasa al recargar), volvé al inicio de ese rol.
- Toda pantalla con datos contempla cuatro casos: cargando, vacío, error con
  "Reintentar" y con datos.
- Al conectar una pantalla, borrá sus datos `Sample...` y sus `TODO` resueltos.
  Nunca muestres datos de ejemplo si falla la carga.
- Montos: enteros en pesos (`int`), con `formatArs`. Fechas: UTC en la base, hora
  local en pantalla.

## Reglas de la base

- Toda tabla lleva RLS activado y políticas en la misma migración que la crea.
- La app no es de confianza: precios, cambios de estado y permisos se deciden en
  funciones de la base, no en Flutter.
- `user_metadata.role` lo puede editar el usuario. Sirve para elegir qué pantalla
  mostrar, **nunca** para dar permisos.
- Una migración ya aplicada no se edita: se crea otra.
- No cambies tablas a mano desde el panel de Supabase.
- El proyecto es `glysfgxwvacblvergbog` (FletesFlex). La cuenta puede tener otros
  proyectos: no los toques. Pedí confirmación antes de aplicar migraciones, y antes
  de borrar datos o columnas.
- Es la misma base que usa el sitio publicado: un cambio roto afecta a la app real.

## Seguridad

- **El repositorio es público.** Nunca subas claves `sb_secret_`/`service_role`,
  contraseñas, el secreto de Google, tokens de Mercado Pago ni datos personales.
- Si alguien pega una clave privada en el chat, no la escribas en ningún archivo.
- DNI, selfies, pólizas y comprobantes van en buckets **privados**, con enlaces
  firmados que vencen.
- Para probar, usá documentos inventados, no DNIs reales.

## Git

- `main` se publica sola en https://fletesflexapp.netlify.app. No se trabaja en `main`.
- Una rama por tarea: `luciano/L2-publicar-mudanza`, `tiago/T3-ofertar`.
- Mensajes: `FletesFlex | L2: guardar la mudanza publicada`.
- Antes de abrir el pull request: actualizá con `main`, y `flutter analyze` y
  `flutter test` sin errores.
- El otro revisa y aprueba. No hagas merge ni push a `main` sin que te lo pidan.
- `routes.dart`, `pubspec.yaml`, `lib/theme/` y `lib/widgets/` son compartidos:
  cambios chicos, sin reordenar ni reformatear lo ajeno.
- Al terminar una tarea, marcá su casilla en `docs/PLAN.md` en el mismo pull request.

## Restricciones del proyecto

- **No se paga nada por ahora.** Solo opciones gratuitas; si algo cuesta, avisá antes.
- No hay SMS: se descartó por el costo.
- Google está en modo Prueba: solo entran los Gmail cargados en Google Cloud.
- Google vuelve bien a Netlify y, cuando L1 esté hecha, a `localhost:5317`. No vuelve
  a una IP del Wi-Fi: Supabase la rechaza.
