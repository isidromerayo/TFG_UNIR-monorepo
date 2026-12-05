# Plan: Keycloak como IdP para TFG UNIR (backend + 3 frontends)

**Fecha:** 2026-12-05
**Herramienta/modelo:** OpenCode (GLM-5.3)
**Estado:** Planificado; revisado (revisión inicial + meta-revisión + tercera vuelta de requisitos de identidad y operación)

---

## Decisiones ya tomadas (cerradas con el usuario)

| Decisión | Elección |
|---|---|
| Login | Página del realm (Authorization Code + PKCE); los formularios propios desaparecen |
| Identidad | Keycloak es la fuente: BD propia, usuarios migrados; backend conserva solo tablas de negocio |
| Registro | Self-registration de Keycloak; se elimina `POST /api/usuarios` |
| Orden | Backend + piloto Angular → réplica a React y Vue3 → cleanup |
| Roles | 1:1 — realm role `user` → `ROLE_USER`; deny-by-default y anti-IDOR intactos |

## Arquitectura objetivo

```
[Angular :4200/tfg-angular]  [React :3000/tfg-react]  [Vue3 :5173/tfg-vue]
        │  redirect OIDC (PKCE)            │                │
        ▼                                  ▼                ▼
   Keycloak 26.x  realm "tfg-unir"  →  https://auth.estilolibre.eu (Coolify)
   clientes públicos: tfg-angular / tfg-react / tfg-vue3 + role "user"
        │  access token JWT (JWKS)                 self-registration + brute-force
        ▼
   Backend = OAuth2 Resource Server (issuer-uri) — /api/* sin /api/auth
   BD negocio (cursos, matrículas) + usuarios (registro "lazy" ligado por email)
```

- Un realm **`tfg-unir`** versionado como JSON (`keycloak/realm-tfg-unir.json` en el repo backend,
  import con `--import-realm`): 3 clientes públicos con PKCE (redirects dev
  `localhost:4200/3000/5173` + prod `tfg-*.estilolibre.eu`), role `user`, registro activo
  (sin verificación email: no hay SMTP), detección de fuerza bruta (sustituye a
  `LoginRateLimiter`), y 2-3 usuarios seed con credenciales hash (equivalentes a los del
  `01-create.sql` actual).
- **Backend**: `spring-boot-starter-oauth2-resource-server`, validación por `issuer-uri` (no hay
  secreto nuevo: `JWT_SECRET` y jjwt desaparecen en el cleanup; `SecretsConfigurationTest` se
  actualiza). Conversor JWT → authorities mapeando `realm_access.roles`.
- **Puente de identidad**: `JwtAuthenticationFilter` actual resolvía el usuario por email; su
  equivalente será un mecanismo de **provisioning perezoso** — primera petición autenticada
  crea/actualiza la fila `usuarios` a partir de los claims (nombre, email, estado `A`),
  conservando FKs y anti-IDOR. Nuevo endpoint **`GET /api/usuarios/me`** (protegido) para que
  los frontends obtengan el perfil de negocio (id, nombre…) que hoy venía en la respuesta de
  `/api/auth`.
- **Frontends**: `keycloak-js` (dep nueva en los 3), init en el bootstrap de cada framework;
  `AuthService` pasa a ser wrapper del adaptador; interceptor añade `Bearer keycloak.token`
  (con `updateToken` ante expiración); guard = `keycloak.authenticated`; botones login/registro →
  `keycloak.login()` / `register()`. Los keys actuales (`token`, `usuario`, `isLoggedIn`)
  desaparecen. Issuer y clientId en `environment.ts/prod.ts` (dev: `http://localhost:8180`,
  prod: `https://auth.estilolibre.eu`).

## Fases (PRs por repo, Conventional Commits, squash, checks 100% verdes)

### Fase 1 — Backend: `feature/keycloak-resource-server`
(convive con el JWT propio para no romper los frontends desplegados)

1. TDD: conversor de authorities + `GET /api/usuarios/me` + provisioning perezoso
   (unit + `UsuarioControllerIT`).
2. `pom.xml`: starter oauth2-resource-server; `WebSecurityConfig` añade el decoder por issuer.
3. `keycloak/realm-tfg-unir.json` + servicios en `docker-compose.yml` y
   `scripts/podman-pod.sh` (Keycloak en :8180 + postgres dedicada; `.env.example` con
   `KEYCLOAK_ADMIN_*`, `KC_DB_PASSWORD`; imagen fijada por digest).
