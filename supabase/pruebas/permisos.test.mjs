// Aplica todas las migraciones en un Postgres en memoria y comprueba quién puede
// leer y escribir cada cosa. Uso: npm install && npm test (en esta carpeta).
import { PGlite } from '@electric-sql/pglite';
import assert from 'node:assert/strict';
import { readFileSync, readdirSync } from 'node:fs';
import { before, test } from 'node:test';

const uid = (n) => `00000000-0000-4000-8000-00000000000${n}`;
const LUCIA = uid(1); // solicitante
const CARLOS = uid(2); // transportista aprobado y elegido
const JORGE = uid(3); // transportista aprobado que ofertó y no fue elegido
const PEDRO = uid(4); // transportista sin aprobar
const PREVIO = uid(5); // cuenta anterior a la migración
const PUBLICADA = uid(6);
const ASIGNADA = uid(7);
const SERVICIO = uid(8);

let db;
const read = (path) => readFileSync(new URL(path, import.meta.url), 'utf8');

/** Corre una consulta como lo haría la app con la sesión de [user]. */
async function as(user, sql) {
  return db.transaction(async (tx) => {
    await tx.query(`select set_config('request.jwt.claim.sub', $1, true)`, [user ?? '']);
    await tx.exec(`set local role ${user ? 'authenticated' : 'anon'}`);
    return tx.query(sql);
  });
}
const count = async (user, from) =>
  Number((await as(user, `select count(*) as n from ${from}`)).rows[0].n);
const denied = (user, sql) =>
  assert.rejects(as(user, sql), /permission denied|row-level security/, sql);

before(async () => {
  db = new PGlite();
  await db.exec(read('supabase_minimo.sql'));
  await db.exec(`insert into auth.users values
    ('${PREVIO}', 'x@x.com', '{"full_name": "Ana Paz"}')`);
  const folder = new URL('../migrations/', import.meta.url);
  for (const file of readdirSync(folder).filter((f) => f.endsWith('.sql')).sort()) {
    await db.exec(read(`../migrations/${file}`));
  }
  await db.exec(`
    insert into auth.users values
      ('${LUCIA}', 'l@x.com', '{"full_name": "Lucía Ruiz Díaz"}'),
      ('${CARLOS}', 'c@x.com', '{}'), ('${JORGE}', 'j@x.com', null),
      ('${PEDRO}', 'p@x.com', '{}');
    insert into public.transportistas (id, verificacion, motivo_rechazo) values
      ('${CARLOS}', 'aprobado', null), ('${JORGE}', 'aprobado', null),
      ('${PEDRO}', 'rechazado', 'foto borrosa');
    insert into public.vehiculos (transportista_id, tipo, patente)
      values ('${CARLOS}', 'furgon', 'AB123CD');
    insert into public.documentos (transportista_id, tipo, archivo_path, estado)
      values ('${CARLOS}', 'seguro', '${CARLOS}/1.jpg', 'aprobado');
    insert into public.datos_cobro values ('${CARLOS}', 'Carlos', '20', 'alias');
    insert into public.solicitudes
      (id, solicitante_id, tipo, estado, fecha, origen_zona, destino_zona, precio)
    values
      ('${PUBLICADA}', '${LUCIA}', 'flete', 'publicada', '2027-01-10', 'A', 'B', 100),
      ('${ASIGNADA}', '${LUCIA}', 'mudanza', 'asignada', '2027-01-10', 'A', 'B', 100);
    insert into public.solicitud_direcciones (solicitud_id, origen, destino) values
      ('${PUBLICADA}', 'Calle 1', 'Calle 2'), ('${ASIGNADA}', 'Calle 3', 'Calle 4');
    insert into public.ofertas (id, solicitud_id, transportista_id, precio, estado) values
      ('${uid(1)}', '${ASIGNADA}', '${CARLOS}', 100, 'elegida'),
      ('${uid(2)}', '${ASIGNADA}', '${JORGE}', 100, 'rechazada');
    insert into public.servicios
      (id, solicitud_id, oferta_id, solicitante_id, transportista_id, precio)
      values ('${SERVICIO}', '${ASIGNADA}', '${uid(1)}', '${LUCIA}', '${CARLOS}', 100);
    insert into public.pagos (servicio_id, metodo, monto)
      values ('${SERVICIO}', 'transferencia', 100);
    insert into public.avisos (usuario_id, tipo, titulo) values ('${LUCIA}', 'x', 'x');
  `);
});

