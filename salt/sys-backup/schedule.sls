{#
SPDX-FileCopyrightText: 2026 Radek Janik <cyberwassp@gmail.com>

SPDX-License-Identifier: AGPL-3.0-or-later
#}

{#
Install the backup script in dom0. The timers run only when the pillar has a
schedule, see README.md.
#}

{% if grains['nodename'] == 'dom0' -%}

{% set schedule = salt['pillar.get']('qusal:' ~ slsdotpath ~ ':schedule', '') -%}
{% set timers = ['qusal-backup-night', 'qusal-backup-check'] -%}

"{{ slsdotpath }}-admin-bin":
  file.managed:
    - name: /usr/local/bin/qusal-backup
    - source: salt://{{ slsdotpath }}/files/admin/bin/qusal-backup
    - mode: '0755'
    - user: root
    - group: root

"{{ slsdotpath }}-admin-config-dir":
  file.directory:
    - name: /etc/qusal-backup
    - mode: '0700'
    - user: root
    - group: root

"{{ slsdotpath }}-admin-systemd":
  file.recurse:
    - name: /etc/systemd/system/
    - source: salt://{{ slsdotpath }}/files/admin/systemd/
    - template: jinja
    - context:
        schedule: {{ schedule|yaml_dquote }}
    - file_mode: '0644'
    - user: root
    - group: root

"{{ slsdotpath }}-admin-systemd-reload":
  cmd.run:
    - name: systemctl daemon-reload
    - onchanges:
      - file: "{{ slsdotpath }}-admin-systemd"

## Not started: its time has passed, so it would run a backup at once.
"{{ slsdotpath }}-admin-timer-qusal-backup":
  {% if schedule -%}
  service.enabled:
  {%- else -%}
  service.disabled:
  {%- endif %}
    - name: qusal-backup.timer
    - require:
      - file: "{{ slsdotpath }}-admin-bin"
      - file: "{{ slsdotpath }}-admin-config-dir"
      - cmd: "{{ slsdotpath }}-admin-systemd-reload"

{% for timer in timers -%}
"{{ slsdotpath }}-admin-timer-{{ timer }}":
  {% if schedule -%}
  service.running:
    - enable: True
    - watch:
      - file: "{{ slsdotpath }}-admin-systemd"
  {%- else -%}
  service.dead:
    - enable: False
  {%- endif %}
    - name: {{ timer }}.timer
    - require:
      - file: "{{ slsdotpath }}-admin-bin"
      - file: "{{ slsdotpath }}-admin-config-dir"
      - cmd: "{{ slsdotpath }}-admin-systemd-reload"

{% endfor -%}

{% endif -%}
