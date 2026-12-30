# SPDX-FileCopyrightText: 2023 - 2025 Benjamin Grande M. S. <ben.grande.b@gmail.com>
#
# SPDX-License-Identifier: AGPL-3.0-or-later

%define project         personal-dev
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

Name:           qusal-personal-dev
Version:        0.0.1
Release:        1%{?dist}
Summary:        Development environment in Qubes OS
Group:          qusal
Packager:       %{?_packager}%{!?_packager:wassp <cyberwassp@gmail.com>}
Vendor:         wassp
License:        AGPL-3.0-or-later
URL:            https://github.com/w4sp0/qubes-config
BugURL:         https://github.com/w4sp0/qubes-config/issues
Source0:        %{name}-%{version}.tar.gz
BuildArch:      noarch

Requires:       qubes-mgmt-salt
Requires:       qubes-mgmt-salt-dom0
Requires:       qusal-dev
Requires:       qusal-sys-net
Requires:       qusal-utils


%description
Set up a development qube named "personal-dev", dedicated to contributing to OTee
AS repositories. As there is a very broad set of repositoris, only common
packages will be installed. The qube has no netvm but can reach remote servers
if the policy allows.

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
  qubesctl state.apply personal-dev.create
  qubesctl --skip-dom0 --targets=tpl-personal-dev state.apply personal-dev.install
  qubesctl --skip-dom0 --targets=dvm-personal-dev state.apply personal-dev.configure-dvm
  qubesctl --skip-dom0 --targets=personal-dev state.apply personal-dev.configure
  proxy_target="$(qusal-report-updatevm-origin)"
  if test -n "${proxy_target}"; then
    qubesctl --skip-dom0 --targets="${proxy_target}" state.apply sys-net.install-proxy
  fi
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
* Tue Dec 29 2026 wassp <cyberwassp@gmail.com> - 5a16635
- feat(dev): add devrun to the other dev qubes

* Sun Oct 11 2026 wassp <cyberswassp@gmail.com> - 4680a01
- feat: add packages for OPC UA contributions

* Sat Oct 10 2026 wassp <cyberswassp@gmail.com> - ec63401
- doc: update documentation for personal dev

* Sat Oct 10 2026 wassp <cyberswassp@gmail.com> - b3d588c
- feat: Add personal-dev qube
