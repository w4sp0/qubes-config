{#
SPDX-FileCopyrightText: 2026 w4sp0

SPDX-License-Identifier: AGPL-3.0-or-later
#}

{#
The editing tools of every dev template (dotfiles, vim, tmux, xclip, mdl,
offline dictionaries), without the toolchains. Added here: notify-send and
dunst (the notification server), so that lifeos-sync can tell you when it
stops, and vimwiki (EditorConfig is part of Vim 9.1). The forwarder to the `lifeos` agent of sys-ssh-agent starts at boot:
the key never enters the qube.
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
      - vim-vimwiki

"{{ slsdotpath }}-ssh-agent-forwarder":
  service.enabled:
    - require:
      - sls: dev.install-common
    - name: qusal-ssh-agent-forwarder@lifeos.service

{% endif -%}
