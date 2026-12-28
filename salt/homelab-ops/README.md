# homelab-ops

Homelab operations environment.

## Table of Contents

*   [Description](#description)
*   [Installation](#installation)
*   [Access Control](#access-control)
*   [Usage](#usage)
    *   [Related qubes](#related-qubes)
    *   [Firewall](#firewall)
    *   [Git over SSH](#git-over-ssh)
    *   [Credentials](#credentials)
    *   [Update the binaries](#update-the-binaries)

## Description

Creates an app qube named "homelab-ops" to operate the homelab: Proxmox
with OpenTofu and Terragrunt, the Talos ha-k8s cluster with talosctl,
kubectl, Helm, Cilium and Argo CD, and the Silo state bucket with mcli.
Distribution packages provide OpenTofu, kubectl, Helm, k9s and yq. A
disposable of the [builder](../builder/README.md) formula downloads the
pinned releases of talosctl, terragrunt, cilium, hubble, argocd,
kubeconform, kubectx, kubens and mcli, and the template "tpl-homelab-ops"
installs each binary only if its SHA-256 matches the pin in
`binaries.jinja`.

The qube uses "sys-tailscale" as its netvm, and its firewall allows only
DNS, HTTPS and the homelab management ports. It holds the kubeconfig and
talosconfig of the cluster, so it is the only qube with cluster-admin
access.

## Installation

The [builder](../builder/README.md) and
[sys-tailscale](../sys-tailscale/README.md) formulas must be installed.

*   Top:

```sh
sudo qubesctl top.enable homelab-ops
sudo qubesctl --targets=tpl-homelab-ops state.apply
sudo qubesctl top.disable homelab-ops
sudo qubesctl state.apply homelab-ops.install-binary
sudo qubesctl state.apply homelab-ops.firewall
sudo qubesctl --skip-dom0 --targets=homelab-ops state.apply homelab-ops.configure
```

*   State:

<!-- pkg:begin:post-install -->

```sh
sudo qubesctl state.apply homelab-ops.create
sudo qubesctl --skip-dom0 --targets=tpl-homelab-ops state.apply homelab-ops.install
sudo qubesctl state.apply homelab-ops.install-binary
sudo qubesctl state.apply homelab-ops.firewall
sudo qubesctl --skip-dom0 --targets=homelab-ops state.apply homelab-ops.configure
```

<!-- pkg:end:post-install -->

The state `homelab-ops.install-binary` runs in Dom0 after
`homelab-ops.install`, because the template needs the pins and the Qrexec
service first. Restart the qube `homelab-ops` afterwards, as it gets the new
binaries from the template only at start.

## Access Control

_Default policy_: `denies` `all` qubes from calling `qusal.InstallBinary`

Allow disposables of `dvm-builder` to install each pinned binary in
`tpl-homelab-ops`, for example:

```qrexecpolicy
qusal.InstallBinary +talosctl @tag:qusal-builder  tpl-homelab-ops allow user=root
qusal.InstallBinary +talosctl @anyvm              @anyvm          deny
```

`homelab-ops` may ask for one agent of sys-ssh-agent, the one set in the
pillar (see [Git over SSH](#git-over-ssh)), and for none without it.

## Usage

Clone the homelab repository through [sys-git](../sys-git/README.md) and
work from its root. Keep kubeconfig (`~/.kube/config`) and talosconfig
(`~/.talos/config`) only in this qube, never in `dvm-homelab-ops`.

The Silo client is `mcli`, not `mc` (on Fedora, `mc` is Midnight
Commander):

```sh
mcli alias set silo http://10.0.0.201:9000 "$SILO_ROOT_USER" "$SILO_ROOT_PASSWORD"
```

### Related qubes

This qube runs third-party tools, so it does not hold the key for logins as
administrator to the hosts:

*   Administrator logins: [homelab-admin](../homelab-admin/README.md).
*   Web interfaces: [homelab-browser](../homelab-browser/README.md).
*   Edits to the homelab repository: [homelab-dev](../homelab-dev/README.md).

### Firewall

The pillar replaces the default rules, which allow ICMP and HTTPS. DNS and the
final `drop` are added by the state. Do not allow SSH to hosts that are
administered from `homelab-admin`:

```yaml
qusal:
  homelab-ops:
    firewall:
      - accept proto=icmp
      - accept proto=tcp dstports=443
      - accept proto=tcp dsthost=192.0.2.0/24 dstports=6443
```

Apply `homelab-ops.firewall` again after each change. It also applies the
state `homelab-ops.create`.

### Git over SSH

The state `homelab-ops.configure` sets the SSH hosts and starts the forwarder
of the [agent](../sys-ssh-agent/README.md#client) at boot. Without `hosts` or
`agent` in the pillar, that part is removed. It is not needed to pull from
sys-git. The options `hostname`,
`user` and `host_key` are optional, but SSH refuses hosts without a known key:

```yaml
qusal:
  homelab-ops:
    agent: example-agent
    hosts:
      git.example.com:
        host_key: ssh-ed25519 AAAA...
```

The pillar must target `homelab-ops` for this, in addition to `dom0` for the
firewall. The state replaces `~/.ssh/config.d/homelab.conf`. After a change of
`agent`, apply `homelab-ops.create` too, for the policy, and restart the qube.

### Credentials

`PROXMOX_VE_API_TOKEN`, `AWS_ACCESS_KEY_ID` and `AWS_SECRET_ACCESS_KEY`
come from the vault qube. Load them into the shell only when needed, and do
not write them to shell startup files.

### Update the binaries

Change the version in `url` in `binaries.jinja`, set `url_sha256` from the
release checksum file, and get `sha256` of the binary:

```sh
qvm-run --dispvm=dvm-builder --pass-io -- \
  'qusal-install-binary hash release NAME URL URL_SHA256 MEMBER'
```

Keep talosctl at the Talos version of the cluster, argocd at the Argo CD
version of the cluster, and hubble at the minor version of Cilium.
