# NursLab — despliegue en Railway con Postgres (dominio nurslab.es)

Paquete completo y autónomo de NursLab, listo para subir a Railway sin más
adaptaciones. No cambia ningún contenido ni ningún precio de la app: es la
misma NursLab, con su servidor propio en lugar del servidor de Muse.

## La adaptación del servidor, ya hecha

El servidor de este paquete (`server/`) ya no depende de Muse:

- **Endpoints propios**: `server/index.ts` (Bun) sirve la app y despacha
  las acciones en `POST /actions` con el mismo protocolo que el cliente ya
  usa (`{ action, args }` → `{ data }` / `{ error }`). Toda la lógica está
  en `server/actions.ts`, trasladada tal cual de la app.
- **Postgres con DATABASE_URL**: Drizzle se conecta a Postgres
  (`server/db.ts`, esquema en `server/schema.ts`). Al arrancar, el
  servidor crea las 10 tablas si no existen (también está
  `db/schema-postgres.sql` por si se quieren crear a mano).
- **Gestión protegida con clave propia**: ya no se comprueba la
  propietaria de Muse. La vista de gestión (pagos, usuarias y
  solicitudes) la protege la clave `ADMIN_KEY`: Lorena entra en
  `https://nurslab.es/admin`, escribe su clave y queda una cookie de
  sesión firmada con `SESSION_SECRET` durante 30 días en ese navegador.
- **Correo propio del formulario**: al enviar una solicitud de
  información, el servidor la guarda y la reenvía al correo de Lorena
  (`server/mail.ts`). La respuesta confirma el reenvío solo cuando el
  envío se ha completado de verdad. Vías, en orden: el SMTP configurado
  (en Railway, el de Gmail: `smtp.gmail.com`, puerto 587, y una
  contraseña de aplicación de Gmail como `SMTP_PASS`) o, si el anfitrión
  lo tiene, el Gmail conectado de Muse. Sin ninguna vía disponible, la
  solicitud queda guardada y la gestión la muestra como pendiente de
  reenvío.

## Qué contiene este paquete

- `public/` — la app ya construida (HTML, CSS y JS) que sirve el servidor.
- `server/` — el servidor propio completo: `index.ts` (HTTP, estáticos,
  /admin y despacho de acciones), `actions.ts` (toda la lógica),
  `schema.ts` y `db.ts` (Postgres con Drizzle) y `mail.ts` (correo).
- `db/schema-postgres.sql` — las 10 tablas en SQL, por si se crean a mano.
- `.env.example` — las variables de entorno, sin ningún valor secreto.
- `railway.json` y `Dockerfile` — la configuración del servicio en Railway.
- Este README — los pasos de despliegue y la conexión del dominio.

## Estado en el que ya estás

- Paso 1 hecho: cuenta de Railway creada.
- Paso 2 hecho: proyecto creado con un servicio Postgres añadido
  («You have no tables» es normal: las tablas las crea el servidor al
  arrancar).

## Pasos de despliegue en Railway

### Paso 3 · Sube el código

Opción recomendada (GitHub):
1. Crea un repositorio privado en GitHub, por ejemplo «nurslab».
2. Sube a ese repositorio todo el contenido de este paquete (public,
   server, db, Dockerfile, railway.json, .env.example y package.json).
3. En Railway, dentro de tu proyecto, pulsa «+ New» > «GitHub Repo» y
   elige el repositorio. Railway creará el servicio de la app junto al
   Postgres que ya tienes.

Opción sin GitHub (Railway CLI, desde el ordenador):
1. Instala la CLI de Railway y entra con tu cuenta: `railway login`
2. Dentro de la carpeta del paquete: `railway link` (elige tu proyecto) y
   después `railway up`.

### Paso 4 · Conecta la app con Postgres

1. Abre el servicio de la app en Railway > Variables.
2. Añade la variable `DATABASE_URL` con el valor de referencia que
   Railway ofrece para tu Postgres: `${{Postgres.DATABASE_URL}}` (al
   escribir `${{` te lo sugiere solo). Así la app usa la base de datos
   sin copiar contraseñas al código.

### Paso 5 · Escribe el resto de variables de entorno

En el mismo panel de Variables del servicio de la app, añade las de
`.env.example`:

