# amnez-monitor-stack

Monitoring exporters on `amnez` (`185.230.191.112`): node-exporter,
cAdvisor, Blackbox Exporter and Zabbix Agent 2. Prometheus and Grafana
are maintained separately in `my-infra/monitoring-core-stack`.

## Current server layout

- System Docker: `/usr/bin/docker`, data in `/var/lib/docker`.
- Running Compose project: `monitoring-stack` in `/opt/monitoring-stack`.
- Bare Git repository: `/var/repo/amnez-monitoring-stack.git`.
- `.env` is needed for `ZBX_HOSTNAME`; preserve the server copy.
- All four services use JSON log rotation: 5 MB per file, two files.

## Deployment

`docs.sh` installs the server-side `post-receive` hook. It does not start
containers or change Docker services. Before installing it on the server,
back up the existing hook and `/opt/monitoring-stack` (including `.env`).

Pushing `master` to `amnez-monitor` triggers deployment. The `all` remote
also pushes to the server; pushing to `origin` only updates GitHub.

The hook checks out files into `/opt/monitoring-stack`, pulls images and runs
`docker compose up -d --remove-orphans`. Image tags currently use `latest`,
so deployment can update images and recreate containers.

Aligning repository files with the existing server configuration does not
require a deployment. Check the installed server hook separately: older
versions point to the obsolete snap Docker directory.

## Read-only validation

```sh
bash -n docs.sh
docker compose config --quiet
```

These checks do not start or restart containers. Do not execute `docs.sh`
on the local Mac: it writes server deployment paths.