4. `SecurityAuthorizationIT` reescrito con **Keycloak en Testcontainers** (token real del realm
   importado); Swagger/README/docs security actualizados.

### Fase 2 — Piloto Angular: `feature/keycloak-oidc`

`keycloak-js`, `provideAppInitializer`, `AuthService`/guard/interceptor (specs reescritas),
login/registro → redirect, `/api/usuarios/me`, `environment.*` con issuer/clientId, Cypress E2E
con stub del adaptador (`cy.intercept` de `/realms/**`), `pnpm run verify` + pa11y local.

### Fase 3 — Réplica React y Vue3

PRs gemelos con su stack: `_app.tsx`/hook en Next Pages Router, plugin en `main.ts` de Vue.

### Fase 4 — Despliegue Coolify (orden crítico, cada uno con smoke test)

1. **Keycloak primero**: app Docker (misma imagen pinneada, serie 26.8) + PostgreSQL dedicada,
   dominio `https://auth.estilolibre.eu`, healthcheck `/lb-check` en el puerto principal (los
   endpoints `/health*` viven en el puerto de gestión 9000), env
   `KC_PROXY_HEADERS=xforwarded` + `KC_HTTP_ENABLED=true` +
   `KC_HOSTNAME=auth.estilolibre.eu` (la opción `KC_PROXY` fue eliminada en Keycloak 26.0),
   import inicial del realm JSON con `--import-realm` (en BD limpia; ver apunte sobre
   `IGNORE_EXISTING` en la revisión). Se documenta en la doc privada de infraestructura, como
   el resto de recursos Coolify.
2. **Backend**: nueva imagen + env `KEYCLOAK_ISSUER` (los frontends desplegados aún usan
   `/api/auth`, que sigue vivo hasta la fase de cleanup).
3. **Frontends**: releases nuevas con el issuer de prod (deploy automático por release).
4. **Verificación en prod**: login real en los 3 frontends contra el realm desplegado.

### Fase 5 — Cleanup backend: `fix/remove-legacy-jwt-auth` (tras verificar prod)

Elimina `LoginController`, `TokenService`, `JwtAuthenticationFilter`, `LoginRateLimiter` + sus
tests, jjwt, `JWT_SECRET`, `/api/auth` y `POST /api/usuarios`; actualiza
`SecretsConfigurationTest`, SCA/SBOM (jjwt fuera), docs y `AGENTS.md`. Este PR se despliega el
último: elimina el login legacy que aún usan las versiones anteriores de los frontends.

## Verificación por proyecto

- Backend: `./mvnw clean compile && ./mvnw test && ./mvnw -Pintegration-tests verify &&
  ./mvnw compile spotbugs:check`; scan OSV/Trivy/Grype (jjwt fuera en cleanup).
- Frontends: su `verify` completo (tests, build, lint, cypress component/E2E, audit --prod) +
  smoke manual: login real contra el realm local → llamada autenticada → logout.
- E2E end-to-end local: `podman-pod.sh start` (postgres + keycloak + api) + `pnpm start` del
  piloto, flujo completo login→mis-cursos→logout.

## Riesgos y puntos de atención

- **Ventana de migración**: mientras conviven ambos mecanismos, el login propio sigue
  funcionando (por eso el cleanup va al final, tras desplegar los 3 frontends).
- **Cypress/pa11y**: la página de login de Keycloak queda fuera de los E2E (se stubbea) y de la
  auditoría pa11y de los frontends; auditar el realm sería un paso aparte (tema custom = fuera
  de alcance).
- **CI**: Testcontainers-Keycloak alarga `SecurityAuthorizationIT` (~30-60 s extra).
- **Keycloak en SCA**: su imagen no pertenece a ningún repo con workflow; propongo apuntarla al
  cron diario de Grype del backend como follow-up documentado.
- **Build-time env**: el issuer queda embebido en el bundle (no es secreto, mismo patrón que
  `apiUrl` actual).
- Obligaciones de docs: `docs/plans/2026-12-05-keycloak-auth.md` por proyecto,
  `docs/security/` del backend, READMEs y `AGENTS.md` (Stack) actualizados **antes** de cada PR.

---

## Revisión del plan (2026-12-05)