test('todas las tablas tienen RLS y al menos una política', async () => {
  const { rows } = await db.query(`
    select c.relname from pg_class c
    where c.relnamespace = 'public'::regnamespace and c.relkind = 'r'
      and (not c.relrowsecurity
           or not exists (select 1 from pg_policy p where p.polrelid = c.oid))`);
  assert.deepEqual(rows, []);
});

test('sin sesión no se lee ninguna tabla ni se usan funciones', async () => {
  const { rows } = await db.query(
    `select relname from pg_class where relnamespace = 'public'::regnamespace and relkind = 'r'`);
  assert.equal(rows.length, 18);
  for (const { relname } of rows) await denied(null, `select * from public.${relname}`);
  await denied(null, 'select * from public.mi_vehiculo()');
});

test('el registro crea el perfil y separa el apellido', async () => {
  const { rows } = await db.query(`select p.nombre, d.apellido from public.perfiles p
    join public.datos_privados d using (id) where id in ('${LUCIA}', '${JORGE}', '${PREVIO}')
    order by id`);
  assert.deepEqual(rows.map((r) => [r.nombre, r.apellido]),
    [['Lucía', 'Ruiz Díaz'], ['', ''], ['Ana', '']]);
});

test('los datos privados solo los ve y edita su dueño', async () => {
  assert.equal(await count(LUCIA, 'public.datos_privados'), 1);
  for (const table of ['documentos', 'datos_cobro']) {
    assert.equal(await count(CARLOS, `public.${table}`), 1);
    assert.equal(await count(JORGE, `public.${table}`), 0);
  }
  const other = await as(JORGE,
    `update public.datos_privados set telefono = '1' where id = '${LUCIA}'`);
  assert.equal(other.affectedRows, 0);
});

test('patente y motivo de rechazo: solo por la función del dueño', async () => {
  await denied(LUCIA, 'select patente from public.vehiculos');
  await denied(LUCIA, 'select motivo_rechazo from public.transportistas');
  assert.equal((await as(CARLOS, 'select * from public.mi_vehiculo()')).rows[0].patente, 'AB123CD');
  assert.equal((await as(PEDRO, 'select * from public.mi_transportista()')).rows[0].motivo_rechazo,
    'foto borrosa');
  assert.equal((await as(LUCIA, 'select * from public.mi_vehiculo()')).rows.length, 0);
});

test('nadie se aprueba solo ni se sube el puntaje', async () => {
  await denied(PEDRO, `update public.transportistas set verificacion = 'aprobado'`);
  await denied(LUCIA, `insert into public.transportistas (id, verificacion)
    values ('${LUCIA}', 'aprobado')`);
  await denied(PEDRO, `update public.perfiles set promedio = 5`);
  await denied(CARLOS, `update public.documentos set estado = 'aprobado'`);
});

test('las solicitudes publicadas solo las ven su dueño y los aprobados', async () => {
  const where = `public.solicitudes where id = '${PUBLICADA}'`;
  assert.equal(await count(LUCIA, where), 1);
  assert.equal(await count(CARLOS, where), 1);
  assert.equal(await count(PEDRO, where), 0);
  assert.equal(await count(PREVIO, where), 0);
});

test('la dirección exacta solo la ven el dueño y el elegido', async () => {
  assert.equal(await count(LUCIA, 'public.solicitud_direcciones'), 2);
  assert.equal(await count(CARLOS, 'public.solicitud_direcciones'), 1);
  assert.equal(await count(JORGE, 'public.solicitud_direcciones'), 0);
});

test('cada transportista ve su oferta y el dueño las ve todas', async () => {
  assert.equal(await count(LUCIA, 'public.ofertas'), 2);
  assert.equal(await count(JORGE, 'public.ofertas'), 1);
  assert.equal(await count(PEDRO, 'public.ofertas'), 0);
});

test('servicios y pagos: solo las partes, y no se escriben desde la app', async () => {
  assert.equal(await count(CARLOS, 'public.servicios'), 1);
  assert.equal(await count(CARLOS, 'public.servicio_historial'), 1);
  assert.equal(await count(JORGE, 'public.servicios'), 0);
  assert.equal(await count(LUCIA, 'public.pagos'), 1);
  assert.equal(await count(CARLOS, 'public.pagos'), 0);
  await denied(CARLOS, `update public.servicios set estado = 'finalizado'`);
  await denied(LUCIA, `update public.pagos set estado = 'aprobado'`);
  await denied(LUCIA, `insert into public.solicitudes
    (solicitante_id, tipo, fecha, origen_zona, destino_zona, precio)
    values ('${LUCIA}', 'flete', '2027-01-10', 'A', 'B', 1)`);
  await denied(PEDRO, `insert into public.ofertas (solicitud_id, transportista_id, precio)
    values ('${PUBLICADA}', '${PEDRO}', 1)`);
});

