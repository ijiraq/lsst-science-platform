# Maintaining the CANFAR Rubin images

See the [user guide](README.md) for session selection and first use.

This repository maintains the WebTerm, Notebook and T3 Code images in
[the LSST project on Harbor](https://images.canfar.net/harbor/projects).
It contains the component history from
[scicon at 8935b20](https://github.com/ijiraq/scicon/tree/8935b20c9e6e9c6760212f42f04827a160f6e35f/science-containers/Dockerfiles/lsst-science-platform)
and retains the [AGPL licence](LICENSE). Run commands from this repository’s root.

## Configure publishing

1. In [Actions secrets](https://github.com/ijiraq/lsst-science-platform/settings/secrets/actions),
   set `CANFAR_HARBOR_ROBOT_PUBLISHER_USERNAME` and
   `CANFAR_HARBOR_ROBOT_PUBLISHER_SECRET`. Use a Harbor robot scoped to
   the `lsst` project with pull, push and artifact labelling permissions.
2. Before moving publication from another repository, pause its publisher.
   Check any signature policies that refer to the old workflow identity.
   Run the new workflow manually on `main` and check all three digests,
   signatures and session labels. Check the images in the Science Portal.
3. Set `PUBLISH_ON_PUSH` to `true` in [Actions variables](https://github.com/ijiraq/lsst-science-platform/settings/variables/actions)
   once the new publisher works. Leave the previous publisher disabled.
   To pause automatic releases, remove the variable. This leaves manual
   runs available.

## Update the images

Run `./check.sh` with Bash, GNU Make and Python 3. It checks shell and
Python syntax, the two welcome pages, Dockerfile inputs and the commands
that publish both versions. For a local build, install Docker with Buildx
and use a host that can run Linux amd64 containers.

- For a stack update, check the base image and package pins in the
  [Makefile](Makefile). Run `make resources-ver`, `make daf-butler-ver`
  and `make obs-subaru-ver` to inspect the versions. The
  [installer](src/install_cadc_lsst_package.sh) rebases CADC changes onto
  the versions selected by the stack. If a rebase fails, review the
  corresponding fork against that upstream version.
- For T3 Code or ttyd, update the release URL and SHA-256 checksum together
  in the [Dockerfile](Dockerfile). For the JupyterLab extension, update
  `CANFAR_LAB_EXT_VERSION`. Build and run the smoke tests below.
- For discovery services and Butler aliases, follow the
  [ARC configuration guide](arc-projects-LSST/README.md). Publishing an
  image does not update shared storage. Keep [the fallback welcome page](src/Welcome.md)
  identical to [the ARC copy](arc-projects-LSST/Welcome.md).

Record the deployed digests before replacing a floating tag. If an update
fails, pause automatic publishing and restore the previous artifacts by
digest in Harbor. Verify labels and signatures again. Rebuilding an older
commit may pick up a newer upstream base.

## Session startup

Skaha's headless template starts in the user's home. Its contributed
template keeps the image working directory, `/`. Before loading the system
profile, startup rejects either service as root or outside `/` so an empty
headless job cannot start a server. Recheck this distinction if Skaha changes
either [launch template](https://github.com/opencadc/science-platform/tree/dae2117df4ea5f9410b991aa53e6483a0899ff83/helm/skaha-config).

## Build and release

Run `make build` here to load both amd64 images into Docker. Use
`VERSION=latest_release` for the release stack. The T3 Code target extends
the WebTerm image and replaces its default command.

WebTerm and Notebook share one build and digest. Separate repositories let
Harbor assign different session labels to each copy. For BPS and other
headless jobs use `images.canfar.net/lsst/notebook:latest_daily`.

The [GitHub workflow](.github/workflows/lsst-sciplat-deploy.yml)
runs [check.sh](check.sh) on pull requests and pushes to `main`.
With the repository variable `PUBLISH_ON_PUSH=true`, pushes to `main`
also run `make deploy`. To publish manually, open [Actions](https://github.com/ijiraq/lsst-science-platform/actions/workflows/lsst-sciplat-deploy.yml),
select **Run workflow**, choose `main` and select the base version.
The daily tag follows the upstream image at build time. There is no
nightly schedule.
Each repository gets the floating
`latest_daily` tag or, for a release build, `latest_release`. We omit dated
aliases because the [Skaha image cache](https://github.com/opencadc/science-platform/blob/dae2117df4ea5f9410b991aa53e6483a0899ff83/helm/image-cache/cache-images.sh#L44)
selects the first tag per artifact. Existing `lsst/sciplat-lab` tags are
no longer updated.

The workflow attests and signs each repository by digest, then uses the
publisher robot to apply and verify global [session labels](https://www.opencadc.org/canfar/edge/platform/containers/registry/).
If verification fails, check the workflow summary and apply missing labels
in Harbor. WebTerm and T3 Code each need `contributed`. Notebook needs
`notebook` and `headless`.

Before enabling contributed access, verify that the deployment restricts
the HTTP and WebSocket routes to the session owner. WebTerm is a writable
shell. The ttyd origin check alone does not authenticate users.

## T3 Code startup and proxy

Choose the `lsst/t3code` repository. The launcher loads
the same stack as the notebook, runs `setup lsst_distrib` if needed, and
checks Python can import Butler and find `pipetask`. It adds `$HOME/.local/bin`
to PATH for a user-installed Codex CLI. Keep Codex and its credentials in
your persistent home. The notebook-specific discovery and token setup still
runs only for Jupyter.

The default `T3CODE_HOME` is `~/.t3`. This reuses the standalone T3 Connect
host identity, sessions and database. Stop the standalone server first.
Only the new LSST launcher takes the advisory lock. Never run two servers
against the same home. Existing `~/.t3-lsst` data stays separate.

Use the T3 app or app.t3.codes through T3 Connect. For direct access, open
the contributed session URL and pair the browser. The private pairing
link in `$T3CODE_HOME/t3-pair-url.txt` expires after 24 hours.

CANFAR strips the public `/session/contrib/<id>/` prefix before forwarding
requests to nginx on port 5000. nginx accepts both these session-relative
paths and direct requests with the prefix. It proxies HTTP and WebSocket
traffic to T3 on loopback port 3773 and includes the public prefix in
asset links and the pairing URL. Override the prefix with `SKAHA_SESSION_URL_PATH` and the public
origin with `CANFAR_WORKLOAD_URL` (default `https://workloads.canfar.net`).

The proxy scopes the T3 cookie to this session and rewrites browser routes,
API requests, WebSockets, pairing redirects and terminal assets. It sends
`Cache-Control: no-store` for HTML, JavaScript and CSS so a reload picks up
proxy edits. Other resources keep their upstream cache policy. When upgrading
T3, check the version-specific JavaScript matches in `src/serve-t3.sh`.
Test manual pairing, a page reload, a chat turn and opening a terminal.

Codex stores conversation history in `~/.codex/sessions` by default. Keep
that directory on persistent ARC storage. A symlink to session-local scratch
can prevent Codex from resuming previous threads.

### Test nginx changes from another session

Use your shared ARC home. Replace SESSION_ID with the contributed session ID.
The launcher writes a fresh server-level snippet on startup. Keep private
copies of changes you want to reuse and update any embedded session paths.

```bash
cd ~/.t3/nginx-dev/SESSION_ID
cp proxy.conf original.conf
# Edit proxy.conf, then request a reload.
touch reload
sleep 6
cat status
```

The watcher checks every five seconds. It tests a local snapshot with
`nginx -t` before asking nginx to reload. A failed test keeps the previous
configuration. Verify successful reloads with a browser request. To revert,
copy original.conf over proxy.conf and touch reload again. Only use trusted
configuration. The nginx process runs as your account.

## Smoke tests

Run as a non-root user, binding only to loopback. Use a temporary home
so the test does not touch your existing T3 database.

```bash
image=images.canfar.net/lsst/t3code:latest_daily
test_home=$(mktemp -d)
docker run --rm --user "$(id -u):$(id -g)" -e HOME=/tmp/home -e USER="$(id -un)" \
  -v "$test_home:/tmp/home" -e skaha_sessionid=test \
  -e CANFAR_WORKLOAD_URL=http://127.0.0.1:5000 \
  -p 127.0.0.1:5000:5000 "$image"
```

From another terminal, test the paths CANFAR sends and the direct URL.
The page should reference the public session path, and both environment
requests should return JSON.

```bash
base=http://127.0.0.1:5000
curl -fsS "$base/" | grep -F 'src="/session/contrib/test/assets/'
curl -fsS "$base/.well-known/t3/environment"
curl -fsS "$base/session/contrib/test/.well-known/t3/environment"
```

Check that `.t3/t3-pair-url.txt` in the temporary home has mode 600.
Stop the container before testing WebTerm with
`image=images.canfar.net/lsst/webterm:latest_daily`. A run with `-w /tmp` and no command
should exit with the headless diagnostic. An explicit command such as
`docker run --rm "$image" python --version` should run normally.

On CANFAR, pair the laptop, then run these commands through the agent to
check the environment inherited by its shell.

```bash
python -c 'import sys, lsst.daf.butler; print(sys.executable)'
command -v pipetask butler codex
echo "$SETUP_LSST_DISTRIB"
```

Also verify notebook discovery, a headless command, and a WebTerm reconnect.
