#!/usr/bin/env bash
# Run the ingest and match servers at a reviewed commit, from images CI built (.github/workflows/alpha-images.yml).
# Run on the VM:
#   /opt/aomx/repo/deploy/alpha/deploy.sh <ingest-sha> [<match-sha>]     # match defaults to the ingest commit
#
# The chosen tags are written to /opt/aomx/compose.env, so every later `docker compose` call (logs, ps, exec) and
# the next operator see what is running. Before this they lived only in the shell of whoever last ran
# `export AOMX_IMAGE_TAG=...`, and on 2026-10-29 ingest and match were found running different commits with
# nothing on disk saying which.
#
# It also moves the operator code: after both servers are healthy it stages the same commit's source in
# /opt/aomx/releases/<sha> (only what the timers need, with production dependencies), points the /opt/aomx/repo
# symlink at it and runs the restore drill. Before this, the link was moved by hand and fell five weeks behind the
# images (2026-11-05 → 2026-12-13), so retention never learned about Pocket. Rolling back with an older commit
# moves the images and the link together. Applying migrations stays the reviewed manual step in README.md.
set -euo pipefail

INGEST_TAG="${1:?usage: deploy.sh <ingest-sha> [<match-sha>]}"
MATCH_TAG="${2:-$INGEST_TAG}"
REGISTRY=ghcr.io/danybgoode/
ENV_FILE=/opt/aomx/compose.env
COMPOSE=(docker compose -p aomx --env-file "$ENV_FILE" -f /opt/aomx/repo/deploy/alpha/compose.yml)

for t in "$INGEST_TAG" "$MATCH_TAG"; do
  case "$t" in *[!0-9a-f]*|"") echo "✗ '$t' is not a commit ID" >&2; exit 1;; esac
done

# Pull BEFORE touching anything: a commit CI has not built leaves the running servers alone.
docker pull -q "${REGISTRY}aomx-ingest:$INGEST_TAG" >/dev/null || { echo "✗ no image ${REGISTRY}aomx-ingest:$INGEST_TAG — run the Alpha images workflow for that commit" >&2; exit 1; }
docker pull -q "${REGISTRY}aomx-match:$MATCH_TAG" >/dev/null || { echo "✗ no image ${REGISTRY}aomx-match:$MATCH_TAG — run the Alpha images workflow for that commit" >&2; exit 1; }

# A restart ends every live match and duel without a result (2026-12-29: it threw two friends out of theirs).
if [ "${AOMX_END_LIVE_MATCHES:-0}" != 1 ] && [ "$(docker inspect -f '{{.State.Running}}' aomx-match-1 2>/dev/null)" = true ]; then
  live=$(docker exec aomx-match-1 node -e "fetch('http://127.0.0.1:8790/healthz').then(r=>r.json()).then(h=>{if(!Number.isInteger(h.matches))throw 0;console.log(h.matches+(h.duels??0))}).catch(()=>console.log('unknown'))" || echo unknown)
  if [ "$live" != 0 ]; then
    echo "✗ live matches and duels on the host: $live. Nothing was changed. Try again when they end, or set AOMX_END_LIVE_MATCHES=1 to end them." >&2
    exit 1
  fi
fi

[ -f "$ENV_FILE" ] && cp -p "$ENV_FILE" "$ENV_FILE.prev"
umask 077
printf 'AOMX_IMAGE_REGISTRY=%s\nAOMX_IMAGE_TAG=%s\nAOMX_MATCH_IMAGE_TAG=%s\n' "$REGISTRY" "$INGEST_TAG" "$MATCH_TAG" > "$ENV_FILE"

"${COMPOSE[@]}" up -d --no-build ingest match

for svc in ingest match; do
  for _ in $(seq 1 40); do
    s=$(docker inspect -f '{{.State.Health.Status}}' "aomx-$svc-1" 2>/dev/null || echo missing)
    [ "$s" = healthy ] && break
    sleep 3
  done
  [ "$s" = healthy ] || { echo "✗ aomx-$svc-1 is $s — previous tags are in $ENV_FILE.prev; re-run with them to roll back" >&2; exit 1; }
  echo "✓ aomx-$svc-1 healthy ($(docker inspect -f '{{.Config.Image}}' "aomx-$svc-1"))"
done

# The operator code: the timers (retention, backup, report, health, restore drill) run from /opt/aomx/repo.
RELEASES=/opt/aomx/releases
NODE_BIN=/opt/aomx/node/bin
release="$RELEASES/$INGEST_TAG"
if [ ! -f "$release/.aomx-release" ]; then
  stage=$(mktemp -d "$RELEASES/.stage-$INGEST_TAG-XXXXXX")
  trap 'rm -rf "$stage"' EXIT
  # The repo is public: no credentials. Only the paths the timers and operator scripts import.
  curl -fsSL "https://codeload.github.com/danybgoode/aomx/tar.gz/$INGEST_TAG" \
    | tar -xz --strip-components=1 -C "$stage" --wildcards \
      '*/package.json' '*/package-lock.json' '*/src/*' '*/scripts/*' '*/deploy/*' '*/db/*' '*/game/content/*' '*/game/i18n/*' \
    || { echo "✗ could not download the source for $INGEST_TAG; the servers are updated, the operator code is not" >&2; exit 1; }
  (cd "$stage" && PATH="$NODE_BIN:$PATH" npm ci --omit=dev --ignore-scripts --no-audit --no-fund --loglevel=error) \
    || { echo "✗ npm ci failed for $INGEST_TAG; the servers are updated, the operator code is not" >&2; exit 1; }
  echo "$INGEST_TAG" > "$stage/.aomx-release"
  rm -rf "$release"
  mv "$stage" "$release"
  trap - EXIT
fi
previous=$(readlink -f /opt/aomx/repo || true)
ln -sfn "$release" /opt/aomx/repo.next && mv -T /opt/aomx/repo.next /opt/aomx/repo
echo "✓ operator code → $release (was ${previous:-nothing})"
# The drill restores today's backup into a throwaway database with this code and compares counts.
if sudo -n systemctl start aomx-restore-drill.service; then
  echo "✓ restore drill passed"
else
  echo "✗ restore drill failed: journalctl -u aomx-restore-drill.service; roll back the link with: ln -sfn $previous /opt/aomx/repo" >&2
  exit 1
fi
# Keep the current release and the three newest others this script made.
ls -1dt "$RELEASES"/*/.aomx-release 2>/dev/null | xargs -r -n1 dirname | grep -vxF "$release" | tail -n +4 | xargs -r rm -rf

# Keep the running image and the two newest others per service: rollback targets without filling the boot disk.
for name in aomx-ingest aomx-match; do
  running=$(docker inspect -f '{{.Config.Image}}' "${name}-1" 2>/dev/null || true)
  docker images "${REGISTRY}${name}" --format '{{.Repository}}:{{.Tag}}' | grep -vxF "$running" | tail -n +3 \
    | xargs -r docker rmi >/dev/null 2>&1 || true
done
