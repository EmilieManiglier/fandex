#!/usr/bin/env bash

set -o errexit
set -o nounset
set -o pipefail
if [[ "${TRACE-0}" == "1" ]]; then
  set -o xtrace
fi

if [[ "${1-}" =~ ^-*h(elp)?$ ]] || [[ $# -lt 1 ]]; then
  echo 'Usage: ./_kill.sh port1 [port2 ...]

- Kills programs by their listening port
- Stops Docker containers by their exposed port

You should not have to call this script manually.
It should be called by other scripts.

'
  exit
fi

cd "$(dirname "$0")"

main() {
  local whitelisted_programs=("docker" "firefox" "chrome" "arc")
  local ports=("$@")

  for port in "${ports[@]}"; do
    # kill local processes
    local pid
    pids=$(lsof -ti:"$port" || true)

    # loop through all pids
    for pid in $pids; do
      [[ -z "$pid" ]] && continue

      local cmd
      cmd=$(ps -p "$pid" || true)

      for program in "${whitelisted_programs[@]}"; do
        [[ "$cmd" =~ $program ]] && continue 2
      done

      kill -9 "$pid"
    done

    # kill docker containers
    if docker container ls --format "table {{.ID}}\t{{.Names}}\t{{.Ports}}" | grep -q ":$port"; then
      docker container ls --format "table {{.ID}}\t{{.Names}}\t{{.Ports}}" | grep ":$port" | awk '{print $1}' | xargs -r docker container stop
    fi
  done

}

main "$@"
