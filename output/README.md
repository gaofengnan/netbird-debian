# netbird

> Fork of [dariogriffo/netbird-debian](https://github.com/dariogriffo/netbird-debian) (MIT); the original packaging is by Dario Griffo. Served at [deb.gaofn.xyz](https://deb.gaofn.xyz) for Debian 12 (bookworm) and 13 (trixie).

**The NetBird client: a WireGuard-based zero trust mesh network.**

The package installs and starts `netbird.service` (the daemon). Then:

```sh
sudo netbird up                              # log in (SSO in the browser) and connect
sudo netbird up --setup-key <KEY>            # headless machines
sudo netbird up --management-url https://netbird.example.com   # self-hosted server
netbird status -d                            # peers, routes, relays
sudo netbird down                            # disconnect
netbird ssh <peer>                           # SSH to a peer (if allowed by policy)
```

The unit is the same one `netbird service install` creates; extra environment
for the daemon goes in `/etc/sysconfig/netbird`. Logs are in
`/var/log/netbird/`, state (peer keys, profiles) in `/var/lib/netbird/`.
`apt remove` stops the daemon and keeps the state; `apt purge` deletes it.

Kernel WireGuard and nftables are used when available, with userspace
fallbacks. Completions for bash, fish and zsh are installed. Updates come
through apt (the client has no self-updater on Linux). The desktop tray app
(netbird-ui) is not part of this package.

**[Upstream project](https://github.com/netbirdio/netbird)** ·
**[Documentation](https://docs.netbird.io/)**
