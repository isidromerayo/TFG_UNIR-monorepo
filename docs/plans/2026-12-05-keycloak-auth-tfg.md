# Plan: Keycloak como IdP para TFG UNIR (backend + 3 frontends)

**Fecha:** 2026-12-05
**Herramienta/modelo:** OpenCode (GLM-5.3)
**Estado:** Planificado (pendiente de aprobación "adelante" y switch a build mode)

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

### Fase 4 — Cleanup backend: `fix/remove-legacy-jwt-auth`

Elimina `LoginController`, `TokenService`, `JwtAuthenticationFilter`, `LoginRateLimiter` + sus
tests, jjwt, `JWT_SECRET`, `/api/auth` y `POST /api/usuarios`; actualiza
`SecretsConfigurationTest`, SCA/SBOM (jjwt fuera), docs y `AGENTS.md`.

### Fase 5 — Despliegue Coolify (orden crítico, cada uno con smoke test)

1. **Keycloak primero**: app Docker (misma imagen pinneada) + PostgreSQL dedicada, dominio
   `https://auth.estilolibre.eu`, healthcheck `/health/ready`, `KC_PROXY` headers, import
   inicial del realm JSON. Se documenta en la doc privada de infraestructura, como el resto de
   recursos Coolify.
2. **Backend**: nueva imagen + env `KEYCLOAK_ISSUER` (los frontends desplegados aún usan
   `/api/auth`, que sigue vivo hasta la fase 4).
3. **Frontends**: releases nuevas con el issuer de prod (deploy automático por release).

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
