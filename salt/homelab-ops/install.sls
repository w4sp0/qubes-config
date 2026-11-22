{#
SPDX-FileCopyrightText: 2026 Radek Janik <cyberwassp@gmail.com>

SPDX-License-Identifier: AGPL-3.0-or-later
#}

{% if grains['nodename'] != 'dom0' -%}

{%- import slsdotpath ~ "/binaries.jinja" as binaries -%}
{%- from 'utils/macros/install-binary.sls' import install_binary_pin %}

include:
  - utils.tools.common.update
  - dev.install-common
  - builder.install-target

"{{ slsdotpath }}-installed":
  pkg.installed:
    - require:
      - sls: utils.tools.common.update
    - install_recommends: False
    - skip_suggestions: True
    - setopt: "install_weak_deps=False"
    - pkgs:
      ## Essential
      - ca-certificates
      - qubes-core-agent-networking
      ## Provisioning
      - ansible
      - opentofu
      ## Kubernetes: client minor matches Talos v1.12 (Kubernetes 1.35)
      - kubernetes1.35-client
      - helm
      - k9s
      ## Remote access and data
      - openssh-clients
      - git
      - curl
      - jq
      - yq

{% for bin in binaries.pins %}
{{ install_binary_pin(bin) }}
{% endfor %}

{% endif -%}
