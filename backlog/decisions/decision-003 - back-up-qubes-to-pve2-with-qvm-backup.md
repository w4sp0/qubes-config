---
id: decision-003
title: back up qubes to pve2 with qvm-backup
date: '2026-12-29 18:00'
status: accepted
---
## Context
Backups are started by hand (TASK-026). The qubes with
`include_in_backups: True` hold about 19 GB. The computer usually runs for
about a week without a restart. dom0 has no network.
Qubes OS backs up a running qube as it was before it was started. A nightly
backup of qubes that run for a week would therefore hold data that is up to a
week old.
`wyng-backup` 0.8.4 is maintained (on Codeberg) and its Qubes add-on supports
4.3. It sends only changes, but it does not cover dom0, runs third-party code
as root in dom0, and needs an account on the server that can change and
delete files.
pve2 has the pool `backup` with 7 TB available. Its root is not encrypted, so
it is usable after a restart without a key.
## Decision
- Tool: `qvm-backup`, a full backup in each run. The backup is
  encrypted and authenticated in dom0.
- Scope: qubes with `include_in_backups: True`, and dom0 home. Templates and
  caches are left out, the formulas create them again.
- Target: the unprivileged container `qubes-backup` on pve2 (10.0.70.12, unit
  `live/lxc/qubes-backup` in homelab). It does only this, so that the backup
  qube has no account on the Proxmox host. Its 500 GB volume is on the pool
  `backup`, not encrypted.
- Path: the qube `sys-backup` has no netvm. It reaches only the SSH port of
  the container, through `qusal.ConnectTCP` to `sys-tailscale`.
- SSH key: agent `qubes-backup` in `sys-ssh-agent`, which only `sys-backup`
  may use.
- Account: the key has a forced command. `store` writes its input to a new
  file, and the server chooses the name. `fetch` reads one backup, for
  verification and restore. `verified` marks a backup that dom0 has verified,
  `list` shows the names. No finished backup can be changed or deleted. What
  can be read is encrypted.
- Passphrase: in `/etc/qusal-backup/passphrase`, mode 0600, owner root.
  Everyone with access to dom0 can read it, and they can read all qubes too.
  A copy is kept outside the computer, on paper. The copy in `vault` alone is
  not enough, because `vault` is in the backup.
- Running qubes: twice a week, Wednesday and Sunday at 03:00, the running
  qubes in the scope are shut down and started again before the backup, five
  minutes after a notification. A night that was missed is not made up for
  during the day. The backup reads the saved state. A qube that does not shut
  down is not killed, it is reported. `sys-tailscale` and `sys-ssh-agent` are
  not restarted, the backup needs them.
- After each start of the computer, a backup runs without restarts.
- Retention: 7 daily, 4 weekly and 3 monthly verified backups. The server
  deletes old ones, never the newest verified one. Backups that were not
  verified are deleted after 14 days, if a newer verified one exists. dom0
  cannot delete.
- Verification: after each backup, `qvm-backup-restore --verify-only`. The
  script also checks that every qube in the scope was verified.
- Report: a notification in dom0 on failure, and when the last verified
  backup is older than 5 days.
## Consequences
- Each run sends about 19 GB before compression. 14 backups need at most
  about 265 GB.
- At most about four days of work in a running qube can be lost, less for
  what was pushed to a Git server.
- Windows, tmux sessions and unsaved files in the restarted qubes are lost on
  these two nights.
- When pve2 or the tailnet is down, the run fails and is reported. The next
  run is a full backup again, so nothing has to be repaired.
- All copies are on one server. A second copy, for example on pve1, or on a
  USB disk away from home, is a separate task.
- TASK-026.03 runs in dom0 and marks the backup. TASK-026.04 runs in the
  container and counts only marked backups.
