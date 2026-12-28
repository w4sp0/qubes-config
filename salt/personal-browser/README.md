# personal-browser

Personal browser that cannot reach the homelab management pages.

## Table of Contents

*   [Description](#description)
*   [Installation](#installation)
*   [Usage](#usage)
    *   [Firewall](#firewall)

## Description

Creates an app qube named "personal-browser", based on "tpl-browser", for
personal browsing with a permanent session. Its netvm is "sys-tailscale", and
its firewall allows the internet, but drops the networks `10.0.0.0/8` and
`100.64.0.0/10` (tailnet), except for the addresses set in the pillar.

Open the management pages of the homelab in
[homelab-browser](../homelab-browser/README.md) instead.

## Installation

The [browser](../browser/README.md) and
[sys-tailscale](../sys-tailscale/README.md) formulas must be installed. Set
the [firewall](#firewall) pillar first.

*   Top:

```sh
sudo qubesctl top.enable personal-browser
sudo qubesctl state.apply
sudo qubesctl top.disable personal-browser
```

*   State:

<!-- pkg:begin:post-install -->

```sh
sudo qubesctl state.apply personal-browser.firewall
```

<!-- pkg:end:post-install -->

The state `personal-browser.firewall` includes `personal-browser.create`,
which disconnects the qube. The netvm is set only after the firewall rules are
in place. If the state fails, the qube stays offline.

If the qube exists already, the state keeps its home directory and label.
Restart it afterwards, as the memory and vCPU settings apply at start.

## Usage

### Firewall

Set the exceptions in the pillar, with one `qvm-firewall` rule in each line.
They come before the `drop` rules, so allow only pages that you want to open
in this browser:

```yaml
qusal:
  personal-browser:
    firewall:
      - accept proto=tcp dsthost=10.0.0.10 dstports=443
```

Apply `personal-browser.firewall` again after each change. This disconnects
the qube for a moment, and discards rules that were added by hand.

The key `qusal:personal-browser:netvm` selects a different netvm.

Verify the result. The list must start with `dns`, and only the last rule may
accept everything:

```sh
qvm-firewall personal-browser list
```