test('chat: escriben las dos partes, a su nombre, y nadie más lo lee', async () => {
  const insert = (author) => `insert into public.mensajes (servicio_id, autor_id, texto)
    values ('${SERVICIO}', '${author}', 'hola')`;
  await as(LUCIA, insert(LUCIA));
  await denied(CARLOS, insert(LUCIA));
  await denied(JORGE, insert(JORGE));
  assert.equal(await count(CARLOS, 'public.mensajes'), 1);
  assert.equal(await count(JORGE, 'public.mensajes'), 0);
  await denied(CARLOS, `update public.mensajes set texto = 'otro'`);
  const mark = 'update public.mensajes set leido_en = now()';
  assert.equal((await as(LUCIA, mark)).affectedRows, 0);
  assert.equal((await as(CARLOS, mark)).affectedRows, 1);
});

test('reclamos: las partes reclaman y aportan mientras esté abierto', async () => {
  const insert = (author) => `insert into public.reclamos (servicio_id, autor_id, motivo)
    values ('${SERVICIO}', '${author}', 'No llegó')`;
  await denied(JORGE, insert(JORGE));
  await as(LUCIA, insert(LUCIA));
  assert.equal(await count(JORGE, 'public.reclamos'), 0);
  const { id } = (await as(CARLOS, 'select id from public.reclamos')).rows[0];
  const reply = `insert into public.reclamo_aportes (reclamo_id, autor_id, texto)
    values ('${id}', '${CARLOS}', 'Sí llegué')`;
  await as(CARLOS, reply);
  assert.equal(await count(LUCIA, 'public.reclamo_aportes'), 1);
  await db.exec(`update public.reclamos set estado = 'resuelto'`);
  await denied(CARLOS, reply);
});

test('avisos: cada uno ve los suyos', async () => {
  assert.equal(await count(LUCIA, 'public.avisos'), 1);
  assert.equal(await count(CARLOS, 'public.avisos'), 0);
});

test('un documento reemplazado vuelve a revisión, y aprobarlo funciona', async () => {
  const state = async () =>
    (await db.query('select estado from public.documentos')).rows[0].estado;
  await as(CARLOS, `update public.documentos set archivo_path = '${CARLOS}/2.jpg'`);
  assert.equal(await state(), 'en_revision');
  await db.exec(`update public.documentos set estado = 'aprobado', vence_el = '2028-01-01'`);
  assert.equal(await state(), 'aprobado');
  await assert.rejects(
    as(CARLOS, `update public.documentos set archivo_path = '${JORGE}/x.jpg'`), /check/);
});

test('archivos: cada uno en su carpeta', async () => {
  const put = (bucket, folder) =>
    `insert into storage.objects (bucket_id, name) values ('${bucket}', '${folder}/a.jpg')`;
  await as(CARLOS, put('documentos', CARLOS));
  await denied(JORGE, put('documentos', CARLOS));
  assert.equal(await count(LUCIA, `storage.objects where bucket_id = 'documentos'`), 0);
  await as(CARLOS, `delete from storage.objects`);
  assert.equal(await count(CARLOS, `storage.objects where bucket_id = 'documentos'`), 1);

  await as(LUCIA, put('solicitudes', PUBLICADA));
  await denied(CARLOS, put('solicitudes', PUBLICADA));
  assert.equal(await count(CARLOS, `storage.objects where bucket_id = 'solicitudes'`), 1);
  assert.equal(await count(PEDRO, `storage.objects where bucket_id = 'solicitudes'`), 0);

  await as(LUCIA, put('comprobantes', SERVICIO));
  await denied(CARLOS, put('comprobantes', SERVICIO));
  assert.equal(await count(CARLOS, `storage.objects where bucket_id = 'comprobantes'`), 0);

  await as(CARLOS, put('servicios', SERVICIO));
  await denied(JORGE, put('servicios', SERVICIO));
  assert.equal(await count(LUCIA, `storage.objects where bucket_id = 'servicios'`), 1);
});

