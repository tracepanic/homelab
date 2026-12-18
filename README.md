# homelab

Config for `server1`, the home server. Everything needed to rebuild it lives here except secrets and data.

## Machine

| | |
|---|---|
| Hardware | HP EliteBook 840 G3, i7-6600U (4 threads), 8 GB RAM, 512 GB NVMe |
| OS | Arch Linux, `linux-lts` kernel |
| Address | `192.168.100.150`, static, Ethernet only. Wi-Fi is off. |
| DNS | The host and the LAN resolve through AdGuard on this machine |
| Power | Laptop battery acts as a UPS. On battery it beeps below 10% and shuts down cleanly at 5%. The lid switch is ignored. |
| Access | SSH with keys only. No password logins, no root login. Remote access only through Tailscale. |

## Layout

```
compose/<stack>/compose.yml   one Docker Compose project per service stack
config/<service>/             config files mounted into containers
host/                         files installed on the host itself (/etc, /usr/local)
bin/                          scripts: lab, host-sync
docs/                         runbooks
```

Not in git: `data/` (service data), `backups/`, every `.env` file and `config/adguard/` (holds the admin password hash, owned by root).

## Services

| Stack | What | Reached at |
|---|---|---|
| `immich` | Photo library and phone backup | `http://photos.home.tracepanic.com` at home, `https://server1.kooka-diphda.ts.net` anywhere on Tailscale |
| `caddy` | Reverse proxy for the `*.home` names, plain HTTP on port 80. Port 443 belongs to Tailscale Serve. | |
| `dns` | AdGuard Home, DNS for the network. Custom `*.home.tracepanic.com` names live in its DNS rewrites. | port 53. Admin UI at `http://dns.home.tracepanic.com` |
| `dashboard` | Beszel: live and historical graphs for CPU, memory, disks, network, temperatures and each container. The agent reads Docker through a read-only socket proxy and talks to the hub over a shared Unix socket. | `http://dash.home.tracepanic.com` at home, `https://server1.kooka-diphda.ts.net:8443` on Tailscale |
| Plakar UI | Browse and restore backups from the local store. Runs on the host as `plakar-ui.service`, not in Docker. | `http://plakar.home.tracepanic.com`, home network only |

Stacks that sit behind Caddy join the external Docker network `proxy`. Create it once on a new machine with `docker network create proxy`.


## Remote access: Tailscale

The server is `server1` on the tailnet `kooka-diphda.ts.net`, at `100.121.253.121`. Nothing is exposed to the public internet.

- **At home:** devices use AdGuard and the `*.home.tracepanic.com` names.
- **Away:** devices reach `https://server1.kooka-diphda.ts.net` (Immich), `https://server1.kooka-diphda.ts.net:8443` (dashboard) and SSH to `server1`. DNS stays with the local network. No tailnet nameserver points at AdGuard, by design.
- The server runs with `--accept-dns=false` so AdGuard stays its resolver.
- HTTPS for Immich comes from Tailscale Serve, which forwards to Caddy:

```sh
sudo tailscale up --hostname=server1 --accept-dns=false
sudo tailscale serve --bg --https=443 http://127.0.0.1:80
sudo tailscale serve --bg --https=8443 http://127.0.0.1:3010
```

Caddy routes `server1.kooka-diphda.ts.net` to Immich. Serve keeps its config across reboots.

## Everyday commands

```sh
cd ~/homelab/compose/<stack>
docker compose pull && docker compose up -d    # update a stack
docker compose logs -f                         # follow logs
```

## Experiments: `lab`

Throwaway work such as fuzz runs goes in `~/lab/<name>/`, never loose in the home directory. Each experiment is its own Compose project named `lab-<name>`, so it can be removed without leftovers.

```sh
lab new <name>          # scaffold ~/lab/<name> with src/, data/, logs/ and compose.yml
lab up <name> [svc]     # start services
lab run <name> <svc>    # one-off container, removed on exit
lab logs <name>         # follow logs
lab sh <name> <svc>     # shell into a running service
lab down <name>         # stop, keep files and volumes
lab rm <name>           # delete containers, volumes, local images and the directory
lab ls                  # list experiments
lab orphans             # find lab containers or volumes whose directory is gone
```

New experiments are capped at 3 CPUs and 4 GB of RAM so the services keep running. Edit `compose.yml` to change that.

`~/lab` is not in this repo. Experiments that matter have their own repositories.

## Host files: `host-sync`

`host/` mirrors the files changed on the host, at their real paths. They are copies, not symlinks, so a file you can edit without sudo never controls root's config.

```sh
bin/host-sync status    # which live files differ from the repo
bin/host-sync diff      # show the differences
bin/host-sync pull      # copy live files into the repo after editing on the host
bin/host-sync apply     # install repo files onto the host with sudo
```

After `apply`, reload what changed: `sshd`, `systemd-networkd`, `docker` or `systemd-logind`.

## More

- [docs/runbook.md](docs/runbook.md): updates, backups and restores, rebuilding the machine.
- New services: every `*.home.tracepanic.com` name already resolves to the server, so only Caddy needs a new site block.
