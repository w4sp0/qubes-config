# homelab-dev

Homelab development environment in Qubes OS.

## Table of Contents

*   [Description](#description)
*   [Installation](#installation)
*   [Access Control](#access-control)
*   [Usage](#usage)
    *   [Workflow](#workflow)
    *   [Network](#network)
    *   [Update the binaries](#update-the-binaries)

## Description

Creates an app qube named "homelab-dev" to edit the homelab repository, and
a disposable "disp-homelab-dev" to validate it. Both use the template
"tpl-homelab-dev", which has the editor, shell and dotfiles of the
[dev](../dev/README.md) formula, the formatters `tofu fmt` and
`terragrunt hcl fmt`, the renderers `kubectl kustomize` and `helm`, the
validator kubeconform, and the linters yamllint, ShellCheck, hadolint,
codespell and gitlint, as well as uv and ruff for python.
A disposable of the [builder](../builder/README.md) formula downloads the
pinned releases of terragrunt and kubeconform, and the template installs
each binary only if its SHA-256 matches the pin in `binaries.jinja`.

The qube "homelab-dev" holds no credentials and has no netvm. It reaches
only sys-pgp, sys-git and sys-ssh-agent through Qrexec. Code that downloads
or runs less trusted content, such as `tofu init`, `helm template` or
`kubeconform`, runs in the disposable, whose firewall allows HTTPS to public
addresses only and drops private, link-local and tailnet ranges, so it
cannot reach the homelab management plane.

The cluster is operated from the [homelab-ops](../homelab-ops/README.md)
formula, the only one with cluster credentials. The hosts are administered
from [homelab-admin](../homelab-admin/README.md).

## Installation

The [builder](../builder/README.md), [dev](../dev/README.md) and
[sys-git](../sys-git/README.md) formulas must be installed.

*   Top:

```sh
sudo qubesctl top.enable homelab-dev
sudo qubesctl --targets=tpl-homelab-dev,dvm-homelab-dev,homelab-dev state.apply
sudo qubesctl top.disable homelab-dev
sudo qubesctl state.apply homelab-dev.install-binary
sudo qubesctl state.apply homelab-dev.firewall
proxy_target="$(qusal-report-updatevm-origin)"
if test -n "${proxy_target}"; then
  sudo qubesctl --skip-dom0 --targets="${proxy_target}" state.apply sys-net.install-proxy
fi
```

*   State:

<!-- pkg:begin:post-install -->

```sh
sudo qubesctl state.apply homelab-dev.create
sudo qubesctl --skip-dom0 --targets=tpl-homelab-dev state.apply homelab-dev.install
sudo qubesctl state.apply homelab-dev.install-binary
sudo qubesctl --skip-dom0 --targets=dvm-homelab-dev state.apply homelab-dev.configure-dvm
sudo qubesctl --skip-dom0 --targets=homelab-dev state.apply homelab-dev.configure
sudo qubesctl state.apply homelab-dev.firewall
proxy_target="$(qusal-report-updatevm-origin)"
if test -n "${proxy_target}"; then
  sudo qubesctl --skip-dom0 --targets="${proxy_target}" state.apply sys-net.install-proxy
fi
```

<!-- pkg:end:post-install -->

The state `homelab-dev.install-binary` runs in Dom0 after
`homelab-dev.install`, because the template needs the pins and the Qrexec
service first. Restart the qubes based on `tpl-homelab-dev` afterwards, as
they get the new binaries from the template only at start.

## Access Control

_Default policy_:

*   `denies` `all` qubes from calling `qusal.InstallBinary`, except
    disposables of `dvm-builder` installing `terragrunt` and `kubeconform`
    in `tpl-homelab-dev`;
*   `asks` to copy files from `homelab-dev` to `disp-homelab-dev`, and from
    the disposables back to `homelab-dev`, with those as default targets.

```qrexecpolicy
qusal.InstallBinary +terragrunt  @tag:qusal-builder  tpl-homelab-dev allow user=root
qusal.InstallBinary +kubeconform @tag:qusal-builder  tpl-homelab-dev allow user=root
qusal.InstallBinary *            @anyvm              tpl-homelab-dev deny
qubes.Filecopy * homelab-dev      @default ask default_target=disp-homelab-dev
qubes.Filecopy * disp-homelab-dev @default ask default_target=homelab-dev
```

The deny rules of `qusal.InstallBinary` are scoped to `tpl-homelab-dev`, so
they do not shadow the rules of `homelab-ops`, which pins `terragrunt` too.

## Usage

### Workflow

1.  In `homelab-dev`, clone the repository from sys-git, edit, and run the
    checks that need no network:

    ```sh
    git clone qrexec://@default/homelab
    cd homelab
    tofu fmt -check -recursive
    terragrunt hcl fmt --check
    yamllint .
    shellcheck kubernetes/ha-k8s/bootstrap/*.sh kubernetes/ha-k8s/scripts/*.sh
    hadolint osint-worker/Containerfile
    codespell
    ```

    Commit (signed through sys-pgp) and push to sys-git.

2.  In `disp-homelab-dev`, run the checks that download something. Get the
    code from sys-git, or with `qvm-copy` from `homelab-dev` for changes
    that are not committed yet:

    ```sh
    git clone qrexec://@default/homelab
    cd homelab/ha-k8s-proxmox/terraform/kubernetes
    tofu init -backend=false
    tofu validate
    cd ~/homelab/kubernetes/ha-k8s
    kubectl kustomize bootstrap/argocd | kubeconform -strict -summary
    ```

    Copy results that belong in the repository, such as an updated
    `.terraform.lock.hcl`, back with `qvm-copy`, and commit them in
    `homelab-dev`. Everything else is discarded when the disposable shuts
    down.

3.  In `homelab-ops`, pull and apply. Argo CD applies changes under
    `kubernetes/ha-k8s/` from Git, so most cluster changes need no step in
    `homelab-ops` at all.

Never copy a kubeconfig, a talosconfig or any token to `homelab-dev` or its
disposables.

### Network

`dvm-homelab-dev` uses the default netvm. Set another one with the pillar:

```yaml
qusal:
  homelab-dev:
    netvm: sys-firewall
```

The firewall rules are documented in `firewall.sls`, and the pillar
`qusal:homelab-dev:firewall` replaces them. They are set on
`dvm-homelab-dev`, whose disposables inherit them, and on
`disp-homelab-dev`.

### Update the binaries

Change the version in `url` in `binaries.jinja`, set `url_sha256` from the
release checksum file, and get `sha256` of the binary:

```sh
qvm-run --dispvm=dvm-builder --pass-io -- \
  'qusal-install-binary hash release NAME URL URL_SHA256 MEMBER'
```

Keep terragrunt at the version pinned by `homelab-ops`.
