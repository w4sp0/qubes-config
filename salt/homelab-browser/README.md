# homelab-browser

Disposable browser for the homelab web interfaces.

## Table of Contents

*   [Description](#description)
*   [Installation](#installation)
*   [Usage](#usage)
    *   [Firewall](#firewall)

## Description

Creates a named disposable "disp-homelab-browser", and its disposable template
"dvm-homelab-browser", to open the web interfaces of the homelab. Both use the
template "tpl-browser" and have "sys-tailscale" as netvm. Their firewall allows
only DNS and the addresses set in the pillar, so the browser cannot open web
sites on the internet.

The disposable forgets everything at shutdown, which includes cookies, logins
and downloads.

## Installation

The [browser](../browser/README.md) and
[sys-tailscale](../sys-tailscale/README.md) formulas must be installed. Set
the [firewall](#firewall) pillar first.

*   Top:

```sh
sudo qubesctl top.enable homelab-browser
sudo qubesctl state.apply
sudo qubesctl top.disable homelab-browser
```

*   State:

<!-- pkg:begin:post-install -->

```sh
sudo qubesctl state.apply homelab-browser.firewall
```

<!-- pkg:end:post-install -->

The state `homelab-browser.firewall` includes `homelab-browser.create`, which
creates the qubes without a netvm. The netvm is set only after the firewall
rules are in place. If the state fails, the qubes stay offline.

## Usage

Open the browser from the menu of `disp-homelab-browser`. Shut the qube down
when you are done, as it does not do this when the browser closes:

```sh
qvm-shutdown disp-homelab-browser
```

### Firewall

Set the allowed addresses in the pillar, with one `qvm-firewall` rule in each
line. DNS and the final `drop` are added by the state. Without this pillar,
only DNS is allowed:

```yaml
qusal:
  homelab-browser:
    firewall:
      - accept proto=tcp dsthost=192.0.2.10 dstports=443
```

Apply `homelab-browser.firewall` again after each change. This disconnects a
running disposable for a moment.

The key `qusal:homelab-browser:netvm` selects a different netvm.

Verify the result, the last rule must be `drop`:

```sh
qvm-firewall disp-homelab-browser list
```
