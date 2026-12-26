#!/usr/bin/env bash
set -u

readonly lab=solidarytech-donation-recovery-candidate
readonly lab_url=http://127.0.0.1:18083/health/ready
readonly principal_url=http://127.0.0.1:8082/health/ready

log() { printf '%s %s\n' "$(date -u '+%Y-%m-%dT%H:%M:%S.%3NZ')" "$*"; }
fail() { log "ERRO: $*" >&2; exit 1; }

docker_lab() {
  timeout -k 2s 8s docker --context desktop-linux "$@"
}

probe() {
  curl -q --noproxy '*' --silent --max-time 2 \
    --output /dev/null --write-out '%{http_code}' "$1"
}

ready() {
  local http
  http=$(probe "$1") && [[ "$http" == 200 ]]
}

mode=${1:---check}
case "$mode" in
  --check|--watch);;
  *) fail "Use --check ou --watch.";;
esac

id=$(docker_lab container inspect --format '{{.Id}}' "$lab") ||
  fail "Container LAB não encontrado ou Docker indisponível."
[[ "$id" =~ ^[0-9a-f]{64}$ ]] || fail "ID de container inválido."

state() {
  docker_lab container inspect --format '{{.State.Status}}' "$id"
}

status=$(state) || fail "Não foi possível consultar o estado do LAB."
[[ "$status" == running ]] || fail "O LAB precisa começar em execução."
ready "$lab_url" || fail "O LAB precisa começar com HTTP 200."
ready "$principal_url" || fail "O principal precisa começar com HTTP 200."

if [[ "$mode" == --check ]]; then
  log "LAB e principal prontos: nenhuma ação executada."
  exit 0
fi

log "MONITORAMENTO ATIVO: pare apenas o LAB no outro terminal."
deadline=$((SECONDS + 60))

while (( SECONDS < deadline )); do
  status=$(state) || fail "O container original não pôde ser consultado."
  case "$status" in
    exited)
      http=$(probe "$lab_url")
      rc=$?
      [[ "$rc" -eq 7 && "$http" == 000 ]] ||
        fail "O LAB está parado, mas a conexão recusada não foi confirmada."
      ready "$principal_url" ||
        fail "Principal não está pronto; nenhuma ação executada."
      status=$(state) || fail "Não foi possível reconfirmar o estado do LAB."
      [[ "$status" == exited ]] ||
        fail "O estado do LAB mudou; nenhuma ação executada."
      (( SECONDS < deadline )) ||
        fail "Janela de monitoramento expirada; nenhuma ação executada."

      log "FALHA DETECTADA: LAB exited, conexão recusada (HTTP 000)."
      log "REMEDIAÇÃO: executando a única tentativa de docker start."
      docker_lab start "$id" ||
        fail "O start falhou ou expirou. Inspecione o LAB antes de tentar novamente."

      recovery_deadline=$((SECONDS + 30))
      while (( SECONDS < recovery_deadline )); do
        if ready "$lab_url"; then
          log "LAB RECUPERADO: HTTP 200."
          ready "$principal_url" ||
            fail "LAB recuperado, mas o principal não respondeu HTTP 200."
          log "ENSAIO APROVADO: principal HTTP 200 após a recuperação."
          exit 0
        fi
        sleep 1
      done
      fail "LAB não voltou a HTTP 200 na janela de verificação. Sem nova tentativa."
      ;;
    running)
      if ! ready "$lab_url"; then
        # O stop pode ter acontecido entre a inspeção e a chamada HTTP.
        status=$(state) || fail "Não foi possível reconfirmar o estado do LAB."
        [[ "$status" == exited ]] ||
          fail "LAB sem prontidão e não confirmado como parado; sem remediação."
        continue
      fi
      ;;
    *) fail "Estado inesperado do LAB: $status. Nenhuma ação executada.";;
  esac
  sleep 1
done

fail "Nenhuma parada confirmada na janela de 60 s. Nenhuma ação executada."
