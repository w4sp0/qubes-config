# personal-notes

Personal notes (vimwiki) and tasks (Backlog.md) in Qubes OS.

## Table of Contents

*   [Description](#description)
*   [Installation](#installation)
*   [Access Control](#access-control)
*   [Usage](#usage)

## Description

Creates the template `tpl-personal-notes` (from `debian-minimal`, with the
editing tools of `dev.install-common` and no toolchains) and the qube
`personal-notes`: blue, no network. The qube holds a full copy of the notes
repository and synchronises it with the Git server through a Qrexec tunnel,
every 15 minutes, with `lifeos-sync`.

## Installation

The tunnel ends in the qube on the tailnet, which needs the Qusal TCP proxy
(`sys-tailscale` installs it, see its `install.sls`). The Git server comes
from the private pillar:

```yaml
qusal:
  personal-notes:
    git:
      host: GIT_SERVER
      port: 22
      proxy: QUBE_ON_THE_TAILNET
```

*   Top:

```sh
sudo qubesctl top.enable personal-notes
sudo qubesctl --targets=tpl-personal-notes,personal-notes state.apply
sudo qubesctl top.disable personal-notes
```

*   State:

<!-- pkg:begin:post-install -->

```sh
sudo qubesctl state.apply personal-notes.create
sudo qubesctl --skip-dom0 --targets=tpl-personal-notes state.apply personal-notes.install
sudo qubesctl --skip-dom0 --targets=personal-notes state.apply personal-notes.configure
```

<!-- pkg:end:post-install -->

## Access Control

_Default policy_: `personal-notes` may call `qusal.ConnectTCP` only for the
Git server of the pillar, through the qube of the pillar. Every other
`qusal.ConnectTCP` call from it is denied.

## Usage

Once, in `personal-notes`:

1.  Add `~/.ssh/id_lifeos.pub` as a deploy key with write access to the
    notes repository, and only there.
2.  Create the word list, even empty: `~/.config/lifeos/forbidden-words`,
    one word or name per line, `#` for comments.
3.  Clone the repository to `~/src/lifeos`, checking the server's host key
    fingerprint on the first connection.

Then the timer syncs by itself. `lifeos-sync` syncs now. It stops, with a
notification, only for a forbidden word, for a clash outside the notes
(notes keep both versions), or after a day without a good sync. The last
result is in `~/.local/state/lifeos/status`.