// El mismo ejemplo lo usa test/request_draft_test.dart: garantiza que la app manda
// justo lo que la base espera.
const example = () => {
  const data = JSON.parse(read('solicitud_ejemplo.json'));
  const nextWeek = new Date(Date.now() + 7 * 864e5).toISOString().slice(0, 10);
  return { ...data, fecha: nextWeek };
};
const publish = async (user, changes = {}) => {
  const json = JSON.stringify({ ...example(), ...changes }).replaceAll("'", "''");
  return (await as(user, `select public.publicar_solicitud('${json}') as id`)).rows[0].id;
};
const rejects = (promise, code) => assert.rejects(promise, new RegExp(code));

test('publicar guarda la solicitud, el precio de la base y las direcciones', async () => {
  const price = (await as(PREVIO,
    `select public.cotizar_solicitud('mudanza', '{ayudantes,escalera}') as p`)).rows[0].p;
  assert.equal(price, example().precio_visto);
  const id = await publish(PREVIO);
  const row = (await as(PREVIO, `select * from public.solicitudes where id = '${id}'`)).rows[0];
  assert.equal(row.precio, price);
  assert.equal(row.estado, 'publicada');
  assert.equal(row.solicitante_id, PREVIO);
  assert.equal(row.detalle.objetos[0].nombre, 'Heladera');
  const visible = JSON.stringify(row);
  assert.ok(!visible.includes('Santa Fe') && !visible.includes('Rivadavia'));
  assert.equal(await count(PREVIO, `public.solicitud_direcciones where solicitud_id = '${id}'`), 1);
  assert.equal(await count(CARLOS, `public.solicitudes where id = '${id}'`), 1);
  assert.equal(await count(CARLOS, `public.solicitud_direcciones where solicitud_id = '${id}'`), 0);
});

test('publicar rechaza precios adulterados y datos inválidos', async () => {
  await rejects(publish(PREVIO, { precio_visto: 1 }), 'precio_cambio');
  await rejects(publish(PREVIO, { precio_visto: null }), 'precio_cambio');
  await rejects(publish(PREVIO, { fecha: '2020-01-01' }), 'fecha_invalida');
  await rejects(publish(PREVIO, { fecha: null }), 'fecha_invalida');
  await rejects(publish(PREVIO, { franja: 'x' }), 'datos_invalidos');
  await rejects(publish(PREVIO, { tipo: 'otro' }), 'datos_invalidos');
  await rejects(publish(PREVIO, { tipo: null, necesidades: [] }), 'datos_invalidos');
  await rejects(publish(PREVIO, { tipo: 'flete' }), 'datos_invalidos');
  await rejects(publish(PREVIO, { necesidades: ['gratis'] }), 'datos_invalidos');
  await rejects(publish(PREVIO, { origen: '' }), 'datos_invalidos');
  await rejects(publish(PREVIO, { destino_zona: ' ' }), 'datos_invalidos');
  await rejects(publish(PREVIO, { lo_antes_posible: true }), 'datos_invalidos');
  await rejects(publish(PREVIO, { detalle: { x: 'a'.repeat(9000) } }), 'datos_invalidos');
  await denied(null, `select public.publicar_solicitud('{}')`);
  await denied(PREVIO, `select private.calcular_precio('flete', '{}')`);
  await denied(PREVIO, `update public.tarifas set monto = 1`);
});

test('la mensajería puede pedirse lo antes posible, sin fecha', async () => {
  const id = await publish(PREVIO, { tipo: 'mensajeria', necesidades: [],
    lo_antes_posible: true, fecha: null, franja: null, precio_visto: 12000 });
  assert.equal(await count(PREVIO, `public.solicitudes where id = '${id}' and fecha is null`), 1);
});

test('cancelar: solo el dueño y solo si está publicada', async () => {
  const id = await publish(PREVIO);
  await db.exec(`insert into public.ofertas (solicitud_id, transportista_id, precio)
    values ('${id}', '${CARLOS}', 1)`);
  const cancel = `select public.cancelar_solicitud('${id}')`;
  await rejects(as(LUCIA, cancel), 'no_se_puede_cancelar');
  await as(PREVIO, cancel);
  assert.equal(await count(CARLOS, `public.ofertas where solicitud_id = '${id}' and estado = 'rechazada'`), 1);
  await rejects(as(PREVIO, cancel), 'no_se_puede_cancelar');
  await rejects(as(LUCIA, `select public.cancelar_solicitud('${ASIGNADA}')`), 'no_se_puede_cancelar');
});

