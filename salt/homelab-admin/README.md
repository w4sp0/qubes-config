# homelab-admin

SSH administration of the homelab hosts.

## Table of Contents

*   [Description](#description)
*   [Installation](#installation)
*   [Access Control](#access-control)
*   [Usage](#usage)
    *   [Pillar](#pillar)
    *   [Key](#key)
    *   [Replace a key](#replace-a-key)

## Description

Creates an app qube named "homelab-admin", based on "tpl-ssh", for logins as
administrator to the homelab hosts. It is separate from
[homelab-ops](../homelab-ops/README.md), which runs third-party tools, so that
these tools cannot use the administration key. Do not install other tools or
browse the web in this qube.

Its netvm is "sys-tailscale", and its firewall allows only DNS and the
addresses set in the pillar. The key stays in the agent `homelab-admin` of
"sys-ssh-agent".

## Installation

The [ssh](../ssh/README.md), [sys-ssh-agent](../sys-ssh-agent/README.md) and
[sys-tailscale](../sys-tailscale/README.md) formulas must be installed. Set
the [pillar](#pillar) and create the [key](#key) first.

*   Top:

```sh
sudo qubesctl top.enable homelab-admin
sudo qubesctl --targets=homelab-admin state.apply
sudo qubesctl top.disable homelab-admin
```

*   State:

<!-- pkg:begin:post-install -->

```sh
sudo qubesctl state.apply homelab-admin.firewall
sudo qubesctl --skip-dom0 --targets=homelab-admin state.apply homelab-admin.configure
```

<!-- pkg:end:post-install -->

The state `homelab-admin.firewall` includes `homelab-admin.create`, which
creates the qube without a netvm. The netvm is set only after the firewall
rules are in place. If the state fails, the qube stays offline.

## Access Control

_Default policy_: only `homelab-admin` may `ask` to use the agent
`homelab-admin` of `sys-ssh-agent`, and it may not use other agents:

```qrexecpolicy
qusal.SshAgent +homelab-admin homelab-admin @default ask target=sys-ssh-agent default_target=sys-ssh-agent
qusal.SshAgent +homelab-admin @anyvm        @anyvm   deny
qusal.SshAgent *              homelab-admin @anyvm   deny
```

## Usage

### Pillar

The pillar must target `dom0` for the firewall and `homelab-admin` for the
hosts. The options `key_alias`, `proxy_jump` and `host_key` are optional, but
SSH refuses hosts without a known key:

```yaml
qusal:
  homelab-admin:
    firewall:
      - accept proto=tcp dsthost=192.0.2.10 dstports=22
    hosts:
      example:
        hostname: 192.0.2.10
        user: root
        host_key: ssh-ed25519 AAAA...
      behind-example:
        hostname: 198.51.100.10
        user: admin
        proxy_jump: example
        host_key: ssh-ed25519 AAAA...
```

### Key

Create the key in `sys-ssh-agent`, and add the public key to the hosts:

```sh
mkdir -m 0700 -p -- ~/.ssh/identities.d/homelab-admin
ssh-keygen -t ed25519 -C homelab-admin -f ~/.ssh/identities.d/homelab-admin/id_ed25519
```

The key exists only in `sys-ssh-agent`. Include that qube in your backups, or
you lose this access to all hosts together with the qube.

### Replace a key

Keep the old key on the hosts until the new one works, so that you do not lock
yourself out:

1.  Add the new public key to each host, next to the old one.
2.  In `homelab-admin`, verify that the agent holds only the new key, and log
    in to each host:

    ```sh
    ssh-add -l
    ssh -o BatchMode=yes HOST true
    ```

3.  Keep a session to the host open, remove the old public key from it, and
    log in again from a second terminal before you close the session.
