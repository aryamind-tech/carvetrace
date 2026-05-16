# CarveTrace Authentication and Authorization Deployment Guide

**Status:** v0.2.3 ships with reverse-proxy authentication + three-tier RBAC.

## Overview

CarveTrace does **not** implement SSO itself. The embedded web UI trusts authentication
headers injected by a reverse proxy you configure with your existing identity
provider (Okta, Azure AD, Keycloak, Google Workspace, etc.).

```
+----------+        +------------------+        +------------------+
|  Browser | -----> |  Reverse Proxy   | -----> |  CarveTrace      |
+----------+        |  (oauth2-proxy / |        |  embedded server |
                    |   Traefik /      |        |  (carvetrace     |
                    |   nginx)         |        |   serve)         |
                    +------------------+        +------------------+
                          |    ^
                          v    |
                    +------------------+
                    |  Your IdP        |
                    |  (Okta / AAD /   |
                    |   Keycloak / GW) |
                    +------------------+
```

The proxy is responsible for :

1. Redirecting unauthenticated users to the IdP's login flow.
2. Validating the OIDC ID token returned by the IdP.
3. Looking up group / role claims.
4. Forwarding the request to CarveTrace with auth headers populated.

CarveTrace then maps groups to roles via `application.yml` and enforces the
three-tier role matrix via Spring Security's `@PreAuthorize`.

## Three roles

| Role     | What it can do                                                                         |
|----------|----------------------------------------------------------------------------------------|
| VIEWER   | Browse events ; view reports, anchors, settings ; verify uploaded files.               |
| OPERATOR | Everything VIEWER, plus generate reports, run reconciles, generate spotlight proofs.   |
| ADMIN    | Everything OPERATOR, plus trigger manual TSA anchors and access the actuator surface.  |

Users with **no matching group** receive 403. The role assignment is computed
once per request from the headers ; CarveTrace stores no user state.

## Configuration

### `application.yml` reference

```yaml
carvetrace:
  rbac:
    # Master switch. When false, every request is treated as ADMIN — only safe
    # behind --bind 127.0.0.1.
    enabled: true

    # Which proxy injects the headers. One of:
    #   oauth2-proxy : X-Auth-Request-User + X-Auth-Request-Groups (default)
    #   traefik      : X-Forwarded-User    + X-Forwarded-Groups
    #   custom       : the names below
    header-source: oauth2-proxy

    # Used only when header-source = custom.
    # custom-user-header: X-User
    # custom-groups-header: X-Groups

    # Group → role mappings. The most-privileged matching group wins.
    role-mappings:
      VIEWER:
        groups: [compliance-readers, auditors, carvetrace-viewers]
      OPERATOR:
        groups: [carvetrace-operators, compliance-officers]
      ADMIN:
        groups: [carvetrace-admins, platform-team]

    # Local-dev convenience : requests from 127.0.0.1 with no auth headers are
    # auto-promoted to ADMIN. The StartupSecurityCheck guarantees this cannot
    # leak onto a non-loopback bind without --i-accept-no-auth.
    allow-bypass-on-localhost: true
```

### CLI flag equivalents

```
carvetrace serve \
  --carve-data /var/lib/carvetrace \
  --bind 0.0.0.0 \
  --port 8080 \
  --rbac-enabled \
  --rbac-header-source oauth2-proxy
```

For ad-hoc testing on a non-loopback bind without configuring a proxy :

```
carvetrace serve --bind 0.0.0.0 --i-accept-no-auth ...
```

The `--i-accept-no-auth` flag is loud-by-design : the WARN log on startup is
the operator's reminder that the server is wide-open.

### Sign-in URL for non-oauth2-proxy deployments

The SPA redirects to `/oauth2/sign_in` on 401 by default — the oauth2-proxy
convention. Customers using a different auth front (Authelia, Pomerium,
direct OIDC validation by an App Gateway) configure the redirect target
via `carvetrace.auth.sign-in-url` :

```yaml
carvetrace:
  auth:
    # Default ; works for oauth2-proxy.
    sign-in-url: /oauth2/sign_in

    # Authelia.
    # sign-in-url: /authelia/

    # Direct redirect to the IdP login page.
    # sign-in-url: https://idp.example.com/login
```

The SPA reads this value from `GET /api/v1/auth/me` on mount and uses it
for every subsequent 401. The current path is preserved via `?rd=` so the
auth front routes the user back after login.

## Non-oauth2-proxy deployments