Revisión crítica del plan anterior contra el codebase real y la documentación actual de
Keycloak (verificada en keycloak.org). **Esta sección prevalece sobre el cuerpo del plan donde
contradicen.** Veredicto: arquitectura y fases válidas, con 3 errores factuales y 4 huecos de
diseño a corregir antes de ejecutar.

> **Meta-revisión (2026-12-05, segunda vuelta):** re-verificadas las afirmaciones de esta
> sección contra la documentación oficial. El punto 5 y el apunte de `--import-realm` estaban
> **invertidos** y se corrigen a continuación; la config correcta de proxy/healthcheck y el
> orden de fases quedan ya **integrados en el cuerpo del plan** (Fase 4 = Coolify, Fase 5 =
> cleanup). Veredicto final: el plan **no requiere reelaboración**.

### 🔴 Errores factuales (romperían el despliegue)

1. **`KC_PROXY` no existe en Keycloak 26.** La opción `proxy` fue eliminada en Keycloak 26.0.
   Donde el plan dice «`KC_PROXY` headers» (Fase 5.1) lo correcto para Coolify (terminación TLS
   tipo edge) es:

   ```
   KC_PROXY_HEADERS=xforwarded
   KC_HTTP_ENABLED=true        # imprescindible; sin ella: 403 / redirect loop tras el proxy
   KC_HOSTNAME=auth.estilolibre.eu
   ```

   Además, considerar `KC_PROXY_TRUSTED_ADDRESSES` para aceptar cabeceras forwarded solo desde
   el proxy de Coolify.

2. **El healthcheck `/health/ready` no está en el puerto principal.** Con
   `--health-enabled=true`, los endpoints de salud viven en el **puerto de gestión 9000**, no en
   8080; y la imagen de Keycloak **no trae `curl`/`wget`**, así que un HEALTHCHECK interno del
   contenedor no funciona. Opciones válidas para Coolify:
   - Check HTTP a `http://<host>:8080/lb-check` (existe en el puerto principal, barato), o
   - Exponer solo internamente el 9000 y hacer el check a `9000/health/ready`.

   Donde el plan dice «healthcheck `/health/ready`» en la Fase 5.1 → sustituir por lo anterior.

3. **Versión desactualizada.** El plan dice «Keycloak 26.x»; a 2026-12 lo actual es la serie
   **26.8** (26.8.2, nov 2026). Fijar `quay.io/keycloak/keycloak` por digest a 26.8.x, alineado
   con la política de pinneado de imágenes del proyecto. Nota: desde 26.8 existe modo *stateless*
   (sin cache externa ni sticky sessions); irrelevante para instancia única pero aplicable si el
   homelab escala.

### 🟠 Huecos de diseño (fallos en runtime si no se corrigen)

4. **Contradicción de orden Fase 4 ↔ Fase 5.** El plan dice que el cleanup (eliminar
   `/api/auth`) va *después* de desplegar los 3 frontends, pero la numeración lo pone antes del
   despliegue en Coolify. Tal cual, al desplegar el backend «limpio», los frontends viejos de
   producción (que siguen llamando a `/api/auth`) quedan rotos hasta desplegar los nuevos.
   **Orden corregido (ya integrado en el cuerpo):** Keycloak → backend conviviendo (doble auth)
   → frontends → verificación en prod → **PR de cleanup (Fase 5) y último deploy del backend**.

5. **Claims personales en el access token: en 26.x SÍ van por defecto** *(corregido en la
   meta-revisión; la versión inicial de este punto estaba invertida)*. Los mappers nativos de
   los scopes `email`/`profile` llevan «Add to access token» activo por defecto
   (`access.token.claim` default `true`), así que el provisioning perezoso y la resolución por
   email funcionan out-of-the-box en la serie 26.8 — no es un must-do de la Fase 1. **Acción
   defensiva recomendada:** escribir los mappers `email`, `given_name` y `family_name`
   explícitamente en el realm JSON, porque Keycloak 27.0 limitará estos claims al
   ID token/userinfo y los realms importados sin `clientScopes` heredarán los nuevos defaults;
   añadir nota de migración para ese bump futuro.

