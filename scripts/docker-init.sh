#!/bin/bash

# Exit immediately if a command exits with a non-zero status.
set -euo pipefail

# List of required environment variables.
readonly REQUIRED_VARS=(
	"APPDATA_PATH"
	"BACKUPS_PATH"
	"DOCKER_IPV6_ULA_BASE"
	"DOCKER_VOLUMES_PATH"
	"DOWNLOADS_INCOMPLETE_PATH"
	"DOWNLOADS_PATH"
	"DOWNLOADS_PERMASEED_PATH"
	"IMMICH_UPLOADS_PATH"
	"LRCLIB_DATA_PATH"
	"MEDIA_LIBRARY_PATH"
	"MINECRAFT_SERVER_DATA_PATH"
	"OPENCLOUD_UPLOADS_PATH"
	"PGID"
	"PUID"
	"STORAGE_PATH"
	"TZ"
	"UMASK"
)

# Resolve paths relative to repository root.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
ENV_FILE="${REPO_ROOT}/.env"
SUDO=""

# Reads the environment variable file.
if [ -f "$ENV_FILE" ]; then
	echo "Sourcing environment variables from ${ENV_FILE}."
	set -a
	# shellcheck disable=SC1090
	. "$ENV_FILE"
	set +a
else
	echo "Error: Environment file not found at ${ENV_FILE}." >&2
	exit 1
fi

# Validates required environment variables.
for var in "${REQUIRED_VARS[@]}"; do
	if [ -z "${!var-}" ]; then
		echo "Error: Required environment variable '$var' is not set." >&2
		exit 1
	fi
done

# Use sudo for privileged commands if not running as root.
if [ "$(id -u)" -ne 0 ]; then
	SUDO="sudo"
	echo "Script not run as root. Using 'sudo' for privileged commands."
fi

# Fetches submodules from the repo root.
echo "Updating git submodules..."
if [ -n "${SUDO_USER-}" ]; then
	sudo -u "$SUDO_USER" git -C "$REPO_ROOT" submodule update --init --recursive
else
	git -C "$REPO_ROOT" submodule update --init --recursive
fi

# Download directories to create.
readonly DOWNLOADS_DIRECTORIES=(
	"soulseek"
	"torrents/.torrent-files"
	"torrents/lidarr"
	"torrents/radarr"
	"torrents/sonarr"
	"torrents/uncategorized"
)

# Incomplete download directories to create.
readonly DOWNLOADS_INCOMPLETE_DIRECTORIES=(
	"soulseek"
	"torrents"
)

# Media library directories to create.
readonly MEDIA_LIBRARY_DIRECTORIES=(
	"anime"
	"audiobooks"
	"books"
	"comics"
	"manga"
	"movies"
	"music"
	"tv-shows"
)

# Base host bind-mount directories that need creation and ownership.
readonly HOST_BIND_DIRS=(
	"${APPDATA_PATH}"
	"${BACKUPS_PATH}"
	"${DOWNLOADS_INCOMPLETE_PATH}"
	"${DOWNLOADS_PATH}"
	"${DOWNLOADS_PERMASEED_PATH}"
	"${IMMICH_UPLOADS_PATH}"
	"${LRCLIB_DATA_PATH}"
	"${MEDIA_LIBRARY_PATH}"
	"${MINECRAFT_SERVER_DATA_PATH}"
	"${OPENCLOUD_UPLOADS_PATH}"
	"${STORAGE_PATH}"
)

# Distinct drive mountpoints monitored by Beszel via /extra-filesystems/<name>.
readonly BESZEL_DRIVE_MOUNTS=(
	"${APPDATA_PATH}"
	"${BACKUPS_PATH}"
	"${DOWNLOADS_INCOMPLETE_PATH}"
	"${DOWNLOADS_PERMASEED_PATH}"
	"${STORAGE_PATH}"
)

# Docker volumes to create.
readonly VOLUMES=(
	"arr-db-config-volume"
	"arr-db-data-volume"
	"backrest-cache-volume"
	"backrest-config-volume"
	"backrest-data-volume"
	"backrest-tmp-volume"
	"bazarr-volume"
	"beszel-agent-volume"
	"beszel-data-volume"
	"beszel-socket-volume"
	"caddy-volume"
	"chhoto-volume"
	"dozzle-volume"
	"gatus-db-config-volume"
	"gatus-db-data-volume"
	"gluetun-volume"
	"immich-cache-config-volume"
	"immich-cache-data-volume"
	"immich-db-volume"
	"immich-model-cache-volume"
	"jellyfin-cache-volume"
	"jellyfin-config-volume"
	"lidarr-volume"
	"lrclib-volume"
	"navidrome-cache-volume"
	"navidrome-data-volume"
	"navidrome-plugins-volume"
	"opencloud-config-volume"
	"opencloud-metadata-volume"
	"prowlarr-volume"
	"qbittorrent-config-volume"
	"qbittorrent-data-volume"
	"qbittorrent-themes-volume"
	"qui-volume"
	"radarr-volume"
	"slskd-volume"
	"sonarr-volume"
	"thelounge-volume"
	"unpackerr-volume"
	"vaultwarden-db-backups-volume"
	"vaultwarden-db-config-volume"
	"vaultwarden-db-data-volume"
	"vaultwarden-volume"
)

