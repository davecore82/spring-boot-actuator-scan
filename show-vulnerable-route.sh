#!/usr/bin/env bash
# Sweeps every Route in the cluster, confirms which ones are genuinely
# Spring Boot Actuator-backed (via the /actuator/health content-type
# signature, to avoid false positives from catch-all apps), then prints
# which of those routes has a CRITICAL actuator endpoint exposed.
set -u

ENDPOINTS=(info env configprops heapdump threaddump logfile mappings beans metrics loggers shutdown)
TIMEOUT=4
CRITICAL_EPS="env configprops heapdump logfile shutdown loggers"

vulnerable_routes=()

oc get routes -A -o json | jq -r '
  .items[] |
  [.metadata.namespace, .metadata.name, .spec.host, (.spec.path // "-"), (if .spec.tls then "https" else "http" end)] |
  @tsv
' | while IFS=$'\t' read -r ns name host path scheme; do
  [ "$path" = "-" ] && path=""
  base="${scheme}://${host}${path}"

  health_ctype=$(curl -skS -o /dev/null -w '%{content_type}' --max-time "$TIMEOUT" "${base}/actuator/health" 2>/dev/null)
  case "$health_ctype" in
    *actuator*) : ;;
    *) continue ;;
  esac

  critical_found=()
  for ep in "${ENDPOINTS[@]}"; do
    code=$(curl -skS -o /dev/null -w '%{http_code}' --max-time "$TIMEOUT" "${base}/actuator/${ep}" 2>/dev/null)
    if [ "$code" = "200" ]; then
      case " $CRITICAL_EPS " in
        *" $ep "*) critical_found+=("$ep") ;;
      esac
    fi
  done

  if [ "${#critical_found[@]}" -gt 0 ]; then
    echo "VULNERABLE ROUTE: $base  (namespace=$ns route=$name)"
    echo "  exposed critical endpoints: ${critical_found[*]}"
  else
    echo "safe: $base  (namespace=$ns route=$name) - actuator present, no critical endpoints exposed"
  fi
done