const offer = async (request, carrier) => (await db.query(`insert into public.ofertas
  (solicitud_id, transportista_id, precio) values ('${request}', '${carrier}', 75000)
  returning id`)).rows[0].id;
const choose = (id) => `select public.elegir_oferta('${id}') as id`;

test('elegir: crea el servicio, rechaza el resto y no se puede repetir', async () => {
  const id = await publish(PREVIO);
  const [carlos, jorge] = [await offer(id, CARLOS), await offer(id, JORGE)];
  await rejects(as(LUCIA, choose(carlos)), 'oferta_no_disponible');
  await rejects(as(CARLOS, choose(carlos)), 'oferta_no_disponible');
  await denied(null, choose(carlos));
  const service = (await as(PREVIO, choose(carlos))).rows[0].id;
  const { rows } = await as(PREVIO, `select v.estado, v.precio, v.transportista_id,
      s.estado as solicitud from public.servicios v
    join public.solicitudes s on s.id = v.solicitud_id where v.id = '${service}'`);
  assert.deepEqual(rows, [{ estado: 'pendiente_pago', precio: 75000,
    transportista_id: CARLOS, solicitud: 'asignada' }]);
  assert.equal(await count(JORGE, `public.ofertas where id = '${jorge}' and estado = 'rechazada'`), 1);
  // El elegido ve la dirección exacta; el otro, no.
  const address = `public.solicitud_direcciones where solicitud_id = '${id}'`;
  assert.equal(await count(CARLOS, address), 1);
  assert.equal(await count(JORGE, address), 0);
  await rejects(as(PREVIO, choose(jorge)), 'solicitud_no_disponible');
  await rejects(as(PREVIO, `select public.cancelar_solicitud('${id}')`), 'no_se_puede_cancelar');
});

test('elegir: no vale una oferta retirada, sin aprobar o vencida', async () => {
  const id = await publish(PREVIO);
  const [carlos, pedro] = [await offer(id, CARLOS), await offer(id, PEDRO)];
  await rejects(as(PREVIO, choose(pedro)), 'oferta_no_disponible');
  await db.exec(`update public.ofertas set estado = 'retirada' where id = '${carlos}'`);
  await rejects(as(PREVIO, choose(carlos)), 'oferta_no_disponible');
  await db.exec(`update public.ofertas set estado = 'pendiente' where id = '${carlos}';
    update public.solicitudes set fecha = '2020-01-01' where id = '${id}'`);
  await rejects(as(PREVIO, choose(carlos)), 'solicitud_vencida');
  await as(PREVIO, `select public.cancelar_solicitud('${id}')`);
});

test('fotos: solo el dueño, en su carpeta y si el archivo existe', async () => {
  const id = await publish(PREVIO);
  const upload = (user, name) => as(user,
    `insert into storage.objects (bucket_id, name) values ('solicitudes', '${name}')`);
  const save = (user, ...names) => as(user, `select public.guardar_fotos_solicitud(
    '${id}', '{${names.join(',')}}')`);
  await assert.rejects(upload(LUCIA, `${id}/1.jpg`), /row-level security/);
  await upload(PREVIO, `${id}/1.jpg`);
  await rejects(save(PREVIO, `${id}/9.jpg`), 'fotos_invalidas');
  await rejects(save(PREVIO, 'otra/1.jpg'), 'fotos_invalidas');
  await rejects(save(PREVIO, `${id}/1.jpg`, `${id}/1.jpg`), 'fotos_invalidas');
  await rejects(save(LUCIA, `${id}/1.jpg`), 'solicitud_no_disponible');
  await save(PREVIO, `${id}/1.jpg`);
  assert.equal(await count(CARLOS, `public.solicitudes where id = '${id}' and cardinality(fotos) = 1`), 1);
  assert.equal(await count(CARLOS, `storage.objects where name = '${id}/1.jpg'`), 1);
  assert.equal(await count(PEDRO, `storage.objects where name = '${id}/1.jpg'`), 0);
  await as(PREVIO, `select public.cancelar_solicitud('${id}')`);
});

test('no se pueden acumular más de 10 solicitudes publicadas', async () => {
  for (let i = await count(PREVIO, `public.solicitudes
    where solicitante_id = '${PREVIO}' and estado = 'publicada'`); i < 10; i++) {
    await publish(PREVIO);
  }
  await rejects(publish(PREVIO), 'demasiadas_solicitudes');
});
