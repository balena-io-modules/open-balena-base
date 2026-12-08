# open-balena-base

balena.io services use this image as a base

## Environment (s6-overlay)

`s6-init` runs `configure-balena.sh` before s6 starts. `configure-balena.sh`
adds generated values (`*_HOST`, API keys, certificate-derived vars) to
`/etc/docker.env` and renders confd templates. `s6-init` then exports
`/etc/docker.env`, so s6 copies the values to `/run/s6/container_environment`.

The first line of each run script, and of the `CMD` entry script, decides
what env the process sees:

| Process needs                       | First line                     |
| ----------------------------------- | ------------------------------ |
| No container env (dbus, exporters)  | `#!/usr/bin/env bash`          |
| Full container env, generated too   | `#!/command/with-contenv bash` |

A `with-contenv` service does not need a `config/env` template or
`load_env_file`. Use a `config/env` template only for values that differ from
the container env for one service.

Test commands that replace a service must use the same env as the service,
for example `/command/with-contenv npm test`.

The `confd` oneshot runs `true`. The oneshot remains so that
`dependencies.d/confd` resolves.

A custom `ENTRYPOINT` must exec `/etc/s6-overlay/scripts/s6-init`, not `/init`.

`configure-balena.sh` runs before the `base` bundle and `/etc/cont-init.d`.
Certificates and `/balena` files must exist before the container starts.

Files in `/run/s6/container_environment` are world-readable and include the
generated secrets.

## Services (s6-overlay)

Define services in `/etc/s6-overlay/s6-rc.d/<name>/`. Add each service to the
`user` bundle with an empty file at
`/etc/s6-overlay/user-bundles.d/user/contents.d/<name>`.

s6-overlay ignores `user-bundles.d` when `s6-rc.d/user` exists, which drops
the base services. `s6-init` exits with an error if `s6-rc.d/user` or `user2`
exists, including one created by a confd template or by s6-overlay's
`syslogd-overlay` tarball. Move the entries in the derived image, and merge
`contents.d` by hand if `user-bundles.d/<bundle>` already exists. `git mv -k`
skips a bundle that does not exist:

```sh
mkdir -p config/s6-overlay/user-bundles.d
git mv -k config/s6-overlay/s6-rc.d/user config/s6-overlay/s6-rc.d/user2 \
  config/s6-overlay/user-bundles.d/
```

To fail the build instead of the boot, run the check after copying the
services:

```dockerfile
RUN /etc/s6-overlay/scripts/check-user-bundles.sh
```

`S6_RUNTIME_BUNDLEDIR` and `S6_RUNTIME_PROFILE` replace the base `user`
bundle, so the base services do not start unless the new bundle lists them.
