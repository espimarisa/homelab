# homelab

Compose setups, configuration files, and scripts taken from [my homelab setup][mari.network].

## Services

I host quite a bit, with the majority of tools being focused on managing my large 50TB+ media library and bulk torrenting from many private trackers.

My homelab runs on Devuan GNU/Linux with OpenRC, with 4x26TB HDDs running in SnapRAID, with one as parity.

Important data, such as Immich and OpenCloud uploads, are stored on a 2x8TB HDD SnapRAID array, with one as parity.

### External Services

- **[Chhoto URL][chhoto]**: Lightweight self-hosted URL shortener
- **[Immich][immich]**: Self-hosted photo and video backup solution with hardware-accelerated ML
- **[Minecraft Server][minecraft]**: Fabric Vanilla+ Minecraft Java server
- **[OpenCloud][opencloud]**: Self-hosted file sync, cloud storage, and sharing platform
- **[The Lounge][thelounge]**: Self-hosted web IRC client
- **[Vaultwarden][vaultwarden]**: Self-hosted Bitwarden-compatible password manager

### Download Clients & Networking

- **[Caddy][caddy]**: Reverse proxy with automatic Cloudflare DNS-01 TLS and dynamic DNS
- **[Gluetun][gluetun]**: WireGuard VPN client container routing download traffic
- **[qBittorrent][qbittorrent]**: BitTorrent client routed through Gluetun
- **[qui][qui]**: Multi-instance web UI and management layer for qBittorrent
- **[slskd][slskd]**: Headless Soulseek client and web interface routed through Gluetun

### Media Management

- **[Bazarr][bazarr]**: Automated subtitle downloader for media
- **[Beets][beets]**: Music library tagger and metadata organizer running alongside Lidarr
- **[Configarr][configarr]**: Declarative TRaSH Guides sync tool for Sonarr, Radarr, and Lidarr
- **[Jellyfin][jellyfin]**: Self-hosted video and media streaming server
- **[Lidarr][lidarr]**: Automated music collection manager
- **[LRCLIB][lrclib]**: Self-hosted synced lyrics database and API instance
- **[Navidrome][navidrome]**: Subsonic-compatible music streaming server
- **[Prowlarr][prowlarr]**: Indexer manager and proxy for the `*arr` stack
- **[Radarr][radarr]**: Automated movie collection manager
- **[Sonarr][sonarr]**: Automated anime and TV show collection manager
- **[Unpackerr][unpackerr]**: Automated archive extractor for completed downloads

### Monitoring & Infrastructure

- **[Backrest][backrest]**: Web UI and orchestrator for Restic backups
- **[Beszel][beszel]**: Lightweight server, Docker container, and Intel GPU resource monitor
- **[Docker Socket Proxy][socket-proxy]**: Security-restricted proxy for Docker daemon API access
- **[Dozzle][dozzle]**: Real-time web-based Docker container log viewer
- **[Gatus][gatus]**: Automated service health dashboard and status page
- **[PostgreSQL][postgres]**: Database backend for `*arr`, Gatus, Immich, and Vaultwarden
- **[Redis][redis]**: In-memory cache backend for Immich

## License

[Zlib][LICENSE.txt]

[mari.network]: https://status.mari.network "A link to mari.network"
[LICENSE.txt]: LICENSE.txt "A link to the Zlib license."
[backrest]: https://github.com/garethgeorge/backrest
[bazarr]: https://github.com/morpheus65535/bazarr
[beets]: https://github.com/beetbox/beets
[beszel]: https://github.com/henrygd/beszel
[caddy]: https://github.com/caddyserver/caddy
[chhoto]: https://github.com/SinTan1729/chhoto-url
[configarr]: https://github.com/raydak-labs/configarr
[dozzle]: https://github.com/amir20/dozzle
[gatus]: https://github.com/TwiN/gatus
[gluetun]: https://github.com/qdm12/gluetun
[immich]: https://github.com/immich-app/immich
[jellyfin]: https://github.com/jellyfin/jellyfin
[lidarr]: https://github.com/Lidarr/Lidarr
[lrclib]: https://github.com/tranxuanthang/lrclib
[minecraft]: https://github.com/itzg/docker-minecraft-server
[navidrome]: https://github.com/navidrome/navidrome
[opencloud]: https://github.com/opencloud-eu/opencloud
[postgres]: https://www.postgresql.org
[prowlarr]: https://github.com/Prowlarr/Prowlarr
[qbittorrent]: https://github.com/qbittorrent/qBittorrent
[qui]: https://github.com/autobrr/qui
[radarr]: https://github.com/Radarr/Radarr
[redis]: https://redis.io
[slskd]: https://github.com/slskd/slskd
[socket-proxy]: https://github.com/linuxserver/docker-socket-proxy
[sonarr]: https://github.com/Sonarr/Sonarr
[thelounge]: https://github.com/thelounge/thelounge
[unpackerr]: https://github.com/Unpackerr/unpackerr
[vaultwarden]: https://github.com/dani-garcia/vaultwarden
