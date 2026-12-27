![GitHub Release](https://img.shields.io/github/v/release/gaofengnan/netbird-debian)
![GitHub Release Date](https://img.shields.io/github/release-date/gaofengnan/netbird-debian)

<img src="netbird-logo.png" alt="NetBird" width="210" align="right">

# NetBird client for Debian and Ubuntu

> Fork of [dariogriffo/netbird-debian](https://github.com/dariogriffo/netbird-debian) (MIT); the original packaging is by Dario Griffo. Served at [deb.gaofn.xyz](https://deb.gaofn.xyz) for Debian 12 (bookworm) and 13 (trixie).

This repository contains build scripts that produce **unofficial** Debian and
Ubuntu packages (`.deb`) of the latest [NetBird](https://github.com/netbirdio/netbird)
client release, hosted at [deb.gaofn.xyz](https://deb.gaofn.xyz).

NetBird connects your machines into one private network over peer-to-peer
WireGuard tunnels, with NAT traversal, relays when a direct path is
impossible, and centrally managed access policies, network routes, exit
nodes, private DNS and SSH between peers, on netbird.io's cloud or your own
self-hosted management server.

```sh
sudo apt install netbird      # installs and starts netbird.service
sudo netbird up               # log in and connect
netbird status -d
```

Supported suites: Debian **bookworm, trixie, forky, sid** and Ubuntu **jammy,
noble, questing, resolute, stonking**. Architectures: **amd64, arm64, i386
and armhf** (upstream's amd64, arm64, 386 and armv6 client builds). Other
architectures are not built.

## How it is built

- **Upstream's release binaries, repackaged.** One `.deb` per architecture
  for every suite, versioned `<version>-<build>~griffo`, from upstream's
  `netbird_<version>_linux_<arch>.tar.gz`. They are static Go binaries;
  the package depends only on `ca-certificates` and `init-system-helpers`.
- **A packaged systemd unit instead of `netbird service install`.**
  Upstream's own `.deb` runs `netbird service install` + `service start` in
  its postinst, which writes a unit dpkg doesn't own and fails the install
  when systemd isn't running. This package ships the same unit as
  `/usr/lib/systemd/system/netbird.service` and enables/starts it the way
  `dh_installsystemd` does (it respects a unit you disabled). On removal it
  stops the daemon and cleans up the files it leaves outside its own
  directories, like upstream's package; purge deletes `/var/lib/netbird`.
- **Completions**: upstream ships none, so bash, fish and zsh completions are
  generated at build time with `netbird completion <shell>`.
- **Client only.** The desktop tray app (netbird-ui) and the self-hosted
  server components are not included. The client's code is BSD-3-Clause;
  the AGPL-3.0 server directories are in the source package but not in the
  binary.
- **Tested before release**: each package is installed on jammy, bookworm,
  resolute and sid (arm64 and armhf under QEMU, i386 as a foreign
  architecture) and its daemon is started, answering `netbird status` with
  `NeedsLogin`.

## Install / Update

### The Debian way (apt)

```sh
sudo install -d -m 0755 /etc/apt/keyrings
sudo curl -fsSL https://deb.gaofn.xyz/deb.gaofn.xyz.gpg -o /etc/apt/keyrings/deb.gaofn.xyz.gpg
sudo curl -fsSL https://deb.gaofn.xyz/deb.gaofn.xyz.sources -o /etc/apt/sources.list.d/deb.gaofn.xyz.sources
# Debian 12 (bookworm): fetch deb.gaofn.xyz-bookworm.sources instead
sudo apt update
sudo apt install netbird
```

### Manual installation

1. Download the `.deb` for your architecture from the
   [Releases](https://github.com/gaofengnan/netbird-debian/releases) page.
2. Install it:

```sh
sudo apt install ./netbird_*.deb
```

## Building locally

Requires Docker and `dpkg-dev`:

```sh
./build_debian.sh 0.86.0 1 all   # -> netbird_0.86.0-1~griffo_{amd64,arm64,i386,armhf}.deb
./build_src.sh    0.86.0 1       # -> *.dsc / *.orig.tar.gz / *.debian.tar.xz
```

## How releases work

A scheduled workflow (`check-upstream.yml`) compares the latest NetBird
release with the latest release published here and, once upstream's four
Linux client tarballs are attached, dispatches `release.yml`. That validates
the upstream licence, builds the four packages and the source package,
smoke-tests them and publishes a GitHub Release tagged `<version>+<build>`.

## Disclaimer

- This is an unofficial community packaging project, not affiliated with
  NetBird GmbH. For NetBird itself, see
  [netbirdio/netbird](https://github.com/netbirdio/netbird).
- This repo is not for NetBird bug reports, only for the Debian packaging.
- Inspired by the packaging approach of
  [neovim-debian](https://github.com/dariogriffo/neovim-debian).
