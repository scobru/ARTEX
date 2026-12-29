# ARTEX on CapRover

One container: the panel and PostgreSQL, built from this branch.

## Deploy

1. Create the app and tick **Has Persistent Data**.
2. App Configs, Persistent Directories: add path `/persist`. Without it every deploy erases all data.
3. Deployment, Method 3: this repository, branch `caprover`.
4. HTTP Settings: enable HTTPS and Force HTTPS.
5. App Logs: copy the line with `Setup token`.

## What this mode gives up

- `ARTEX_SANDBOX=off`: agent commands run inside the panel container as an
  unprivileged user. There are no per-task worker containers and no egress
  proxy enforcing the task scope. Test only targets you are authorized to test.
- No Docker socket is mounted, so the app cannot control the host.
- Keep one instance. Two instances would share one PostgreSQL data directory.

For the sandboxed setup use `docker compose` on a dedicated server.
