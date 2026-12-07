# spring-boot-actuator-scan

Sweeps every `Route` in an OpenShift cluster, confirms which ones are genuinely
Spring Boot Actuator-backed (via the `/actuator/health` content-type
signature, to avoid false positives from unrelated apps that return `200` for
any path), and reports which of those routes has a **critical** Actuator
endpoint (`env`, `configprops`, `heapdump`, `logfile`, `shutdown`, `loggers`)
reachable without authentication.

## Usage

Requires `oc` (logged in to the target cluster), `jq`, and `curl`.

```
./show-vulnerable-route.sh
```

Example output:

```
safe: http://some-app.apps.example.com  (namespace=foo route=some-app) - actuator present, no critical endpoints exposed
VULNERABLE ROUTE: http://other-app.apps.example.com  (namespace=bar route=other-app)
  exposed critical endpoints: env configprops heapdump logfile loggers
```

## Limitations

- Only checks the default `/actuator` base path. An app that overrides
  `management.endpoints.web.base-path` will not be detected.
- Read-only GET requests only (does not `POST /actuator/shutdown`).