6. **Issuer estricto en local.** El claim `iss` depende del hostname con el que se accede a KC.
   Si el navegador pide tokens a `http://localhost:8180/realms/tfg-unir` y el backend valida
   contra `http://127.0.0.1:8180/...` (o viceversa), la validación falla por issuer mismatch.
   Regla explícita: **la misma URL literal** en `issuer-uri` del backend, en el issuer de los
   frontends y en el `redirect_uri` registrado; en prod, `KC_HOSTNAME` fijo hace el `iss` estable
   con `https://auth.estilolibre.eu/realms/tfg-unir`.

7. **Migración de contraseñas: los hashes bcrypt actuales son importables en Keycloak** (soporta
   bcrypt como algoritmo de credenciales). Los usuarios reales de la BD de producción pueden
   **conservar su contraseña** con un script de exportación tabla `usuarios` → realm JSON, en vez
   de limitarse a usuarios seed. Verificar en la Fase 1 con un usuario real (riesgo: variantes
   `$2a$` vs el formato de import que espera 26.8).

### 🟡 Apuntes menores (documentar; no bloquean)

- **Provisioning perezoso + emails duplicados**: `UsuarioRepository.findByEmail` devuelve `List`
  — el email no tiene constraint de unicidad en la BD. El provisioning necesita upsert atómico
  (o añadir unique) y resolución determinista si ya hay duplicados; si no, el anti-IDOR queda
  ambiguo y hay riesgo de carrera en el primer login concurrente.
- **Cypress component tests en React y Vue3**: los specs actuales (`HeaderComponent.cy.*`,
  interceptores) se autentifican escribiendo `localStorage.token`. La Fase 3 solo contemplaba
  E2E; los component tests necesitan stub del adaptador `keycloak-js` o el gate
  `pnpm cypress:component` fallará. En Angular no aplica (component testing deshabilitado en 22).
- **Silent refresh con `keycloak-js`**: los iframes `prompt=none` / check-session fallan con
  cookies de terceros bloqueadas (Safari/Firefox). Mitigación a dejar escrita en la Fase 2/3:
  `checkLoginIframe: false`, refresh on-demand con `updateToken(minValidity)` y
  `onAuthRefreshError` → re-login por redirect.
- **`--import-realm` usa `IGNORE_EXISTING`** *(corregido en la meta-revisión; la versión
  inicial decía que sobreescribía)*: si el realm ya existe, el import se salta («Realm already
  exists. Import skipped»). El import inicial funciona en BD limpia, pero los cambios
  posteriores al JSON **no** se aplican al re-deployar: requieren `kc.sh import --override true`
  con el servidor parado (o borrado previo del realm vía Admin API). El JSON sigue siendo
  fuente de verdad, solo que las actualizaciones son explícitas y versionadas; documentar el
  procedimiento en la Fase de despliegue.
- **Bootstrap admin**: en 26.x los `KEYCLOAK_ADMIN_*` quedaron obsoletos frente a
  `KC_BOOTSTRAP_ADMIN_*`; probar el mecanismo exacto en el smoke local de la Fase 1 antes de
  documentarlo.
- **Sizing**: Keycloak consume ~1 GB con heap por defecto. Añadir `JAVA_OPTS_KC_HEAP` acotado en
  compose/podman (mismo patrón de límites que backend/postgres) porque el homelab comparte
  recursos.
- **Docs colaterales**: `.pa11yci` (si lista `/login`/`registro`, retirar o reenfocar esas URLs),
  READMEs con las instrucciones de login, y `docs/plans/` por repo (este documento se replica en
  los 4 repos al aprobar la ejecución). La Fase 2 incluye tocar `AuthService.spec` y specs de
  guards que hoy dependen de `localStorage`.
- **Coexistencia de filtros (Fase 1)**: el filtro JWT legacy y el
  `BearerTokenAuthenticationFilter` del resource server comparten cabecera `Authorization`; los
  ITs de la Fase 1 deben probar explícitamente que **ambos flujos funcionan a la vez** durante la
  ventana de migración.
- Detalle de forma: la cabecera de este documento conserva «GLM-5.3» del autor original. Esta
  sección de revisión y la meta-revisión se redactaron con **Qwen3.8 Flash**; la tercera vuelta
  (sección final) y su commit, con **OpenCode — DeepSeek V4.1 Flash 1017**.

### Lo que se mantiene sin cambios

Realm único `tfg-unir` con 3 clientes públicos PKCE, resource server por `issuer-uri`, endpoint
`GET /api/usuarios/me`, provisioning por email manteniendo deny-by-default y anti-IDOR,
Testcontainers-Keycloak en ITs, piloto Angular, y que el issuer embebido en build no sea secreto
(mismo patrón que `apiUrl`).


