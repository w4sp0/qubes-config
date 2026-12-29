{#
SPDX-FileCopyrightText: 2026 Radek Janik <cyberwassp@gmail.com>

SPDX-License-Identifier: AGPL-3.0-or-later
#}

{% if grains['nodename'] != 'dom0' -%}

include:
  - utils.tools.common.update

"{{ slsdotpath }}-installed-devrun":
  pkg.installed:
    - require:
      - sls: utils.tools.common.update
    - install_recommends: False
    - skip_suggestions: True
    - setopt: "install_weak_deps=False"
    - pkgs:
      - util-linux

"{{ slsdotpath }}-devrun-client":
  file.managed:
    - name: /usr/bin/devrun
    - source: salt://{{ slsdotpath }}/files/devrun/client/bin/devrun
    - mode: '0755'
    - user: root
    - group: root
    - makedirs: True

"{{ slsdotpath }}-devrun-rpc-service":
  file.managed:
    - name: /etc/qubes-rpc/qusal.DevRun
    - source: salt://{{ slsdotpath }}/files/devrun/server/rpc/qusal.DevRun
    - mode: '0755'
    - user: root
    - group: root
    - makedirs: True

"{{ slsdotpath }}-devrun-build-jobs":
  file.managed:
    - name: /etc/profile.d/qusal-build-jobs.sh
    - source: salt://{{ slsdotpath }}/files/devrun/profile/qusal-build-jobs.sh
    - mode: '0644'
    - user: root
    - group: root

{% endif -%}
