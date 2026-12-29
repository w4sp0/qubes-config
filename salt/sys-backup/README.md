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

## Access Control

_Default policy_: `sys-backup` may call `qusal.ConnectTCP` only for the server
of the pillar, through the qube of the pillar. It may use the agent
`qubes-backup` of `sys-ssh-agent` without asking. No other qube may use that
agent, and `sys-backup` may use no other agent.

## Usage

In dom0, list the backups on the server:

```sh
qvm-run -p sys-backup 'qusal-backup-remote list'
```
