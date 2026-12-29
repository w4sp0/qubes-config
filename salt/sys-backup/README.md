# sys-backup

Send Qubes OS backups to a server.

## Table of Contents

*   [Description](#description)
*   [Installation](#installation)
*   [Access Control](#access-control)
*   [Usage](#usage)

## Description

Creates the template `tpl-sys-backup` and the qube `sys-backup`. The qube
passes encrypted backups from dom0 to a server over SSH. It has no netvm, it
reaches the server through a Qrexec tunnel. It keeps no data and no key: the
key is the agent `qubes-backup` of `sys-ssh-agent`.

The server runs `qubes-backup-store` as forced command for that key, so the
qube can add and read backups, but not change or delete them.

## Installation

The server comes from the private pillar, which dom0 and `tpl-sys-backup`
must get. `proxy` is the qube that connects to the server and needs the Qusal
TCP proxy:

```yaml
qusal:
  sys-backup:
    server:
      host: SERVER
      port: 22
      proxy: sys-tailscale
      host_key: ssh-ed25519 AAAA...
```

*   Top:

```sh
sudo qubesctl top.enable sys-backup
sudo qubesctl --targets=tpl-sys-backup state.apply
sudo qubesctl top.disable sys-backup
```

*   State:

<!-- pkg:begin:post-install -->

```sh
sudo qubesctl state.apply sys-backup.create
sudo qubesctl --skip-dom0 --targets=tpl-sys-backup state.apply sys-backup.install
```

<!-- pkg:end:post-install -->

### Schedule

Create the passphrase of the backups in dom0. Write it down on paper: without
it, no backup can be restored, and a copy in a qube is lost with the qube.

```sh
sudo install -d -m 0700 /etc/qusal-backup
sudo sh -c 'umask 077; tr -dc a-z0-9 </dev/urandom | head -c 25 |
  fold -w 5 | paste -sd - >/etc/qusal-backup/passphrase'
sudo cat /etc/qusal-backup/passphrase
```

Install the script in dom0:

```sh
sudo qubesctl state.apply sys-backup.schedule
```

The timers run only if the pillar of dom0 has a schedule, in the format of
`systemd.time(7)` and between 01:00 and 05:59:

```yaml
qusal:
  sys-backup:
    schedule: "Wed,Sun 03:00"
```

## Access Control

_Default policy_: `sys-backup` may call `qusal.ConnectTCP` only for the server
of the pillar, through the qube of the pillar. It may use the agent
`qubes-backup` of `sys-ssh-agent` without asking. No other qube may use that
agent, and `sys-backup` may use no other agent.

## Usage

Qubes with `include_in_backups` and the home of dom0 are backed up. A running
qube is saved as it was before it was started. Therefore, running qubes are
shut down and started again before the backup at night. Those that provide
network, `sys-tailscale` and `sys-ssh-agent` keep running. A qube that does
not shut down is not killed, you get a notification.

A backup also runs 15 minutes after the computer starts, without restarts.
Each backup is read back and verified. You get a notification when something
fails, and when the last verified backup is older than 5 days.

In dom0:

```sh
sudo qusal-backup scope            # what is backed up, what is restarted
sudo qusal-backup run              # back up now
sudo qusal-backup run --restart    # restart running qubes first
journalctl -u 'qusal-backup*'      # what happened
qvm-run -p sys-backup 'qusal-backup-remote list'
```

Restore qubes from a backup of that list:

```sh
qvm-backup-restore --dest-vm sys-backup \
  'qusal-backup-remote fetch NAME' QUBE
```

On a new computer, connect any qube to the server or copy the file from it.
You need only the file and the passphrase.
