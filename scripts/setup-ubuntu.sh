#!/usr/bin/env bash
set -euo pipefail

dry_run=0
while [[ $# -gt 0 ]]; do
	case "$1" in
		--dry-run)
			dry_run=1
			shift
			;;
		-h|--help)
			cat <<USAGE
Usage: $0 [--dry-run]

Installs Ubuntu build dependencies for Ardour using apt-get.
USAGE
			exit 0
			;;
		*)
			printf 'Unknown option: %s\n' "$1" >&2
			exit 2
			;;
	esac
done

packages=(
	g++
	pkg-config
	python3
	gettext
	itstool
	libboost-all-dev
	libasound2-dev
	libpulse-dev
	libglibmm-2.4-dev
	libsndfile1-dev
	libcurl4-openssl-dev
	libarchive-dev
	liblo-dev
	libtag1-dev
	librubberband-dev
	libjack-jackd2-dev
	libudev-dev
	libaubio-dev
	libfftw3-dev
	libjpeg-dev
	libpng-dev
	libcairomm-1.0-dev
	libpangomm-1.4-dev
	libsigc++-2.0-dev
	libcwiid-dev
	libwebsockets-dev
	liblrdf0-dev
	lv2-dev
	libserd-dev
	libsuil-dev
	liblilv-dev
	libsratom-dev
	libreadline-dev
	libsamplerate-dev
	vamp-plugin-sdk
	libcppunit-dev
	libusb-1.0-0-dev
)

apt_prefix=()
if [[ "$(id -u)" -ne 0 ]]; then
	apt_prefix=(sudo)
fi

if [[ "$dry_run" -eq 1 ]]; then
	printf '%s apt-get update\n' "${apt_prefix[*]}"
	printf '%s DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends %s\n' \
		"${apt_prefix[*]}" "${packages[*]}"
	exit 0
fi

"${apt_prefix[@]}" apt-get update
"${apt_prefix[@]}" env DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends "${packages[@]}"
