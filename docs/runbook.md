# Runbook

## Updating

### System packages

```sh
sudo pacman -Syu
```

Reboot afterwards if `linux-lts`, `systemd` or `glibc` were upgraded. Compare `uname -r` with `pacman -Q linux-lts`.

### Containers

Check what has a newer image before pulling. Read the release notes for anything that jumps a minor or major version.

- **Immich:** follow the release notes. When a release changes the pinned `redis` or `database` image digests, copy them from that release's `docker-compose.yml` into `compose/immich/compose.yml`. `IMMICH_VERSION=v3` in `.env` tracks the latest 3.x release.
- **AdGuard:** back up `config/adguard/` first. If AdGuard is down, the server and the whole network lose DNS.
- **Caddy:** patch updates are safe.

```sh
cd ~/homelab/compose/<stack> && docker compose pull && docker compose up -d
docker image prune -f
```

## Backups

Immich writes a database dump every night at 02:00 to `data/immich/photos/backups/`.

Off-site backups of `~/homelab` to Backblaze B2 with Plakar: not set up yet.

### Restoring the Immich database

Follow the backup and restore page in the Immich docs, using a dump from `data/immich/photos/backups/`.

### Pre-upgrade snapshots

`backups/pre-upgrade-<date>/` holds manual snapshots taken before risky upgrades: a full Immich database dump (`pg_dumpall`), the AdGuard config and the old compose files. Copies of host files from before a change live in `/root/pre-batch-<date>/`.

## Rebuilding the machine

1. Install Arch Linux with `linux-lts`. Create user `tracepanic` in the `wheel` and `docker` groups.
2. Install `docker docker-compose git beep tailscale smartmontools`. Enable `docker`, `systemd-networkd`, `tailscaled` and `smartd`.
3. Clone this repo to `~/homelab` and run `bin/host-sync apply`.
4. Enable `battery-alarm.service`. Link `bin/lab` to `/usr/local/bin/lab`.
5. Restore `data/` and every `.env` file from backup.
6. Run `docker network create proxy`, then `docker compose up -d` in each `compose/` stack. Start `dns` first.
