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

Off-site backups go to the Backblaze B2 bucket `tracepanic-homelab-backups` through Plakar. There is one encrypted store, `@b2`, at the bucket root. Plakar runs as root, and its store config lives in `/root/.config/plakar`.

Secrets, all root-only in `/root/.config/plakar-secrets/`:

- `b2.env`: the bucket endpoint and the B2 application key. The key needs the `readBucketRetentions` capability or store creation fails.
- `passphrase`: the store passphrase. Keep a copy in Proton Pass. Without it nothing can be restored.
- `ui.env`: `PLAKAR_UI_TOKEN` for the web UI.

`homelab-backup.timer` runs `/usr/local/sbin/homelab-backup` every night at 03:30, after Immich's 02:00 database dump. Each run makes two snapshots, both verified with `-check`:

| Tag | Contents | Left out |
|---|---|---|
| `immich` | `data/immich/photos`: originals, profile pictures and Immich's database dumps | `thumbs/` and `encoded-video/`, which Immich regenerates |
| `homelab` | All of `~/homelab`: repo, `.env` files, AdGuard config, service data | `data/immich` and AdGuard's DNS query log |

Both also carry the `nightly` tag. On Sundays the job also runs `check -fast` over the whole store.

```sh
sudo systemctl start homelab-backup          # run a backup now
journalctl -u homelab-backup -n 50           # last run's log
sudo plakar at @b2 ls -tag immich            # list snapshots for one tag
sudo plakar at @b2 restore -to /tmp/restore <snapshot>:/home/tracepanic/homelab/compose
```

The web UI runs as `plakar-ui.service` and is reachable only from the home network at `http://plakar.home.tracepanic.com`. Caddy refuses other clients, including Tailscale. Log in with the token from `sudo cat /root/.config/plakar-secrets/ui.env`.

Immich also writes its own database dump every night at 02:00 to `data/immich/photos/backups/`, which the `immich` snapshot picks up.

### Restoring the Immich database

Restore `data/immich/photos/backups/` from a snapshot, then follow the backup and restore page in the Immich docs.

### Pre-upgrade snapshots

`backups/pre-upgrade-<date>/` holds manual snapshots taken before risky upgrades: a full Immich database dump (`pg_dumpall`), the AdGuard config and the old compose files. Copies of host files from before a change live in `/root/pre-batch-<date>/`.

## Rebuilding the machine

1. Install Arch Linux with `linux-lts`. Create user `tracepanic` in the `wheel` and `docker` groups.
2. Install `docker docker-compose git beep tailscale smartmontools`. Enable `docker`, `systemd-networkd`, `tailscaled` and `smartd`.
3. Clone this repo to `~/homelab` and run `bin/host-sync apply`.
4. Enable `battery-alarm.service`. Link `bin/lab` to `/usr/local/bin/lab`.
5. Install `plakar`, add the `s3` integration, recreate the `@b2` store and the secrets in `/root/.config/plakar-secrets/`, then restore `data/` and every `.env` file from the latest `homelab` and `immich` snapshots.
6. Enable `homelab-backup.timer` and `plakar-ui.service`.
7. Run `docker network create proxy`, then `docker compose up -d` in each `compose/` stack. Start `dns` first.
