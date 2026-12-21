{#
SPDX-FileCopyrightText: 2026 w4sp0

SPDX-License-Identifier: AGPL-3.0-or-later
#}

{% if grains['nodename'] != 'dom0' -%}

include:
  - dev.configure

"{{ slsdotpath }}-home":
  file.recurse:
    - name: /home/user/
    - source: salt://{{ slsdotpath }}/files/client/home
    - user: user
    - group: user
    - file_mode: '0644'
    - dir_mode: '0700'

"{{ slsdotpath }}-sync-script":
  file.managed:
    - require:
      - file: "{{ slsdotpath }}-home"
    - name: /home/user/.local/bin/lifeos-sync
    - source: salt://{{ slsdotpath }}/files/client/bin/lifeos-sync
    - user: user
    - group: user
    - mode: '0755'
    - makedirs: True
    - dir_mode: '0700'

"{{ slsdotpath }}-config-dirs":
  file.directory:
    - require:
      - file: "{{ slsdotpath }}-home"
    - names:
      - /home/user/.config/lifeos
      - /home/user/.config/systemd/user/timers.target.wants
      - /home/user/.ssh/known_hosts.d
      - /home/user/.ssh/control.d
      - /home/user/src
    - user: user
    - group: user
    - mode: '0700'
    - makedirs: True

"{{ slsdotpath }}-timer-enabled":
  file.symlink:
    - require:
      - file: "{{ slsdotpath }}-config-dirs"
    - name: /home/user/.config/systemd/user/timers.target.wants/lifeos-sync.timer
    - target: /home/user/.config/systemd/user/lifeos-sync.timer
    - user: user
    - group: user

"{{ slsdotpath }}-ssh-key":
  cmd.run:
    - require:
      - file: "{{ slsdotpath }}-home"
    - name: ssh-keygen -q -t ed25519 -N '' -C lifeos-personal-notes -f /home/user/.ssh/id_lifeos
    - runas: user
    - creates: /home/user/.ssh/id_lifeos

{% endif -%}