Two concrete examples for stacks that handle OIDC themselves :

### Authelia

Authelia exposes its login page at `/authelia/` and supports forward-auth
similar to Traefik's pattern. Point `carvetrace.auth.sign-in-url:
/authelia/` and use `carvetrace.rbac.header-source: custom` with Authelia's
header names :

```yaml
carvetrace:
  rbac:
    enabled: true
    header-source: custom
    custom-user-header: Remote-User
    custom-groups-header: Remote-Groups
    role-mappings:
      viewer: [compliance-readers]
      operator: [carvetrace-operators]
      admin: [platform-team]
  auth:
    sign-in-url: /authelia/
```

### Direct IdP redirect

If your auth gateway returns a 401 without serving a sign-in page (e.g. a
custom OIDC validator), point `sign-in-url` directly at the IdP login URL :

```yaml
carvetrace:
  auth:
    sign-in-url: https://login.example.com/oauth/authorize?client_id=carvetrace&response_type=code
```

The SPA still appends `&rd=<encoded path>` after the configured URL, so
ensure your IdP tolerates the extra parameter (most do — it gets ignored
if unknown).

## Pattern 1 : oauth2-proxy sidecar (Kubernetes — recommended)

`oauth2-proxy` is the simplest path. Deploy it as a sidecar in front of the
CarveTrace container ; route all ingress through it.

### Pod template

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: carvetrace
spec:
  replicas: 1
  selector:
    matchLabels: { app: carvetrace }
  template:
    metadata:
      labels: { app: carvetrace }
    spec:
      containers:
        - name: oauth2-proxy
          image: quay.io/oauth2-proxy/oauth2-proxy:v7.6.0
          args:
            - --provider=oidc
            - --oidc-issuer-url=https://your-idp.example.com/realms/yours
            - --client-id=carvetrace
            - --client-secret=$(OIDC_CLIENT_SECRET)
            - --cookie-secret=$(COOKIE_SECRET)
            - --email-domain=*
            - --upstream=http://127.0.0.1:8080/
            - --http-address=0.0.0.0:4180
            - --pass-user-headers=true
            - --pass-access-token=false
            - --set-xauthrequest=true
            - --scope=openid profile email groups
          envFrom:
            - secretRef: { name: oauth2-proxy-secrets }
          ports:
            - containerPort: 4180

        - name: carvetrace
          image: aryamind/carvetrace-cli:0.2.3
          args:
            - serve
            - --carve-data=/data
            - --bind=127.0.0.1
            - --port=8080
            - --rbac-enabled
            - --rbac-header-source=oauth2-proxy
            - --public-key=/keys/producer.pub.pem
            - --signing-key=/keys/producer.priv.pem
          volumeMounts:
            - { name: carve-data, mountPath: /data }
            - { name: producer-keys, mountPath: /keys, readOnly: true }
          ports:
            - containerPort: 8080
              # Localhost-only — only oauth2-proxy reaches it.
      volumes:
        - name: carve-data
          persistentVolumeClaim:
            claimName: carvetrace-data
        - name: producer-keys
          secret:
            secretName: producer-keys
```

The `Service` exposes port 4180 (the proxy) ; the operator never reaches port
8080 from outside the pod.

## Pattern 2 : Traefik IngressRoute with OIDC middleware

For clusters that already run Traefik :

```yaml
apiVersion: traefik.io/v1alpha1
kind: Middleware
metadata:
  name: oidc-auth
spec:
  forwardAuth:
    address: http://oauth2-proxy.platform.svc:4180/oauth2/auth
    authResponseHeaders:
      - X-Forwarded-User
      - X-Forwarded-Email
      - X-Forwarded-Groups

---
apiVersion: traefik.io/v1alpha1
kind: IngressRoute
metadata:
  name: carvetrace
spec:
  entryPoints: [websecure]
  routes:
    - kind: Rule
      match: Host(`carvetrace.example.com`)
      services:
        - name: carvetrace
          port: 8080
      middlewares:
        - name: oidc-auth
```

In this pattern, point `carvetrace.rbac.header-source: traefik` so the filter
reads `X-Forwarded-User` + `X-Forwarded-Groups`.

## Pattern 3 : nginx with `auth_request`

For a bare-metal / VM deployment without Kubernetes :

