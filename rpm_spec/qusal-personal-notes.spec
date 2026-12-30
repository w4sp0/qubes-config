# SPDX-FileCopyrightText: 2023 - 2025 Benjamin Grande M. S. <ben.grande.b@gmail.com>
#
# SPDX-License-Identifier: AGPL-3.0-or-later

%define project         personal-notes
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

Name:           qusal-personal-notes
Version:        0.0.1
Release:        1%{?dist}
Summary:        Personal notes (vimwiki) and tasks (Backlog.md) in Qubes OS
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
Requires:       qusal-utils


%description
Creates the template `tpl-personal-notes` (from `debian-minimal`, with the
editing tools of `dev.install-common`, vimwiki and no toolchains) and the
qube `personal-notes`: blue, no network. The qube holds a full copy of the
notes repository and synchronises it with the Git server through a Qrexec
tunnel, every 15 minutes, with `lifeos-sync`.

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
  qubesctl state.apply personal-notes.create
  qubesctl --skip-dom0 --targets=tpl-personal-notes state.apply personal-notes.install
  qubesctl --skip-dom0 --targets=personal-notes state.apply personal-notes.configure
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
* Wed Dec 30 2026 wassp <cyberwassp@gmail.com> - 6fb9b3a
- feat(personal-notes): add a task list to vim

* Tue Dec 29 2026 wassp <cyberwassp@gmail.com> - 8cb7ee4
- chore: update the qubes-builder list

* Tue Dec 22 2026 wassp <cyberswassp@gmail.com> - b140463
- feat: fix client DNS drops

* Mon Dec 21 2026 wassp <cyberswassp@gmail.com> - 75f4f86
- feat: add vimwiki and associated hotkeys

* Mon Dec 21 2026 wassp <cyberswassp@gmail.com> - 954bcac
- fix: do not pin git remote name to origin

* Mon Dec 21 2026 wassp <cyberswassp@gmail.com> - 6df911f
- fix:

* Mon Dec 21 2026 wassp <cyberswassp@gmail.com> - ac95a93
- fix: remove local ssh keys from personal-notes

* Mon Dec 21 2026 wassp <cyberswassp@gmail.com> - 323809f
- fix: move personal-notes to its own formula

* Mon Dec 21 2026 wassp <cyberswassp@gmail.com> - cd48b0f
- feat: add personal-notes qubes formula
