# personal-notes

Personal notes (vimwiki) and tasks (Backlog.md) in Qubes OS.

## Table of Contents

*   [Description](#description)
*   [Installation](#installation)
*   [Access Control](#access-control)
*   [Usage](#usage)

## Description

Creates the template `tpl-personal-notes` (from `debian-minimal`, with the
editing tools of `dev.install-common`, vimwiki and no toolchains) and the
qube `personal-notes`: blue, no network. The qube holds a full copy of the
notes repository and synchronises it with the Git server through a Qrexec
tunnel, every 15 minutes, with `lifeos-sync`.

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
sudo qubesctl --skip-dom0 --targets=sys-pgp state.apply personal-notes.configure-pgp
```

<!-- pkg:end:post-install -->

## Access Control

_Default policy_: `personal-notes` may call `qusal.ConnectTCP` only for the
Git server of the pillar, through the qube of the pillar. Every other
`qusal.ConnectTCP` call from it is denied. It may use the agent `lifeos` of
`sys-ssh-agent` without asking; no other qube may use that agent. It may
use `sys-pgp` without asking, and `sys-pgp` signs for it without asking
(`configure-pgp`); it never decrypts for it without asking.

## Usage

Once:

1.  In `sys-ssh-agent`, create the key of the agent `lifeos`, without a
    passphrase so that the timer can use it:
    `ssh-keygen -t ed25519 -N '' -f ~/.ssh/identities.d/lifeos/id_lifeos`
    (after `mkdir -m 0700 -p ~/.ssh/identities.d/lifeos`).
2.  Add its public key as a deploy key with write access to the notes
    repository, and only there.
3.  In `sys-pgp`, create the signing key of `personal-notes`, in its own
    GnuPG home and without a passphrase so that the timer can use it. With
    the user ID `<personal-notes@lifeos.invalid>`, `lifeos-sync` finds it by
    itself; a key made another way (for example with `sq`, as the `sys-pgp`
    README shows) needs its key ID set once in the repository:
    `git config user.signingKey KEYID`.

    ```sh
    mkdir -m 0700 -p ~/.gnupg/split-gpg/personal-notes
    gpg --homedir ~/.gnupg/split-gpg/personal-notes --batch \
      --pinentry-mode loopback --passphrase '' --quick-gen-key \
      'personal-notes <personal-notes@lifeos.invalid>' ed25519 sign never
    gpg --homedir ~/.gnupg/split-gpg/personal-notes --armor \
      --export personal-notes@lifeos.invalid > personal-notes.asc
    qvm-copy personal-notes.asc
    ```

4.  In `personal-notes`, import it and trust it ultimately (use the key ID
    for a key with another user ID); do the same for the key of every other
    device that writes notes:

    ```sh
    gpg --import ~/QubesIncoming/sys-pgp/personal-notes.asc
    gpg --with-colons --list-keys '<personal-notes@lifeos.invalid>' |
      awk -F: '/^fpr/{print $10 ":6:"; exit}' | gpg --import-ownertrust
    ```

5.  In `personal-notes`, create the word list, even empty:
    `~/.config/lifeos/forbidden-words`, one word or name per line, `#` for
    comments.
6.  Clone the repository to `~/src/lifeos`, or bare to
    `~/src/lifeos/.bare` with the worktree `~/src/lifeos/main`, checking
    the server's host key fingerprint on the first connection.
    `lifeos-sync` finds either, and sets up what a bare clone lacks.

Then the timer syncs by itself. `lifeos-sync` syncs now. Each commit is
signed. Each commit from the server is checked before it is used: it must be
signed by a key trusted at least fully here, because rebase checks nothing.
Commits made by hand are welcome: they, and their messages, are checked for
forbidden words before they leave, like everything else.

It stops, with a notification, only for a forbidden word, a commit it cannot
sign, a commit from the server without a trusted signature, a clash outside
the notes (notes keep both versions), or a day without a good sync. The last
result is in `~/.local/state/lifeos/status`.

Writing, in Vim (the wiki is `vimwiki/` of the repository, in Markdown;
EditorConfig keeps the style):

*   `,nn`: new capture in the inbox, frontmatter filled in. `note` does the
    same from a terminal.
*   `,nt`: today's daily note.
*   `,ni`: the inbox, one line per capture; Enter opens one, `q` closes.
*   `,ns`: sync now.
*   `,ww`: the wiki index; `:VimwikiTOC` writes a table of contents.

A capture or daily note left without any text is never saved.

Tasks use [Backlog.md](https://github.com/MrLesk/Backlog.md), one binary in
`~/.local/bin` of `personal-notes` (the qube has no network, and the
template's proxy passes only package mirrors). Pinned: `v2.0.4`, asset
`backlog-bun-linux-x64`, sha256
`232d64e6c565550519974df9d54911111e71942e2cff60b956eb8f72eee0f642`
(GitHub publishes the digest, no signature). In a disposable with network:

```sh
v=v2.0.4 f=backlog-bun-linux-x64
h=232d64e6c565550519974df9d54911111e71942e2cff60b956eb8f72eee0f642
curl -fL --proto =https -O \
  https://github.com/MrLesk/Backlog.md/releases/download/$v/$f
echo "$h  $f" | sha256sum -c && qvm-copy-to-vm personal-notes "$f"
```

In `personal-notes`:

```sh
install -m 0755 ~/QubesIncoming/*/backlog-bun-linux-x64 \
  ~/.local/bin/backlog
rm ~/QubesIncoming/*/backlog-bun-linux-x64
```

To upgrade, change the version and digest here, and repeat.

A commit without a trusted signature blocks every sync until its key is
trusted here. Do not edit the repository in the web interface: those commits
are not signed.
