#!/usr/bin/env bash
set -euo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
d() { docker --context desktop-linux "$@"; }

case "${1:---check}" in
  --check) args=(config --quiet);;
  --up) args=(up -d --build donation-recovery-candidate);;
  *) printf 'Uso: bash %s [--check|--up]\n' "$0" >&2; exit 2;;
esac

d network inspect solidarytech-local >/dev/null

d compose -f docker-compose.yaml config --format json |
  jq -e '
    .services["donation-service"] as $s
    | ($s.environment | {
        AWS_REGION, AWS_SQS_ENDPOINT, AWS_SQS_URL, DATABASE_URL, PORT
      }) as $env
    | if ($env | all(.[]; type == "string" and length > 0)) == false then
        error("Falta uma variável obrigatória do Donation no Compose base.")
      elif (($env.DATABASE_URL | test("^postgres(ql)?://")) and
            ($env.DATABASE_URL | split("@") | last |
              test("^donation-db(:[0-9]+)?/")) and
            ($env.AWS_SQS_ENDPOINT | test("^http://elasticmq(:[0-9]+)?(/|$)")) and
            ($env.AWS_SQS_URL | test("^http://elasticmq(:[0-9]+)?/")) and
            $env.PORT == "8082") == false then
        error("Banco, fila ou porta não correspondem ao LAB local esperado.")
      else
        {
          services: {
            "donation-recovery-candidate": {
              image: "solidarytech/donation-service:self-healing-lab",
              build: {context: $s.build.context, dockerfile: $s.build.dockerfile},
              container_name: "solidarytech-donation-recovery-candidate",
              environment: ($env | map_values(gsub("\\$"; "$$"))),
              ports: ["127.0.0.1:18083:8082"],
              networks: ["solidarytech"],
              restart: "no"
            }
          },
          networks: {
            solidarytech: {external: true, name: "solidarytech-local"}
          }
        }
      end
  ' |
  d compose --project-name solidarytech-self-healing-lab -f - "${args[@]}"
