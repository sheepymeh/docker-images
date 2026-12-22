#!/bin/sh
# Print the upstream versions that go into an image.
# NAME=value lines are passed to the build as build args. Any other line only
# affects whether a rebuild is needed.
#
# Usage: scripts/inputs.sh anki|caddy|radicale|postgres
# Needs docker (with buildx), curl, jq and git.

set -eu

# Pin a tag to the digest it currently points to
pin() {
	digest="$(docker buildx imagetools inspect "$1" --format '{{.Manifest.Digest}}')"
	[ -n "$digest" ] || return 1
	echo "$1@$digest"
}

# Fail instead of recording an empty version
emit() {
	if [ -z "$2" ]; then
		echo "Could not resolve $1" >&2
		exit 1
	fi
	echo "$1=$2"
}

case "${1:-}" in
anki)
	base="$(pin python:slim)"
	release="$(curl -fsSL https://pypi.org/pypi/anki/json)"
	version="$(printf '%s\n' "$release" | jq -er .info.version)"
	emit BASE "$base"
	emit ANKI_VERSION "$version"
	;;
caddy)
	builder="$(pin caddy:builder-alpine)"
	base="$(pin caddy:latest)"
	tags="$(git ls-remote --tags --refs https://github.com/caddy-dns/cloudflare)"
	cloudflare="$(printf '%s\n' "$tags" | sed 's|.*refs/tags/||' | grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' | sort -V | tail -n 1)"
	branch="$(git ls-remote https://github.com/klzgrad/forwardproxy refs/heads/naive)"
	forwardproxy="$(printf '%s\n' "$branch" | cut -f 1)"
	emit BUILDER "$builder"
	emit BASE "$base"
	emit CLOUDFLARE_VERSION "$cloudflare"
	emit FORWARDPROXY_REF "$forwardproxy"
	;;
radicale)
	base="$(pin alpine:latest)"
	# Keep this package list in step with build/radicale.dockerfile
	plan="$(docker run --rm "$base" apk add --simulate --no-cache radicale py3-bcrypt uwsgi uwsgi-python3)"
	packages="$(printf '%s\n' "$plan" | sed -n 's/^([0-9/ ]*) Installing //p' | sort)"
	if [ -z "$packages" ]; then
		echo "Could not resolve Alpine packages" >&2
		exit 1
	fi
	emit BASE "$base"
	echo "$packages"
	;;
postgres)
	release="$(curl -fsSL https://api.github.com/repos/pgsty/vchord/releases/latest)"
	version="$(printf '%s\n' "$release" | jq -er '.tag_name | select(test("^[0-9]+\\.[0-9]+\\.[0-9]+$"))')"
	emit VCHORD_VERSION "$version"
	;;
*)
	echo "Usage: $0 anki|caddy|radicale|postgres" >&2
	exit 2
	;;
esac
