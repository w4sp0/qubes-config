{#
SPDX-FileCopyrightText: 2026 w4sp0

SPDX-License-Identifier: AGPL-3.0-or-later
#}

{#
The editing tools of every dev template (dotfiles, vim, tmux, xclip, mdl,
offline dictionaries), without the toolchains. Added here: notify-send, so
that lifeos-sync can tell you when it stops.
#}

{% if grains['nodename'] != 'dom0' -%}

include:
  - utils.tools.common.update
  - dev.install-common

"{{ slsdotpath }}-installed":
  pkg.installed:
    - require:
      - sls: utils.tools.common.update
    - install_recommends: False
    - skip_suggestions: True
    - setopt: "install_weak_deps=False"
    - pkgs:
      - dunst
      - libnotify-bin

"{{ slsdotpath }}-ssh-agent-forwarder":
  service.enabled:
    - require:
      - sls: dev.install-common
    - name: qusal-ssh-agent-forwarder@lifeos.service
a% endif -%}
