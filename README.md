# Analysing Rubin data on the CANFAR Science Platform

To examine a Rubin image, compare the sources detected in two visits or
work through a Rubin tutorial, start with a **Notebook** session. Once you
have a script that measures the sources in one visit, you can test it in
**WebTerm** and run it on a larger sample as a **Headless** job. **T3 Code**
lets you work on the same script with a coding agent.

All three images include the LSST Science Pipelines. Your CANFAR home
directory and the project directories you have access to are available
across sessions. Save your notebooks, scripts and results there so you
can change sessions without copying files. Files in `/tmp` disappear when
the session ends.

## Launch a session

You need a CADC account with [access to the CANFAR Science Platform](https://www.opencadc.org/canfar/edge/platform/get-started/).
Sign in to the [Science Portal](https://www.canfar.net/) and select **Launch
Session**. Choose the **Kind**, set **Project** to `lsst` and select the
**Image** from the table. For either Contributed application, leave the
command and arguments empty. Select **Launch** and open the card under
**Active Sessions** when its status is **Running**.

| Kind | Image in the `lsst` project | What opens |
| --- | --- | --- |
| Notebook | `notebook:latest_daily` | JupyterLab with Rubin tutorials and access to Firefly |
| Contributed | `webterm:latest_daily` | A terminal in your browser with the LSST environment loaded |
| Contributed | `t3code:latest_daily` | T3 Code with a project directory, terminal and coding agents |

For [batch processing](#run-a-script-as-a-headless-job), use the Notebook
image with the Headless kind. The Notebook and WebTerm images contain the
same software. The session kind determines which application starts.
The `latest_daily` tag changes as the images are rebuilt. Record the
software version, input collections and data IDs used for your analysis.

## Explore Rubin data in JupyterLab

Open **Tutorials** and select a Rubin notebook or choose **CANFAR** for
examples that use the services at the Canadian Astronomy Data Centre
(CADC). JupyterLab saves a copy of the tutorial so you can change the
selection of visits or the region of sky. To examine an image alongside
your notebook, open **Firefly Viewer** from the JupyterLab launcher.

The Butler locates data products by repository, collection and data ID.
To see which repository names this session recognises, run this cell
in a notebook.

```python
from lsst.daf.butler import Butler

sorted(Butler.get_known_repos())
```

If the network lookup stalls, interrupt the cell and run
`%env DAF_BUTLER_REPOSITORY_INDEX=/arc/projects/LSST/cadc_repositories.yaml`
in a new cell. Repeat the lookup. This reads the same index from ARC
for the rest of the kernel session.

For Data Preview 2, `dp2` and `canfar-dp2` refer to the repository at
CANFAR. The alias `rubin-dp2` points to Rubin's service at
`data.lsst.cloud`. The listing gives the configured names. Access to the
data depends on your account and the service you select.

JupyterLab configures CANFAR credentials and service discovery at startup.
For a tutorial that queries Rubin's own services, follow the
[Rubin token instructions](src/Welcome.md#using-rubin-services-rubin-dp2-rubin-dp1-dp02-prompt)
in the notebook welcome page. A CANFAR credential alone will not give you
access to those services.

## Run an analysis in WebTerm

WebTerm opens a Bash shell in your home directory. You can use `butler`
to inspect a repository, run a pipeline with `pipetask` or execute a
Python script you saved in JupyterLab. For example, if you saved
`measure.py` in `~/rubin-analysis`, run it in one pane and follow its
output in another.

```bash
cd ~/rubin-analysis
python -u measure.py > measure.log 2>&1
```

Press **Ctrl+b**, release both keys, then press **%**. In the new pane,
run `tail -f ~/rubin-analysis/measure.log`. The `-u` option makes Python
flush its output as the script runs. Press **Ctrl+c** in the
pane running `tail` to stop following the log. This leaves the script
in the first pane running.

[ttyd](https://github.com/tsl0922/ttyd) connects your browser to a
[tmux session](https://github.com/tmux/tmux/wiki/Getting-Started).
With the default tmux bindings, press **Ctrl+b** before each key below.

| Key | Action |
| --- | --- |
| Arrow key | Move to the adjacent pane |
| `z` | Expand the current pane to fill the window or restore the split |
| `c` | Open another shell in a new window |
| `n` or `p` | Select the next or previous window |
| `[` | Scroll back with the arrow keys or Page Up. Press `q` to return |

If you close the browser tab, reopen the **same running session** in the
Portal. WebTerm reconnects to your shells. When the CANFAR session expires
or you delete it, the processes in those shells stop. See the
[tmux guide to panes and windows](https://github.com/tmux/tmux/wiki/Getting-Started#splitting-the-window)
for more examples.

## Use T3 Code with a Rubin project

**You do not need a T3 Connect account to use T3 Code through CANFAR.**
CANFAR runs the T3 server. Pairing gives your browser access to that
server. T3 Connect is an optional way to reach the same server from
other devices. A coding agent such as Codex requires its own sign-in.

### Pair your browser through CANFAR

1. Launch `t3code:latest_daily` as a **Contributed** session. Open its
   card in the Portal. If the browser asks you to pair, leave the session
   running.
2. In WebTerm or a JupyterLab terminal under the same CANFAR account,
   run `cat ~/.t3/t3-pair-url.txt`. The two sessions share your home
   directory.
3. Open the complete link, including the part after `#token=`, in the
   browser where you signed in to CANFAR. The link is private and expires
   after 24 hours. Keep it out of notebooks, chat and support requests.
   Each new T3 session writes a fresh link.

Add the directory containing your analysis as a project. Use its full
path on CANFAR. For example, run `pwd` in the directory that contains
`measure.py` and use the path it prints. The T3 terminal and the agent
work on the files in that directory. Run only one T3 server at a time
against your home directory because both servers would use the same
database in `~/.t3`.

### Set up a coding agent

For Codex, open the T3 terminal and run `command -v codex`. If it prints
no path, follow the [Codex CLI installation guide](https://developers.openai.com/codex/cli/).
If you have npm, you can install Codex in your CANFAR home with
`npm install --global --prefix "$HOME/.local" @openai/codex`. The T3
launcher includes `~/.local/bin` in its search path.

Run `codex login --device-auth` in the terminal and follow the printed
instructions to [sign in to Codex](https://developers.openai.com/codex/auth/).
Select Codex in a new thread. For a first check, ask it to read
`measure.py` and identify which Butler collection and visit the script
uses, without changing the file. Check the answer against the script
before asking it to change the selection.

An agent can run commands with your CANFAR permissions. Review proposed
changes and check your project's data policy before sending code, data or
output to an external provider. Keep credentials out of prompts.

### Connect from another device

If you want to use [T3 on the web](https://app.t3.codes) or the
[T3 mobile app](https://t3.codes/download), follow the
[T3 Connect sign-in and remote access guide](https://t3.codes/docs/remote-access).
In the CANFAR T3 terminal, run `t3 connect link --headless` and complete
the sign-in in your browser. This links the environment on its next
start. Save your work, end the T3 session and launch a new one. Sign in
to the same T3 account on your other device and select the CANFAR
environment. The CANFAR session must be running while you use it.

## Run a script as a Headless job

For a script that runs without interaction, submit a
[Headless job](https://www.opencadc.org/canfar/edge/platform/sessions/batch/)
with `images.canfar.net/lsst/notebook:latest_daily`. Use this image for
LSST Batch Processing Service (BPS) workers as well. A Headless job runs
the command you supply. It does not start JupyterLab or perform the
notebook's service discovery and token setup.

For the example above, set the command to `/skaha/startup.sh` and supply
three arguments. Each line below is one argument. Keep the last line
together so Bash runs it in a single shell.

```text
bash
-c
setup lsst_distrib && cd "$HOME/rubin-analysis" && python -u measure.py > batch.log 2>&1
```

The job writes `batch.log` alongside the interactive log, `measure.log`.
Choose a different log name for each visit if you want to retain the
earlier measurements.

For help with a session, contact [CANFAR support](mailto:support@canfar.net)
with the session ID and image name. For build, release and proxy details,
see the [maintainer guide](MAINTAINERS.md).
