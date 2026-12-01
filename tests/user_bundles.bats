#!/usr/bin/env bats

load '/opt/bats/node_modules/bats-support/load.bash'
load '/opt/bats/node_modules/bats-assert/load.bash'

CHECK=/etc/s6-overlay/scripts/check-user-bundles.sh
BASE_BUNDLE=/etc/s6-overlay/user-bundles.d/user/contents.d

setup() {
    if [[ ! -f /etc/s6-overlay/scripts/s6-init ]]; then
        skip "/etc/s6-overlay/scripts/s6-init not found, skipping tests"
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
    local base_services
    mapfile -t base_services < <(ls "${BASE_BUNDLE}")
    assert [ "${#base_services[@]}" -gt 0 ]

    run s6-rc -a list
    assert_success
    for svc in "${base_services[@]}"; do
        assert_line "${svc}"
    done
}