- `NODE_ENV=production`
- `APP_URL=https://nurslab.es`
- `CONTACT_EMAIL=lorenavidalhernandez@gmail.com`
- `ADMIN_KEY`: tu clave de administración, larga y solo tuya. Es la que
  escribirás en `/admin` para abrir la gestión.
- `SESSION_SECRET`: una clave larga y aleatoria distinta, para firmar la
  sesión de administración.
- Correo del formulario (SMTP de Gmail): `SMTP_HOST=smtp.gmail.com`,
  `SMTP_PORT=587`, `SMTP_USER=lorenavidalhernandez@gmail.com`,
  `MAIL_FROM=lorenavidalhernandez@gmail.com` y `SMTP_PASS=` la contraseña
  de aplicación de Gmail (en tu cuenta de Google: Seguridad >
  Verificación en dos pasos > Contraseñas de aplicación). Sin esto, las
  solicitudes se guardan igual, pero no llegan a tu Gmail desde Railway.
- `PORT` no se escribe: lo inyecta Railway.
- Los enlaces de Stripe se dejan vacíos mientras los pagos estén en
  pausa (standby).

### Paso 6 · Primer despliegue y comprobación

1. Railway despliega solo al subir el código. Al arrancar, el servidor
   crea las tablas en Postgres automáticamente (verás «You have no
   tables» desaparecer: project, checklist, saved_articles,
   defense_practice, shared_notes, care_plans, premium_trials,
   registrations, payment_requests e info_requests).
2. En el servicio de la app, Settings > Networking > «Generate Domain»
   crea la dirección temporal tipo tu-servicio.up.railway.app.
3. Ábrela y comprueba: la app carga, el buscador responde, puedes guardar
   un artículo en la biblioteca, enviar el formulario de información (te
   debe llegar a tu Gmail si el SMTP está configurado) y abrir la gestión
   entrando antes en `/admin` con tu ADMIN_KEY. Si algo falla, en el
   servicio > «Deploy Logs» se ve el error.

### Paso 7 · Conecta el dominio nurslab.es

1. En el servicio de la app: Settings > Networking > «Custom Domain».
2. Escribe nurslab.es y Railway te mostrará el registro DNS exacto que
   tienes que crear (un CNAME con un destino concreto que genera para
   ti). Repite el proceso para www.nurslab.es si quieres también esa
   dirección.
3. Ve a donde compraste nurslab.es (tu registrador) > gestión DNS del
   dominio y crea los registros tal y como te los muestra Railway,
   copiando el destino letra a letra: no uses ningún destino de memoria,
   cada proyecto tiene el suyo.
4. Si tu registrador no permite un CNAME en la raíz (@) del dominio, usa
   www.nurslab.es como dirección principal con su CNAME y crea en el
   registrador una redirección de nurslab.es a https://www.nurslab.es.
5. Espera la propagación del DNS (de minutos a 24 horas). Cuando Railway
   marque el dominio como válido, emitirá solo el certificado SSL:
   nurslab.es funcionará con https y el candado, sin pagar nada aparte.

### Paso 8 · Después de conectar el dominio

- Cambia APP_URL si al final la dirección principal es la de www.
- Prueba de nuevo el registro, la semana gratuita, el formulario y la
  gestión (en `/admin`) ya desde https://nurslab.es.
- Los pagos siguen en pausa (standby) hasta que Lorena facilite los
  enlaces de Stripe en modo activo; la renovación automática de las
  suscripciones la gestiona Stripe cuando los enlaces estén activos.

## Coste orientativo

Railway cobra por uso (el Postgres y el servicio de la app juntos suelen
ser unos pocos euros al mes con poco tráfico) y el plan de prueba inicial
se agota: revisa en tu panel el crédito y el plan activo antes de abrir
la app al público.

## Qué no hace este paquete

- No activa pagos: Stripe sigue en standby hasta que Lorena facilite los
  enlaces en modo activo.
- No migra datos ya guardados en la app actual de Muse: la base de datos
  de Railway empieza vacía y se va llenando con el uso en nurslab.es.

## Desarrollo local

```bash
bun install
DATABASE_URL=postgres://... ADMIN_KEY=tu-clave SESSION_SECRET=otra-clave bun run start
```

El servidor escucha en `PORT` (por defecto 3000) y sirve la app en
`http://localhost:3000`; la gestión se abre entrando en
`http://localhost:3000/admin`.
