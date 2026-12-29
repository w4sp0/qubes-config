{#
SPDX-FileCopyrightText: 2026 Radek Janik <cyberwassp@gmail.com>

SPDX-License-Identifier: AGPL-3.0-or-later
#}

{#
Control groups and qube shortcuts for i3. The main config comes from
'dotfiles.copy-dom0'. This part names qubes, so it is not in the dotfiles.
#}

{% if grains['nodename'] == 'dom0' -%}

{%- import slsdotpath ~ "/gui-user.jinja" as gui_user -%}

"{{ slsdotpath }}-desktop-i3-rts-config":
  file.recurse:
    - name: {{ gui_user.gui_user_home }}/.config/i3/config.d
    - source: salt://{{ slsdotpath }}/files/i3/config.d/
    - file_mode: '0644'
    - dir_mode: '0755'
    - user: {{ gui_user.gui_user }}
    - group: {{ gui_user.gui_user }}
    - makedirs: True

"{{ slsdotpath }}-desktop-i3-rts-bin":
  file.recurse:
    - name: {{ gui_user.gui_user_home }}/.config/i3/bin
    - source: salt://{{ slsdotpath }}/files/i3/bin/
    - file_mode: '0755'
    - dir_mode: '0755'
    - user: {{ gui_user.gui_user }}
    - group: {{ gui_user.gui_user }}
    - makedirs: True

{% endif -%}
