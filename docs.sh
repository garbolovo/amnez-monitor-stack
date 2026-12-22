#!/usr/bin/env bash
set -euo pipefail

# Bootstrap/update deploy for the amnez monitoring stack.
#
# Current host uses system Docker, with data under /var/lib/docker.
# The running monitoring project lives in /opt/monitoring-stack.
# This script only installs the deployment hook; it does not deploy containers
# or change Docker services. Run it on the server, not on the local Mac.
#
# How the deploy chain works:
# - Local Mac repo is where files are edited and committed.
# - GitHub remote "origin" is only a code copy; pushing there does not deploy.
# - Server remote "amnez-monitor" points to the bare repo below.
# - The bare repo stores Git history only; it has no working project files.
# - Pushing master to "amnez-monitor" triggers the post-receive hook.
# - The hook checks out master into WORK_TREE and runs Docker Compose there.
# - WORK_TREE is just deployed files for Docker; it is not the main Git repo.

GIT_DIR="/var/repo/amnez-monitoring-stack.git"
WORK_TREE="/opt/monitoring-stack"
BRANCH="master"

mkdir -p "$(dirname "$GIT_DIR")" "$(dirname "$WORK_TREE")"

if [ ! -d "$GIT_DIR" ]; then
  git init --bare "$GIT_DIR"
fi

git --git-dir="$GIT_DIR" symbolic-ref HEAD "refs/heads/$BRANCH"

cat >"$GIT_DIR/hooks/post-receive" <<'HOOK'
#!/usr/bin/env bash
set -euo pipefail

GIT_DIR="/var/repo/amnez-monitoring-stack.git"
WORK_TREE="/opt/monitoring-stack"
BRANCH="master"

umask 0022
mkdir -p "$WORK_TREE"

while read -r oldrev newrev refname; do
  if [ "$refname" = "refs/heads/$BRANCH" ]; then
    echo "[deploy] $BRANCH -> ${newrev:0:7}"

    git --git-dir="$GIT_DIR" --work-tree="$WORK_TREE" checkout -f "$BRANCH"
    git --git-dir="$GIT_DIR" --work-tree="$WORK_TREE" clean -fd

    if [ -f "$WORK_TREE/docker-compose.yml" ] || [ -f "$WORK_TREE/compose.yml" ] || [ -f "$WORK_TREE/compose.yaml" ]; then
      cd "$WORK_TREE"
      /usr/bin/docker compose pull || true
      /usr/bin/docker compose up -d --remove-orphans
    fi

    echo "[deploy] done"
  else
    echo "[deploy] push to $refname ignored (only $BRANCH auto-deploys)"
  fi
done
HOOK

chmod +x "$GIT_DIR/hooks/post-receive"

cat <<EOF
Deploy hook installed.

Bare repo:
  $GIT_DIR

Deploy work tree:
  $WORK_TREE

Deploy command from Mac:
  git push amnez-monitor master

Expected services:
  blackbox-exporter :9115
  cadvisor          :8081
  node-exporter     :9100
  zabbix-agent2     host network
EOF
