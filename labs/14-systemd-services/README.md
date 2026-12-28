# Lab 14: systemd services and timers

Running the books API on a plain Linux VM the way production servers do: as a sandboxed systemd service that restarts on failure, logs to journald and is limited in memory and CPU. Includes a timer-driven backup job and the same app run as a container with Podman Quadlet.

## The idea in one minute

**systemd** starts and supervises almost every process on a modern Linux server. A **unit file** tells it how to run a program: what to start, when, as which user, what to do when it crashes, and what it may touch. Most of the security of a VM-hosted app comes from a few lines in this file.

A **timer** is systemd's replacement for cron, with logging, missed-run catch-up and no overlapping runs. **Podman Quadlet** lets you describe a container in the same style, and systemd generates the service.

## What's in here

| File | What it shows |
|------|---------------|
| `units/books-api.service` | `DynamicUser`, read-only system (`ProtectSystem=strict`), private /tmp and devices, no capabilities, syscall filter, restricted address families, memory and CPU limits, restart with a crash-loop limit |
| `units/books-backup.service` + `.timer` | A one-shot job every 6 hours with jitter, `Persistent=true` to catch up after downtime, a private state directory and 7-day retention |
| `quadlet/books-api.container` | The lab 02 image as a systemd-managed Podman container: read-only, no capabilities, health check that kills an unhealthy container, `podman auto-update` |
| `test.sh` | `systemd-analyze verify` on every unit, the timer schedule, and the unit Quadlet generates, all inside an Ubuntu 24.04 container |

## Try it on a VM

```bash
sudo install -m 755 books-api /usr/local/bin/books-api      # binary built in lab 02
sudo cp units/* /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable --now books-api books-backup.timer

systemctl status books-api
journalctl -u books-api -f                  # structured JSON logs from slog
systemd-analyze security books-api          # exposure score, with a line for each hardening directive
systemctl list-timers books-backup.timer
sudo systemctl kill -s SIGKILL books-api    # watch it restart 3 seconds later
```

## Useful commands I keep coming back to

| Task | Command |
|------|---------|
| Why did it fail? | `systemctl status <unit>` then `journalctl -u <unit> -b --no-pager` |
| Edit safely | `systemctl edit <unit>` (writes an override, keeps the original) |
| Boot time | `systemd-analyze blame` |
| Resource use | `systemd-cgtop` |

## Things I learned

- `DynamicUser=yes` creates a user that exists only while the service runs, so there's no account to forget about or log in as.
- `systemd-analyze security` turns hardening into a score you can improve one directive at a time.
- `StartLimitBurst` matters: without it a crashing service restarts forever and fills the disk with logs.
