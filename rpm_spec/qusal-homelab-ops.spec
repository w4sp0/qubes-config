# SPDX-FileCopyrightText: 2023 - 2025 Benjamin Grande M. S. <ben.grande.b@gmail.com>
#
# SPDX-License-Identifier: AGPL-3.0-or-later

%define project         homelab-ops
%define license_csv     AGPL-3.0-or-later
## Reproducibility.
%define source_date_epoch_from_changelog 1
%define use_source_date_epoch_as_buildtime 1
%define clamp_mtime_to_source_date_epoch 1
## Changelog is trimmed according to current date, not last date from changelog.
%define _changelog_trimtime 0
%define _changelog_trimage 0
%global _buildhost %{name}
## Python bytecode interferes when updates occur and restart is not done.
%undefine __brp_python_bytecompile

Name:           qusal-homelab-ops
Version:        0.0.1
Release:        1%{?dist}
Summary:        Homelab operations environment
Group:          qusal
Packager:       %{?_packager}%{!?_packager:wassp <cyberswassp@gmail.com>}
Vendor:         wassp
License:        AGPL-3.0-or-later
URL:            https://github.com/w4sp0/qubes-config
BugURL:         https://github.com/w4sp0/qubes-config/issues
Source0:        %{name}-%{version}.tar.gz
BuildArch:      noarch

Requires:       qubes-mgmt-salt
Requires:       qubes-mgmt-salt-dom0
Requires:       qusal-builder
Requires:       qusal-dev
Requires:       qusal-sys-net
Requires:       qusal-utils


%description
Creates an app qube named "homelab-ops" to operate the homelab: Proxmox
with OpenTofu and Terragrunt, the Talos ha-k8s cluster with talosctl,
kubectl, Helm, Cilium and Argo CD, and the Silo state bucket with mcli.
Distribution packages provide OpenTofu, kubectl, Helm, k9s and yq. A
disposable of the [builder](../builder/README.md) formula downloads the
pinned releases of talosctl, terragrunt, cilium, hubble, argocd,
kubeconform, kubectx, kubens and mcli, and the template "tpl-homelab-ops"
installs each binary only if its SHA-256 matches the pin in
`binaries.jinja`.

The qube uses "sys-tailscale" as its netvm, and its firewall allows only
DNS, HTTPS and the homelab management ports. It holds the kubeconfig and
talosconfig of the cluster, so it is the only qube with cluster-admin
access.

%prep
%setup -q

%build

%check

%pre

%install
rm -rf -- %{buildroot}
install -m 755 -d -- \
  %{buildroot}/srv/salt/qusal \
  %{buildroot}%{_docdir}/%{name} \
  %{buildroot}%{_defaultlicensedir}/%{name}

for license in $(printf '%s\n' "%{license_csv}" | tr "," " "); do
  license_dir="LICENSES"
  if test -d "salt/%{project}/LICENSES"; then
    license_dir="salt/%{project}/LICENSES"
  fi
  install -m 644 -- \
    "${license_dir}/${license}.txt" %{buildroot}%{_defaultlicensedir}/%{name}/
done

install -m 644 -- salt/%{project}/README.md %{buildroot}%{_docdir}/%{name}/
rm -rf -- \
  salt/%{project}/LICENSES \
  salt/%{project}/README.md \
  salt/%{project}/.*
cp -rv -- salt/%{project} %{buildroot}/srv/salt/qusal/%{name}

%post
if test "$1" = "1"; then
  ## Install
  qubesctl state.apply homelab-ops.create
  qubesctl --skip-dom0 --targets=tpl-homelab-ops state.apply homelab-ops.install
  qubesctl state.apply homelab-ops.install-binary
  qubesctl state.apply homelab-ops.firewall
  qubesctl --skip-dom0 --targets=homelab-ops state.apply homelab-ops.configure
elif test "$1" = "2"; then
  ## Upgrade
  true
fi

%preun
if test "$1" = "0"; then
  ## Uninstall
  true
elif test "$1" = "1"; then
  ## Upgrade
  true
fi

%postun
if test "$1" = "0"; then
  ## Uninstall
  true
elif test "$1" = "1"; then
  ## Upgrade
  true
fi

%files
%defattr(-,root,root,-)
%license %{_defaultlicensedir}/%{name}/*
%doc %{_docdir}/%{name}/README.md
%dir /srv/salt/qusal/%{name}
/srv/salt/qusal/%{name}/*
%dnl TODO: missing '%ghost', files generated during %post, such as Qrexec policies.

%changelog
* Sun Nov 22 2026 wassp <cyberswassp@gmail.com> - 5085aa3
- feat: Add homelab-ops formulas
