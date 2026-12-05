#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd "$(dirname "$0")" && pwd)"
ci_root="$(cd "$script_dir/.." && pwd)"
source_dir="${ARDOUR_SOURCE_DIR:-$ci_root/ardour}"
jobs="${ARDOUR_BUILD_JOBS:-$(nproc)}"
clean_build=0
configure_args=()

while [[ $# -gt 0 ]]; do
	case "$1" in
		--clean)
			clean_build=1
			shift
			;;
		-j|--jobs)
			if [[ $# -lt 2 ]]; then
				printf 'Missing value after %s\n' "$1" >&2
				exit 2
			fi
			jobs="$2"
			shift 2
			;;
		-h|--help)
			cat <<USAGE
Usage: $0 [--clean] [-j|--jobs N] [additional Waf configure options...]

Builds the ./ardour checkout as an NLS-enabled --freebie Linux build and
stages a tarball under ./dist/.
Set ARDOUR_SOURCE_DIR to use a different Ardour checkout, or
ARDOUR_TRANSLATION_DIR to overlay the private PO catalogs before building.
USAGE
			exit 0
			;;
		*)
			configure_args+=("$1")
			shift
			;;
	esac
done

if ! source_dir="$(cd "$source_dir" 2>/dev/null && pwd)" || \
	! git -C "$source_dir" rev-parse --is-inside-work-tree >/dev/null 2>&1 || \
	[[ ! -f "$source_dir/waf" ]]; then
	printf 'Ardour checkout not found at %s\n' "$source_dir" >&2
	exit 1
fi

if [[ ! "$jobs" =~ ^[1-9][0-9]*$ ]]; then
	printf 'Build job count must be a positive integer; received %s\n' "$jobs" >&2
	exit 2
fi

if [[ -n "${ARDOUR_TRANSLATION_DIR:-}" ]]; then
	"$script_dir/apply-translation-overlay.sh" "$source_dir" "$ARDOUR_TRANSLATION_DIR"
fi

"$script_dir/apply-custom-build-patches.sh" "$source_dir"

if [[ "$clean_build" -eq 1 ]]; then
	printf 'Removing only the Ardour build directory requested by --clean.\n'
	rm -rf "$source_dir/build"
fi

printf 'Configuring Ardour Ubuntu freebie build at %s\n' "$source_dir"
(
	cd "$source_dir"
	python3 waf configure \
		--noconfirm \
		--no-phone-home \
		--nls \
		--optimize \
		--ptformat \
		--freebie \
		--with-backends=jack,alsa,pulseaudio,dummy \
		"${configure_args[@]}"
)

printf 'Compiling Ardour with %s jobs\n' "$jobs"
(cd "$source_dir" && python3 waf -j"$jobs")

printf 'Building gettext catalogs (NLS enabled) ...\n'
(cd "$source_dir" && python3 waf i18n)

stage_dir="$ci_root/dist/ubuntu-stage"
dist_dir="$ci_root/dist"
arch="$(uname -m)"
version="$(git -C "$source_dir" describe --tags --always 2>/dev/null || printf 'custom')"
archive_path="$dist_dir/ardour-${version}-ubuntu-${arch}-freebie.tar.gz"

rm -rf "$stage_dir"
mkdir -p "$stage_dir" "$dist_dir"
(cd "$source_dir" && python3 waf install --destdir="$stage_dir")
tar -C "$stage_dir" -czf "$archive_path" .

printf 'Ubuntu freebie tarball ready: %s\n' "$archive_path"
