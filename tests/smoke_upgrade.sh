#!/usr/bin/env bash
set -euo pipefail

baseline_ref=${1:?Usage: bash tests/smoke_upgrade.sh BASELINE_GIT_REF}
fixture="boardoil-smoke-$$-$RANDOM-$RANDOM"
container="$fixture-app"
baseline_image="$fixture:baseline"
candidate_image="$fixture:candidate"
clean_data="$fixture-clean"
upgrade_data="$fixture-upgrade"
backup_data="$fixture-backup"
base_url=
token=

cleanup() {
    local status=$?
    if (( status != 0 )); then
        docker logs --tail 200 "$container" >&2 || true
    fi
    docker rm -f "$container" >/dev/null 2>&1 || true
    docker volume rm "$clean_data" "$upgrade_data" "$backup_data" >/dev/null 2>&1 || true
    docker image rm "$baseline_image" "$candidate_image" >/dev/null 2>&1 || true
}
trap cleanup EXIT

request() {
    local path=$1
    shift
    curl --fail --silent --show-error --max-time 10 "$@" "$base_url$path"
}

wait_for_health() {
    local address state
    for ((attempt = 0; attempt < 30; attempt++)); do
        state=$(docker inspect --format '{{.State.Status}}' "$container")
        if [[ $state != running ]]; then
            echo "BoardOil container is $state before becoming healthy." >&2
            return 1
        fi
        address=$(docker port "$container" 5000/tcp)
        base_url="http://$address"
        if curl --fail --silent --max-time 2 "$base_url/api/health" >/dev/null; then
            return 0
        fi
        sleep 2
    done
    echo "BoardOil health check timed out." >&2
    return 1
}

start_boardoil() {
    docker run --detach --name "$container" \
        --publish 127.0.0.1::5000 \
        --mount "type=volume,source=$2,target=/data" "$1" >/dev/null
    wait_for_health
}

stop_boardoil() {
    docker stop --time 20 "$container" >/dev/null
    if [[ $(docker inspect --format '{{.State.ExitCode}}' "$container") != 0 ]]; then
        echo "BoardOil did not shut down cleanly." >&2
        return 1
    fi
}

init_data() {
    docker run --rm --network none --entrypoint /bin/sh \
        --mount "type=volume,source=$1,target=/data" "$2" \
        -c 'printf "%s\n" "{\"allow_insecure_cookies\":false}" > /data/options.json'
}

json_request() {
    request "$1" -H 'Content-Type: application/json' --data "$2" "${@:3}"
}

login() {
    token=$(json_request /api/auth/machine/login "$login_payload" |
        jq -er '.data.accessToken | strings | select(length > 0)')
}

authenticated() {
    local path=$1
    shift
    request "$path" -H "Authorization: Bearer $token" "$@"
}

fixture_avatar() {
    printf '%s' 'iVBORw0KGgoAAAANSUhEUgAAAgAAAAIAAQAAAADcA+lXAAAANklEQVR42u3BAQEAAACCIP+vbkhAAQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAB8G4IAAAFjdVCkAAAAAElFTkSuQmCC' |
        base64 --decode
}

verify_data() {
    login
    echo "Checking board and card"
    authenticated "$board_path" | jq -e --argjson id "$card_id" '
        .data | .name == "Upgrade smoke board"
        and any(.columns[].cards[];
            .id == $id and .title == "Persistent card" and .description == "Created before upgrade")
    ' >/dev/null
    echo "Checking attachment bytes"
    authenticated "$board_path/attachments/$attachment_id/download" |
        cmp - <(printf '%s' "$attachment")
    echo "Checking profile image metadata and bytes"
    authenticated /api/users/me/profile-image |
        jq -e --arg path "$avatar_path" '.data.relativePath == $path' >/dev/null
    request "/images/$avatar_path" | cmp - <(fixture_avatar)
}

echo "Building baseline and candidate wrappers"
git archive "$baseline_ref:boardoil" | docker build --pull --tag "$baseline_image" -
docker build --pull --tag "$candidate_image" ./boardoil

echo "Testing candidate clean startup"
init_data "$clean_data" "$candidate_image"
start_boardoil "$candidate_image" "$clean_data"
stop_boardoil
docker rm "$container" >/dev/null

echo "Seeding baseline data"
init_data "$upgrade_data" "$baseline_image"
start_boardoil "$baseline_image" "$upgrade_data"
password="Smoke-Fixture-$RANDOM-$RANDOM!"
login_payload=$(jq -nc --arg password "$password" '{userName:"smoke-admin", $password}')
json_request /api/auth/register-initial-admin \
    "$(jq -c '. + {email:"smoke-admin@example.test", systemTimeZoneId:"UTC"}' <<<"$login_payload")" >/dev/null
login
board_id=$(authenticated /api/boards -H 'Content-Type: application/json' \
    --data '{"name":"Upgrade smoke board"}' | jq -er '.data.id | numbers')
board_path="/api/boards/$board_id"
card_id=$(authenticated "$board_path/cards" -H 'Content-Type: application/json' \
    --data '{"title":"Persistent card","description":"Created before upgrade","tagNames":[]}' |
    jq -er '.data.id | numbers')
attachment='Attachment created before upgrade.'
attachment_id=$(printf '%s' "$attachment" |
    authenticated "$board_path/cards/$card_id/attachments" \
        --form 'file=@-;filename=upgrade.txt;type=text/plain' | jq -er '.data.id | numbers')
avatar_path=$(fixture_avatar |
    authenticated /api/users/me/profile-image --form 'file=@-;filename=avatar.png;type=image/png' |
    jq -er '.data.relativePath | strings | select(length > 0)')
verify_data
stop_boardoil
docker rm "$container" >/dev/null

echo "Taking cold copy of the complete baseline volume"
docker run --rm --network none --entrypoint /bin/sh \
    --mount "type=volume,source=$upgrade_data,target=/source,readonly" \
    --mount "type=volume,source=$backup_data,target=/backup" "$baseline_image" \
    -c 'cp -a /source/. /backup/'

echo "Testing candidate upgrade against populated data"
start_boardoil "$candidate_image" "$upgrade_data"
verify_data
echo "Testing restart after upgrade"
stop_boardoil
docker start "$container" >/dev/null
wait_for_health
verify_data
stop_boardoil
docker rm "$container" >/dev/null

echo "Testing restored backup with the baseline wrapper"
start_boardoil "$baseline_image" "$backup_data"
verify_data
stop_boardoil
echo "BoardOil clean startup, populated upgrade, restart, and rollback passed."