# Docker volumes to take PUID/PGID ownership of.
readonly CHOWN_VOLUMES=(
	"beszel-agent-volume"
	"beszel-data-volume"
	"chhoto-volume"
	"dozzle-volume"
	"jellyfin-cache-volume"
	"jellyfin-config-volume"
	"navidrome-cache-volume"
	"navidrome-data-volume"
	"navidrome-plugins-volume"
	"opencloud-config-volume"
	"opencloud-metadata-volume"
	"qui-volume"
	"slskd-volume"
	"thelounge-volume"
	"unpackerr-volume"
	"vaultwarden-volume"
)

# Function to create directories.
create_dirs() {
	local base_path="$1"
	shift
	local -a dirs=("$@")

	echo "Ensuring base directory exists: ${base_path}"
	$SUDO mkdir -p "${base_path}"

	for dir in "${dirs[@]}"; do
		echo "Ensuring directory exists: ${base_path}/${dir}"
		$SUDO mkdir -p "${base_path}/${dir}"
	done
}

# Function to create a Docker volume.
create_volume() {
	local volume_name="$1"
	if ! $SUDO docker volume inspect "$volume_name" &>/dev/null; then
		echo "Creating Docker volume: $volume_name"
		$SUDO docker volume create "$volume_name" >/dev/null
	else
		echo "Docker volume '$volume_name' already exists."
	fi
}

# Unified Function to create a Docker network.
create_network() {
	local network_name="$1"
	local ipv4_gateway="$2"
	local ipv4_subnet="$3"
	local ipv6_gateway="$4"
	local ipv6_subnet="$5"
	local internal_flag="${6:-false}"

	local network_args=(
		"--gateway=$ipv4_gateway"
		"--subnet=$ipv4_subnet"
		"--ipv6"
		"--gateway=$ipv6_gateway"
		"--subnet=$ipv6_subnet"
	)

	if [[ "$internal_flag" == "internal" || "$internal_flag" == "true" ]]; then
		network_args+=("--internal")
	fi

	if ! $SUDO docker network inspect "$network_name" &>/dev/null; then
		echo "Creating Docker network: $network_name"
		$SUDO docker network create "${network_args[@]}" "$network_name" >/dev/null
	else
		echo "Docker network '$network_name' already exists."
	fi
}

# Creates bind mount directories on the host.
echo -e "\nCreating bind mount directories..."
for base_dir in "${HOST_BIND_DIRS[@]}"; do
	create_dirs "$base_dir"
done

create_dirs "$DOWNLOADS_PATH" "${DOWNLOADS_DIRECTORIES[@]}"
create_dirs "$DOWNLOADS_INCOMPLETE_PATH" "${DOWNLOADS_INCOMPLETE_DIRECTORIES[@]}"
create_dirs "$MEDIA_LIBRARY_PATH" "${MEDIA_LIBRARY_DIRECTORIES[@]}"

# Creates Beszel filesystem marker directories.
echo -e "\nCreating Beszel filesystem markers..."
for drive in "${BESZEL_DRIVE_MOUNTS[@]}"; do
	create_dirs "${drive}/.beszel"
done

# Creates Docker networks.
echo -e "\nCreating Docker networks..."
create_network "external-network" "172.18.0.1" "172.18.0.0/16" "${DOCKER_IPV6_ULA_BASE}:18::1" "${DOCKER_IPV6_ULA_BASE}:18::/64"
create_network "gluetun-network" "172.19.0.1" "172.19.0.0/16" "${DOCKER_IPV6_ULA_BASE}:19::1" "${DOCKER_IPV6_ULA_BASE}:19::/64"
create_network "internal-network" "172.20.0.1" "172.20.0.0/16" "${DOCKER_IPV6_ULA_BASE}:20::1" "${DOCKER_IPV6_ULA_BASE}:20::/64" "internal"

# Creates Docker volumes.
echo -e "\nCreating Docker volumes..."
for volume in "${VOLUMES[@]}"; do
	create_volume "$volume"
done

# Set ownership of volumes by dynamically inspecting their mount point.
echo -e "\nSetting volume permissions..."
for volume in "${CHOWN_VOLUMES[@]}"; do
	VOLUME_MOUNTPOINT=$($SUDO docker volume inspect --format '{{ .Mountpoint }}' "$volume" 2>/dev/null || true)

	if [ -z "$VOLUME_MOUNTPOINT" ]; then
		echo "Error: Could not determine mountpoint for volume '$volume'. Skipping." >&2
		continue
	fi

	if $SUDO test -d "$VOLUME_MOUNTPOINT"; then
		echo "Setting ownership for volume: '$volume' at '$VOLUME_MOUNTPOINT' to ${PUID}:${PGID}"
		$SUDO chown -R "${PUID}:${PGID}" "$VOLUME_MOUNTPOINT"
	else
		echo "Warning: Volume path '$VOLUME_MOUNTPOINT' does not exist or is not accessible." >&2
	fi
done

# Sets ownership and permissions of the main bind mount directories on the host.
echo -e "\nSetting bind mount permissions..."
for dir in "${HOST_BIND_DIRS[@]}"; do
	echo "Applying ownership (${PUID}:${PGID}) and directory permissions on ${dir}..."
	$SUDO chown -R "${PUID}:${PGID}" "$dir"
	$SUDO find "$dir" -type d -exec chmod 775 {} +
	$SUDO find "$dir" -type f -exec chmod 664 {} +
done

echo -e "\nInitial setup complete!"
