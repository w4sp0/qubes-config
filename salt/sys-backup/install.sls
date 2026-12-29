{#
SPDX-FileCopyrightText: 2026 Radek Janik <cyberwassp@gmail.com>

SPDX-License-Identifier: AGPL-3.0-or-later
#}

{#
The settings are in the template, the qube keeps nothing. The server comes
from the private pillar, see README.md.
#}

{% if grains['nodename'] != 'dom0' -%}

{% set server = salt['pillar.get']('qusal:' ~ slsdotpath ~ ':server', {}) -%}

include:
  - utils.tools.common.update
  - sys-ssh-agent.install-client

"{{ slsdotpath }}-installed":
  pkg.installed:
    - require:
      - sls: utils.tools.common.update
    - install_recommends: False
    - skip_suggestions: True
    - setopt: "install_weak_deps=False"
    - pkgs:
      - socat

"{{ slsdotpath }}-client-bin":
  file.managed:
    - name: /usr/bin/qusal-backup-remote
    - source: salt://{{ slsdotpath }}/files/client/bin/qusal-backup-remote
    - mode: '0755'
    - user: root
    - group: root

{% if server.get('host') and server.get('host_key') -%}
"{{ slsdotpath }}-ssh-config":
  file.managed:
    - name: /etc/qusal-backup/ssh_config
    - source: salt://{{ slsdotpath }}/files/client/ssh/ssh_config
    - template: jinja
    - context:
        host: {{ server['host']|yaml_dquote }}
        port: {{ server.get('port', 22) }}
    - mode: '0644'
    - user: root
    - group: root
    - makedirs: True

"{{ slsdotpath }}-ssh-known-hosts":
  file.managed:
    - require:
      - file: "{{ slsdotpath }}-ssh-config"
    - name: /etc/qusal-backup/known_hosts
    - contents: {{ ('qubes-backup ' ~ server['host_key'])|yaml_dquote }}
    - mode: '0644'
    - user: root
    - group: root
{%- else -%}
"{{ slsdotpath }}-pillar-missing":
  test.fail_without_changes:
    - name: "Set host and host_key in the pillar qusal:{{ slsdotpath }}:server"
{%- endif %}

"{{ slsdotpath }}-ssh-agent-forwarder":
  service.enabled:
    - require:
      - sls: sys-ssh-agent.install-client
    - name: qusal-ssh-agent-forwarder@qubes-backup.service

{% endif -%}