```nginx
server {
  listen 443 ssl http2;
  server_name carvetrace.example.com;

  ssl_certificate     /etc/letsencrypt/live/carvetrace/fullchain.pem;
  ssl_certificate_key /etc/letsencrypt/live/carvetrace/privkey.pem;

  # Hand authentication to oauth2-proxy running locally on :4180.
  location = /oauth2/auth {
    internal;
    proxy_pass         http://127.0.0.1:4180;
    proxy_set_header   Host             $host;
    proxy_set_header   X-Real-IP        $remote_addr;
    proxy_set_header   X-Original-URI   $request_uri;
  }

  location /oauth2/ {
    proxy_pass         http://127.0.0.1:4180;
    proxy_set_header   Host             $host;
    proxy_set_header   X-Real-IP        $remote_addr;
    proxy_set_header   X-Forwarded-Proto https;
  }

  location / {
    auth_request /oauth2/auth;
    error_page 401 = /oauth2/sign_in;

    auth_request_set $user   $upstream_http_x_auth_request_user;
    auth_request_set $email  $upstream_http_x_auth_request_email;
    auth_request_set $groups $upstream_http_x_auth_request_groups;
    proxy_set_header X-Auth-Request-User   $user;
    proxy_set_header X-Auth-Request-Email  $email;
    proxy_set_header X-Auth-Request-Groups $groups;

    proxy_pass http://127.0.0.1:8080;
  }
}
```

Keep `carvetrace.rbac.header-source: oauth2-proxy` since the headers nginx
forwards are the oauth2-proxy ones.

## Identity provider walkthroughs

### Okta

1. **Applications → Create App Integration → OIDC – Web Application.**
2. Set sign-in redirect URI to `https://carvetrace.example.com/oauth2/callback`.
3. Sign-out redirect to `https://carvetrace.example.com/oauth2/sign_out`.
4. Under **Sign On → OpenID Connect ID Token**, add a **Groups** claim
   filtering on `Matches regex .*` so all assigned groups land in the ID token.
5. Copy the Client ID + Client Secret + Okta domain.
6. oauth2-proxy args :
   ```
   --provider=oidc
   --oidc-issuer-url=https://<your-okta-domain>/oauth2/default
   --client-id=<id>
   --client-secret=<secret>
   --scope=openid profile email groups
   ```
7. In CarveTrace's `role-mappings`, list the Okta group names you assigned in
   the application's **Assignments** tab.

### Azure AD (Entra ID)

1. **Microsoft Entra ID → App registrations → New registration.**
2. Redirect URI : `https://carvetrace.example.com/oauth2/callback`.
3. Add an **API permission** for Microsoft Graph → `User.Read` (default).
4. **Token configuration → Add groups claim** → select **Security groups** ;
   choose **Group ID** (or **sAMAccountName** if you prefer readable names).
5. Generate a client secret under **Certificates & secrets**.
6. Note your tenant ID + client ID + secret.
7. oauth2-proxy args :
   ```
   --provider=oidc
   --oidc-issuer-url=https://login.microsoftonline.com/<tenant-id>/v2.0
   --client-id=<client-id>
   --client-secret=<secret>
   --scope=openid profile email groups
   ```
8. In CarveTrace's `role-mappings`, list either the group object IDs (UUIDs)
   or the readable names, matching the claim format you chose in step 4.

### Keycloak

1. Create a realm (or use an existing one).
2. **Clients → Create client.** Type = **OpenID Connect**. Client ID =
   `carvetrace`. Standard flow ON. Service-account roles OFF.
3. Redirect URI : `https://carvetrace.example.com/oauth2/callback`.
4. Under **Client scopes → carvetrace-dedicated → Add mapper → Group Membership** ;
   set the token claim name to `groups` and uncheck **Full group path**.
5. Generate the client secret under **Credentials**.
6. Create the realm groups (e.g. `carvetrace-admins`) and assign users.
7. oauth2-proxy args :
   ```
   --provider=keycloak-oidc
   --oidc-issuer-url=https://keycloak.example.com/realms/<realm>
   --client-id=carvetrace
   --client-secret=<secret>
   --scope=openid profile email groups
   ```

### Google Workspace

1. **Google Admin → Apps → Web and mobile apps → Add app → SAML/OIDC** doesn't
   work for fine-grained groups ; use **Google Cloud Console → APIs & Services →
   Credentials → OAuth 2.0 Client IDs** instead.
2. Authorized redirect URI : `https://carvetrace.example.com/oauth2/callback`.
3. Group claims are NOT in the ID token by default. Two options :
   * **Cloud Identity Premium** : expose group membership claims via the
     Cloud Identity API ; oauth2-proxy then queries it with a separate
     service-account credential. See the oauth2-proxy `--google-group` flag.
   * **Email-domain rule** : skip groups, use `oauth2-proxy --email-domain=
     example.com` and rely on a single CarveTrace role for everyone in the
     domain.