---

## Tercera vuelta: huecos de identidad y operación (2026-12-05)

**Modelo:** OpenCode — DeepSeek V4.1 Flash 1017

Evaluación del plan corregido como si se fuese a implementar inmediatamente. **No exige
reelaborar la arquitectura ni las fases**, pero identifica cuatro requisitos que deben cerrarse
antes de la Fase 1 y siete decisiones que deben quedar escritas. A diferencia de la sección
anterior, estos puntos no contradicen el cuerpo: lo completan como requisitos de implementación.

### 🔴 Requisitos antes de la Fase 1

1. **Identidad por `sub`, no por email.** El plan se apoya en el claim `email` para el
   provisioning y `/api/usuarios/me`. Es frágil: si el usuario cambia el email en Keycloak, el
   vínculo con su fila `usuarios` se rompe; y un email reutilizado por una cuenta nueva de KC
   heredaría la fila de negocio (cursos comprados) del anterior. Añadir `keycloak_sub` (unique)
   a `usuarios`, provisionar por `sub` y dejar `email` como atributo mutable. Los usuarios
   existentes se enlazan una vez por email al pre-importarlos en el realm. Implica cambio de
   entidad, repository, `UsuarioControllerIT` y `/api/usuarios/me` en la Fase 1.
2. **Validación de audience.** `issuer-uri` valida `iss`/`exp`, pero Spring no valida `aud` por
   defecto y Keycloak emite habitualmente `aud: account`: cualquier token del realm sería
   aceptado por la API. Solución: mapper de audience que emita `tfg-api` en los 3 clientes +
   `spring.security.oauth2.resourceserver.jwt.audiences=tfg-api` en el backend + IT que pruebe
   el rechazo de un token sin esa audience.
3. **Backup de la BD de Keycloak.** Con «Keycloak es la fuente de identidad», los usuarios
   registrados viven en su PostgreSQL; el realm JSON solo contiene seeds. Incluir esa BD en el
   proceso de backup del homelab (y opcionalmente un export programado del realm como segunda
   red).
4. **Flujos de email: decidir explícitamente.** La pantalla de login de Keycloak muestra
   «Forgot password» y, sin SMTP, falla de forma poco amigable. Decidir entre configurar SMTP
   (Mailpit en el pod local, proveedor en Coolify) o desactivar en el realm
   `resetPasswordAllowed`/verificación y documentarlo como limitación.

### 🟠 Decisiones a dejar escritas (no bloquean el arranque)

- **User profile del registro**: hacer obligatorios nombre y apellidos (`given_name`,
  `family_name`) para que el provisioning cree la fila `usuarios` completa; defaults en backend
  si llegan vacíos.
- **Sesiones legacy en el cutover**: los 3 frontends deben limpiar al arrancar las claves
  `token`, `usuario` e `isLoggedIn`; el despliegue fuerza un re-login que hay que asumir como UX.
- **Rollback por fase**: la ventana de doble auth permite volver a la imagen anterior de un
  frontend sin tocar el backend; escribirlo reduce el riesgo operativo.
- **Web origins/CORS**: declarar los orígenes de los 3 frontends (o `+`) en los clientes de
  Keycloak para que el endpoint de tokens acepte peticiones cross-origin.
- **Exposición del Admin Console**: decidir restricción de `auth.estilolibre.eu/admin`
  (solo Admin API, restricción en proxy/IP, contraseña fuerte, 2FA opcional).
- **«Mis datos» y cambio de contraseña**: mantener la pantalla SPA para datos de negocio y
  enlazar a la Account Console de Keycloak para contraseña, o mover todo allí.
- **Vida útil de tokens**: alinear `accessTokenLifespan` (JWT actual 1 h; default KC 5 min) o
  documentar el cambio; el refresh con `updateToken` ya está previsto.

### Impacto en las fases

| Fase | Puntos que la completan |
|---|---|
| 1 — Backend | Rojos 1 y 2; user profile (naranja 1); ITs de `sub` y audience |
| 2 y 3 — Frontends | Limpieza de claves legacy; enlace Account Console; logout |
| 4 — Despliegue | Rojos 3 y 4; web origins; admin console; rollback |
