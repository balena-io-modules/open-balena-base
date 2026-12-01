#!/usr/bin/env bats

load '/opt/bats/node_modules/bats-support/load.bash'
load '/opt/bats/node_modules/bats-assert/load.bash'

CHECK=/etc/s6-overlay/scripts/check-user-bundles.sh
BASE_SERVICES=(avahi-daemon certs-watch confd)

setup() {
    if [[ ! -f "${CHECK}" ]]; then
        skip "${CHECK} not found, skipping tests"
    fi
    LEGACY_DIR="${BATS_TEST_TMPDIR}/s6-rc.d"
    mkdir -p "${LEGACY_DIR}"
}

@test "legacy bundles fail the check" {
    for bundle in user user2; do
        rm -rf "${LEGACY_DIR:?}"/*
        mkdir -p "${LEGACY_DIR}/${bundle}/contents.d"

        run "${CHECK}" "${LEGACY_DIR}"
        assert_failure
        assert_output --partial "${LEGACY_DIR}/${bundle} is not supported"
    done
}

@test "clean layout passes the check silently" {
    run "${CHECK}" "${LEGACY_DIR}"
    assert_success
    assert_output ""
}

@test "booted image starts the base user bundle" {
    run s6-rc -a list
    assert_success
    for svc in "${BASE_SERVICES[@]}"; do
        assert_line "${svc}"
    done
}
