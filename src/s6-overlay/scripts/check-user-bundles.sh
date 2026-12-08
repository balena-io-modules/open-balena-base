#!/usr/bin/env bash

# s6-overlay ignores user-bundles.d when s6-rc.d/user exists, which drops the base services.
# Fail instead of booting with a partial user bundle.

LEGACY_DIR=${1:-/etc/s6-overlay/s6-rc.d}

for bundle in user user2; do
	if [[ -d "${LEGACY_DIR}/${bundle}" ]]; then
		echo "s6-init: error: ${LEGACY_DIR}/${bundle} is not supported, move its contents.d entries to /etc/s6-overlay/user-bundles.d/${bundle}/contents.d" >&2
		exit 1
	fi
done