4. For the first option, add `--google-admin-email=admin@example.com` +
   `--google-service-account-json=/secrets/sa.json` + repeat `--google-group=`
   for each group you want to admit.

## Security considerations

* **Always bind CarveTrace itself to `127.0.0.1` when behind a proxy.** The
  proxy is the only thing that should reach the API socket. The
  StartupSecurityCheck refuses to start with a non-loopback bind unless RBAC
  is enabled — defense in depth.

* **Audit log goes to stdout/file**, not RocksDB. CarveTrace's own audit log
  is separate from the cryptographically-anchored event chain.

* **Header spoofing**. Anyone who can reach port 8080 directly can forge
  `X-Auth-Request-User` and impersonate any user. Keep the API socket on
  loopback. If you bind to a private network, run a host-level firewall rule
  that drops every connection not originating from the proxy.

* **Group name drift**. Periodically reconcile the `role-mappings` list against
  the IdP — a renamed group silently demotes everyone to `NONE`.

* **CSRF is disabled**. The API is stateless ; no session cookies. The SPA is
  served from the same origin, so cross-origin requests are blocked by browsers
  before they reach the auth layer.

## Audit logging in all modes

Every access decision lands in the dedicated `AUDIT` SLF4J logger as a
single-line JSON record, regardless of which mode the server runs in. The
`outcome` field carries a mode-specific marker so log analysis can filter,
correlate, or alert appropriately :

| Mode                              | `outcome` value                  |
|-----------------------------------|----------------------------------|
| Normal RBAC, group mapped         | `ACCESS_GRANTED`                 |
| Normal RBAC, group unmapped       | `ACCESS_DENIED`                  |
| `--no-rbac-enabled` (operator opt-out) | `ACCESS_GRANTED_RBAC_DISABLED`   |
| Localhost bypass (loopback + no headers) | `ACCESS_GRANTED_LOCAL_BYPASS`    |

The two dev-mode markers use distinct user labels too :
* `rbac-disabled` for `--no-rbac-enabled`.
* `local-dev` for the loopback bypass.

This means **no access reaches a service without an audit record**, and
compliance pipelines can easily distinguish production access from
development bypass.

Operation-level entries (RECONCILE_SUBMITTED, REPORT_SUBMITTED,
SPOTLIGHT_GENERATED, TSA_ANCHOR_MANUAL, VERIFY_COMPLETED) are emitted
*in addition to* the access entry, so a mutating call generates two
records : one for the access decision, one for the verdict / outcome.

To suppress dev-mode entries from a SIEM dashboard, filter on
`outcome` starting with `ACCESS_GRANTED_` and not equal to
`ACCESS_GRANTED`.

## Troubleshooting

### 401 redirect loops

Symptom : the SPA bounces between `/oauth2/sign_in` and `/`.

Cause : oauth2-proxy's session cookie isn't being received on the redirect.
Likely culprits :

* `--cookie-secure=true` on a non-HTTPS deploy.
* `--cookie-samesite=strict` blocking the redirect.
* `--cookie-domain` mismatching the host the browser sees.

### Authenticated but role = NONE

The user reached the API (auth headers populated) but no group in the headers
matches any entry in `role-mappings`. Two paths to fix :

1. Add the user to one of the mapped groups in the IdP, OR
2. Add the user's existing group to `role-mappings`.

The audit log will carry `"outcome":"ACCESS_DENIED"` entries when this happens.

### Insufficient permissions despite ADMIN

Verify the group claim is reaching CarveTrace. From the host :

```bash
curl -s -H "X-Auth-Request-User: alice@example.com" \
        -H "X-Auth-Request-Groups: platform-team" \
        http://127.0.0.1:8080/api/v1/auth/me | jq
```

If `role` comes back `ADMIN`, the wiring is correct ; the issue is in the
proxy → CarveTrace hop (probably a stripped header).

### Bind 0.0.0.0 refuses to start

Expected — see the StartupSecurityCheck error message. Pick a path :

1. Bind 127.0.0.1 + proxy (production pattern).
2. Bind 0.0.0.0 + `--rbac-enabled` + RBAC config.
3. Bind 0.0.0.0 + `--i-accept-no-auth` (testing only — every request becomes
   ADMIN).
