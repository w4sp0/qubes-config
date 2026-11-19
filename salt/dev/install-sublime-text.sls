{#
SPDX-FileCopyrightText: 2026 Radek Janik <cyberwassp@gmail.com>

SPDX-License-Identifier: AGPL-3.0-or-later
#}

{% if grains['nodename'] != 'dom0' -%}

include:
  - {{ slsdotpath }}.install-sublime-text-repo
  - utils.tools.common.update

"{{ slsdotpath }}-installed-sublime-text":
  pkg.installed:
    - require:
      - sls: {{ slsdotpath }}.install-sublime-text-repo
      - sls: utils.tools.common.update
    - refresh: True
    - install_recommends: False
    - skip_suggestions: True
    - setopt: "install_weak_deps=False"
    - pkgs:
      - sublime-text

{% endif -%}
