# otee-cloud-dev

Infrastructure code editing environment in Qubes OS.

## Table of Contents

*   [Description](#description)
*   [Installation](#installation)
*   [Access Control](#access-control)
*   [Usage](#usage)
    *   [Workflow](#workflow)
    *   [Private modules](#private-modules)
    *   [Network](#network)
    *   [Update the binaries](#update-the-binaries)

## Description

Creates an app qube named "otee-cloud-dev" to write infrastructure code and
documentation for OpenTofu, Terragrunt and Terramate, and a disposable
"disp-otee-cloud-dev" to test the code. Both use the template
"tpl-otee-cloud-dev", which has the editor, shell and dotfiles of the
[dev](../dev/README.md) formula. A disposable of the
[builder](../builder/README.md) formula downloads the pinned releases of
terragrunt, terramate and tflint, and the template installs each binary only
if its SHA-256 matches the pin in `binaries.jinja`.

The qube "otee-cloud-dev" is only for editing. It has no netvm, holds no
credentials, and nothing is built or tested in it. Providers and modules are
downloaded code, so they run in the disposable, which has no credentials
either. Its firewall allows HTTPS to public addresses only.

Plans and deployments need credentials and do not belong in these qubes.

## Installation

The [builder](../builder/README.md), [dev](../dev/README.md) and
[sys-git](../sys-git/README.md) formulas must be installed.

*   Top:

```sh
sudo qubesctl top.enable otee-cloud-dev
sudo qubesctl --targets=tpl-otee-cloud-dev,dvm-otee-cloud-dev,otee-cloud-dev state.apply
sudo qubesctl top.disable otee-cloud-dev
sudo qubesctl state.apply otee-cloud-dev.install-binary
sudo qubesctl state.apply otee-cloud-dev.firewall
proxy_target="$(qusal-report-updatevm-origin)"
if test -n "${proxy_target}"; then
  sudo qubesctl --skip-dom0 --targets="${proxy_target}" state.apply sys-net.install-proxy
fi
```

*   State:

<!-- pkg:begin:post-install -->

```sh
sudo qubesctl state.apply otee-cloud-dev.create
sudo qubesctl --skip-dom0 --targets=tpl-otee-cloud-dev state.apply otee-cloud-dev.install
sudo qubesctl state.apply otee-cloud-dev.install-binary
sudo qubesctl --skip-dom0 --targets=dvm-otee-cloud-dev state.apply otee-cloud-dev.configure-dvm
sudo qubesctl --skip-dom0 --targets=otee-cloud-dev state.apply otee-cloud-dev.configure
sudo qubesctl state.apply otee-cloud-dev.firewall
proxy_target="$(qusal-report-updatevm-origin)"
if test -n "${proxy_target}"; then
  sudo qubesctl --skip-dom0 --targets="${proxy_target}" state.apply sys-net.install-proxy
fi
```

<!-- pkg:end:post-install -->

The state `otee-cloud-dev.install-binary` runs in Dom0 after
`otee-cloud-dev.install`, because the template needs the pins and the Qrexec
service first. Restart the qubes based on `tpl-otee-cloud-dev` afterwards, as
they get the new binaries from the template only at start.

## Access Control

_Default policy_:

*   `denies` `all` qubes from calling `qusal.InstallBinary`, except
    disposables of `dvm-builder` installing `terragrunt`, `terramate` and
    `tflint` in `tpl-otee-cloud-dev`;
*   `allows` the disposables to fetch the repositories in the pillar from
    sys-git, and `denies` them any other repository, pushes, and the use of
    SSH and PGP keys;
*   `asks` to copy files between `otee-cloud-dev` and its disposables.

## Usage

### Workflow

1.  In `otee-cloud-dev`, edit the code and format it:

    ```sh
    tofu fmt -recursive
    terragrunt hcl fmt
    terramate fmt
    ```

2.  Test it in `disp-otee-cloud-dev` with
    [devrun](../dev/README.md#run-commands-in-a-disposable):

    ```sh
    devrun tflint --recursive
    devrun terramate generate --detailed-exit-code
    devrun terramate run --disable-safeguards=all -- \
      sh -c 'tofu init -backend=false -input=false && tofu validate'
    ```

    The safeguards of Terramate compare the work tree with the remote, but
    `devrun` does not send the Git history. For the same reason, `--changed`
    does not work there.

3.  Copy lock files and generated code back with `devrun --fetch PATH`, which
    puts them in `~/QubesIncoming`. Review them, and commit in
    `otee-cloud-dev`.

### Private modules

The disposables have no access to private repositories on a Git server. Push
the modules, with their tags, to [sys-git](../sys-git/README.md), and list
them in the pillar. Git then gets every URL that starts with one of the
prefixes from sys-git, so the `source` of the modules does not change:

```yaml
qusal:
  otee-cloud-dev:
    modules:
      prefixes:
        - https://github.com/example/
        - ssh://git@github.com/example/
        - git@github.com:example/
      repos:
        - example-module
```

Dom0 and `dvm-otee-cloud-dev` must both get the pillar. Then apply:

```sh
sudo qubesctl state.apply otee-cloud-dev.create
sudo qubesctl --skip-dom0 --targets=dvm-otee-cloud-dev state.apply otee-cloud-dev.configure-dvm
```

Restart `disp-otee-cloud-dev` afterwards. A module of these prefixes that is
not in the list fails to download.

### Network

`dvm-otee-cloud-dev` uses the default netvm. The pillar
`qusal:otee-cloud-dev:netvm` sets another one, and
`qusal:otee-cloud-dev:firewall` replaces the rules in `firewall.sls`.

Access to Git servers from `otee-cloud-dev` is described in
[dev](../dev/README.md#remotes-from-the-pillar).

### Update the binaries

Change the version in `url` in `binaries.jinja`, set `url_sha256` from the
release checksum file, and get `sha256` of the binary:

```sh
qvm-run --dispvm=dvm-builder --pass-io -- \
  'qusal-install-binary hash release NAME URL URL_SHA256 MEMBER'
```
