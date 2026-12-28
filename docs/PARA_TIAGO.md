# Para Tiago: cómo arrancar

Luciano dejó el login funcionando y el sitio publicado. Vos te ocupás del **lado del
transportista**: verificarse, ver solicitudes, ofrecerse, hacer el servicio y cobrar. El
reparto completo está en [PLAN.md](PLAN.md).

## 1. Lo que te tiene que dar Luciano

- Acceso para escribir en el repositorio de GitHub, si tu usuario todavía no lo tiene.
- Una invitación al proyecto FletesFlex de Supabase.
- Tu Gmail cargado como usuario de prueba en Google Cloud, para entrar con Google.

Las contraseñas no hacen falta: que no te las pase.

## 2. Pasale esto a tu Claude

Instalá Git, [Flutter](https://docs.flutter.dev/get-started/install) y Claude Code. Abrí
Claude en la carpeta donde quieras tener el proyecto y pegá:

> Soy Tiago y trabajo con Luciano en FletesFlex. Ayudame a preparar mi PC:
>
> 1. Cloná https://github.com/Fletesflex/fletesflex-vsc.git. Si ya lo tengo, actualizalo
>    sin perder cambios míos.
> 2. Leé CLAUDE.md, docs/PLAN.md y docs/BASE_DE_DATOS.md. Son las reglas del proyecto.
> 3. Revisá con `flutter doctor` que tenga todo, con un Flutter que cumpla la versión de
>    Dart que pide pubspec.yaml.
> 4. Configurá mi nombre y mi mail de Git en este repositorio, preguntándomelos.
> 5. Creá config/supabase.json a partir de config/supabase.example.json, con los dos
>    valores públicos que están en netlify.toml.
> 6. Corré `flutter pub get`, `flutter analyze` y `flutter test`, y abrí la app en Chrome
>    con el comando de CLAUDE.md.
>
> No cambies código todavía. Al final contame qué quedó andando y qué falta.

**Está listo cuando** entrás a la app con el código que te llega por mail.

## 3. Tu primera tarea

> Soy Tiago. Hacé la tarea T1 de docs/PLAN.md: el componente para elegir fotos. Antes de
> programar, contame en pocas líneas qué vas a hacer y qué necesitás de mí.

Para las siguientes, cambiá el número: T2, T3, T4... **T2 y las demás necesitan que L1
esté terminada**; fijate si está marcada en el plan.

## 4. Todos los días

Al empezar:

> Soy Tiago. Traé los últimos cambios de main y decime qué tareas mías puedo hacer ahora.

Al terminar una tarea:

> Revisá mis cambios, corré el análisis y los tests, marcá la tarea en docs/PLAN.md y abrí
> un pull request para que lo revise Luciano. No lo unas a main.

## 5. Cuidados

- **El repositorio es público.** No subas contraseñas ni fotos de documentos reales.
- Lo que se une a `main` se publica solo. Por eso cada tarea va en su rama.
- Los dos usan la misma base: antes de aplicar un cambio en Supabase, avisale a Luciano.
- Si tu Claude quiere cambiar algo del lado del solicitante o de BASE_DE_DATOS.md,
  hablalo primero con Luciano.
