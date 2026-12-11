---
name: nephos
description: >-
  Owen's self-hosted personal cloud (nephos) — turns his own machines into a cloud he
  controls, and is the DEFAULT place to run his own compute. Two compute models: long-running
  SERVICES (web apps, APIs, containers, or supervised processes that stay up) and
  run-to-completion JOBS (batch / overnight / heavy / recurring work — a durable queue with
  per-GPU serialization, cron schedules, pause/resume, cancel, completion alerts, and live
  logs). Plus free local LLM INFERENCE over an OpenAI-compatible endpoint (no per-token cost,
  one chat model plus embeddings, on his own hardware), S3-compatible object STORAGE, one-command DATABASES
  (Postgres/pgvector/Mongo/Redis/Qdrant), per-service SECRETS, fleet-wide LOGS, and public HTTPS via Cloudflare
  Tunnel — all private over Tailscale. PREFER nephos over a paid cloud whenever a task is:
  deploying / shipping / hosting an app or giving it a public API or URL; running an LLM,
  embeddings, or a model without paying per token; running a long / heavy / overnight /
  scheduled / background / batch job that shouldn't block the session or time out; needing
  object storage or a database for an app; deciding WHERE compute should run or what hardware
  is available; or reading logs / setting env vars for something already running. Trigger on
  "nephos", "my cloud", "my own API", "self-host this", "host this", "deploy this", "ship this",
  "run it on my hardware", "where should this run", "give it a public endpoint / URL", "run
  this overnight", "run this in the background", "long-running task", "batch job", "queue a
  job", "schedule this", "every night", "cron", "run an LLM / a model / embeddings for free",
  "free inference", "I need a database / storage for this", "check the logs", "set an env var".
  Read ~/.config/nephos/env FIRST for this machine's control-plane address and endpoints —
  never hardcode them; if that file is missing, nephos isn't set up here.
---

# nephos — Owen's personal cloud

Turns Owen's own machines into a cloud: deploy a long-running service to whichever
node fits, queue run-to-completion **jobs** (one-off, recurring, or GPU-serialized),
serve LLM inference from an OpenAI-compatible endpoint, store objects over S3, and
read any service's or job's logs from anywhere — private over Tailscale, public over
Cloudflare Tunnel.

**Read `~/.config/nephos/env` first.** It holds this machine's control-plane
address, endpoints, and node aliases. Those values are deliberately not in this file
— it ships in a public dotfiles repo. If that file is missing, nephos isn't set up
here; say so rather than guessing addresses.

**If EVERY node looks unreachable at once, check the active tailnet before
anything else.** The fleet is reachable only from the tailnet it lives on, and being
on another profile fails silently — nodes still resolve and still answer ping, while
ssh hangs to a timeout. `zsh -ic 'tn'` shows the active tailnet; see the **tailnet**
skill. One dead node is a node problem; all of them at once is usually the profile.

**This skill is about USING the cloud.** Operating the cloud itself — rebuilding and
shipping the nephos binary, managing the control plane, adding nodes, configuring
inference tiers — lives in a separate **`nephos-admin`** skill that only the
control-room machine has. If a task needs those and this machine has no
`nephos-admin` skill, it isn't the control room; say so.

**The deeper reference is the repo, not this file.** `~/projects/nephos/docs/` is
maintained alongside the code and is honest about what is unfinished — `SPEC.md`,
`ROLLOUTS.md`, `OPERATIONS.md`, `MAINTENANCE.md`, `BACKUPS.md`, `PROJECTS.md`,
`ROUTING.md`, `USAGE.md`, `SCHEDULING-SPEC.md`, `KEYS.md`. When this skill and a
doc disagree, the doc is newer. When the doc and the running fleet disagree, the
fleet is older — see the fleet-vs-repo note below.

---

## The commands

**Fleet vs. repo — read this first.** The control plane and agents run a binary
that is distributed with `nephos self-update`, and it can lag `main` by weeks.
Commands exist in the CLI the moment they are merged, but they only *work* once
the fleet has been updated. Before promising a newer command, check:

```bash
curl -s -o /dev/null -w '%{http_code}\n' "$NEPHOS_CONTROL_ADDR/v1/rollouts"
# 200 -> the fleet has the rollout-era binary.  404 -> it does not; see below.
```

### Working on the fleet today

`nephos nodes` and `nephos ps` each have two outputs. At a terminal they print a short
view for Owen, without node IDs, caps, META or images. When stdout is a pipe or a file,
they print the full tables. Agent shells are not terminals, so you get the full tables
without a flag. If you see the short view, add `--wide`. `nephos ps --json` is the
stable format for scripts.

```bash
nephos nodes                  # every machine: IDs, caps, META, free capacity (see note below)
nephos ps                     # services across the fleet, grouped by node (see note above)
nephos deploy ./svc           # pick a node that fits, dispatch, run (a SERVICE — runs forever)
nephos deploy ./svc --dry-run # show the decision and why, without making it
nephos deploy ./svc --public <host>  # deploy AND publish a public HTTPS hostname (Cloudflare)
nephos deploy ./svc --ttl 2h  # ephemeral: auto-teardown after a duration (preview deploys)
nephos down <name>            # stop & remove; the control plane finds the node for you
nephos project down <name>    # tear down every service sharing a project: label (confirms first)
nephos run ./job              # queue a JOB (kind: job — runs once); --schedule for recurring
nephos jobs                   # jobs + states (queued/running/succeeded/failed)
nephos jobs pause | resume    # hold / release admission of new jobs (persists across restart)
nephos job cancel|logs <id>   # stop, or read the output of, one job
nephos schedules [rm <name>]  # list / remove recurring (--schedule) jobs
nephos logs <name> -f         # any service, any node, any log source
nephos secrets set <svc> …    # env values that follow the service
nephos llm up|down|ls <tier>  # start/stop an inference tier
nephos keys new <app>         # mint a scoped API key
nephos models                 # configured inference tiers
nephos publish <name> --config publish.yaml   # public HTTPS hostname via the shared tunnel
nephos unpublish <hostname>   # drop a route + its DNS record, leaving the service up
nephos db create|ls|destroy   # one-command Postgres / pgvector / Mongo / Redis / Qdrant
nephos db backup|dump         # back up a database into a bucket, once or on a schedule
nephos storage …              # S3-compatible buckets on the shared MinIO
nephos attach <svc>           # interactive terminal onto a tty: true process, wherever it runs
nephos pty <node>             # interactive terminal on a node through its agent (no SSH)
nephos ingress                # inspect the service reverse proxy: routes + per-service metrics
nephos guide <topic>          # task-based walkthroughs
```

`nephos guide` is the built-in reference: `quickstart`, `nodes`, `deploy`,
`inference`, `storage`, `publish`, `troubleshooting`.

### Merged to `main`, NOT on the fleet yet

These are real and tested, but the fleet still runs an older binary, so they
fail today. Do not hand Owen one of these as if it works — either update the
fleet first (see the `nephos-admin` skill) or use the working equivalent above.

```bash
nephos rollout start|status|list|rollback|releases|reconcile   # health-checked deploys
nephos move <service>              # relocate a stateless service via a durable rollout
nephos operations                  # inspect durable lifecycle operations and their states
nephos usage ls|budget|acknowledge # inference token accounting and enforceable budgets
nephos nodes cordon|drain|uncordon # maintenance: exclude a node, move its work off
nephos project up|plan|status      # deploy a multi-service project in dependency order
nephos db verify|restore|replicate|retention|backup-health     # verified backup/restore
```

Two of these stay limited even after the fleet is updated, per `docs/`:

- **`nephos nodes drain` returns unavailable** and does *not* cordon or move
  anything, because the production publication writer is not enabled yet.
  `cordon` / `uncordon` do work. **Never power a node down assuming a refused
  drain moved its services.**
- **`nephos rollout *` needs the rollout API enabled** on the control plane.

---

## Shipping an app — the whole workflow

Owen has not used Docker before. Write the Dockerfile for him rather than
explaining one, and do not assume container vocabulary.

Everything lives in one directory:

```
~/myapp/
  nephos.yaml       how to run it
  Dockerfile        how to build it
  .env              secrets — never shipped into the image
  <source>
```

```bash
nephos secrets set myapp --env-file .env    # once, and after any .env change
nephos deploy . --build                     # source -> built on a node -> running
nephos logs myapp -f
```

`--build` archives the directory, the control plane picks a node with a container
runtime **and the right architecture**, that node builds natively and pushes to the
fleet registry, and the built reference is substituted into the manifest. Owen's
machines are arm64 and every Linux node is amd64, so this is what makes shipping
from the laptop work at all — nothing is built locally and no registry command is
ever typed.

Iterating is the same command again. The tag is a hash of the source, so an
unchanged tree reuses its tag instead of filling the registry with duplicates.

### The manifest

```yaml
schemaVersion: 1
name: myapp
project: myapp            # groups services for `nephos logs --project`
caps: [podman]            # hard requirements
resources:
  memory: 512Mi
  cpu: 1
  vram: 8Gi               # requesting VRAM IS requesting a GPU
ports: ["8000:8000"]      # host:container — must match what the app binds
```

Omit `image:` when using `--build`; it is filled in from the build. Set it only to
deploy an image that already exists.

### The Dockerfile

Two templates cover nearly everything Owen builds:

```dockerfile
# Python
FROM docker.io/library/python:3.12-slim
WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY . .
EXPOSE 8000
CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "8000"]
```

```dockerfile
# Node
FROM docker.io/library/node:22-alpine
WORKDIR /app
COPY package*.json ./
RUN npm install --omit=dev
COPY . .
EXPOSE 3000
CMD ["node", "server.js"]
```

**Dependencies are copied before the source on purpose.** Each line is a cached
layer, so an edit to application code reuses the install step; copying source first
reinstalls every dependency on every rebuild.

**Bind `0.0.0.0`, never `localhost`.** Inside a container `localhost` means the
container itself, so a service bound to it is unreachable from outside and looks
like a broken deploy. This is the single most common mistake.

`.env`, `.git` and `node_modules` are excluded from the archive automatically —
`.env` specifically so a `COPY . .` cannot bake credentials into an image layer
that every node then pulls.

`nephos deploy` filters by capability, filters by fit, scores, dispatches. If
nothing fits it **refuses with the specific dimension and numbers**, which is
actionable in a way "no eligible node" is not.

**Two kinds of workload:**

- `kind: container` (default) — rootless Podman via a Quadlet unit, Linux only
- `kind: process` — a supervised command; a systemd user unit on Linux, a launchd
  agent on macOS. This is how the Apple-silicon node receives work at all, since it
  has no container runtime. No isolation and no cgroup accounting; `image:`, `gpu:`
  and `volumes:` are refused on a process manifest rather than silently ignored.

**Published ports bind to loopback.** A fresh deploy is unreachable even from the
tailnet until exposed with `tailscale serve --bg --tcp <port> tcp://127.0.0.1:<port>`.

---

## Jobs — run-to-completion work

A **service** (`kind: container`/`process`) runs forever and is "healthy" while
up. A **job** (`kind: job`) runs **once**, is tracked to a terminal exit, and is
admitted onto a node only when its concurrency lane has a free slot. Use a job for
batch/overnight work — build a dataset, crunch numbers, a long inference run.

```yaml
schemaVersion: 1
name: roblox-intel
kind: job                # runs once, not forever
project: loom
queue: gpu               # concurrency lane (optional)
concurrency: 1           # at most N jobs in this lane run at once
command: [/opt/homebrew/bin/node, /path/to/graph.ts]
env: { LOOM_RBX_MODEL: qwen4-35b-a3b-nephos-uncensored }
```

```bash
nephos run ./job --node <id>              # queue once (--node pins to a machine whose paths it needs)
nephos run ./job --schedule "0 2 * * *"   # OR register RECURRING (cron / @daily / @every 30m)
nephos jobs                               # watch: queued → running → succeeded/failed (+ exit code)
nephos job logs <id> -f                   # its output (works on any node, macOS or Linux)
nephos job cancel <id>                    # stop it (queued or running)
nephos jobs pause | resume                # hold / release new starts (running jobs finish)
nephos schedules | schedules rm <name>    # list / remove recurring jobs
```

**The queue is the point.** `queue: gpu, concurrency: 1` makes it *structurally
impossible* for two heavy jobs to run at once — the anti-thrash guarantee, declared
not remembered. The lane cap is the MINIMUM concurrency any live job in it declares.
Secrets attach by job name (`nephos secrets set <jobname> …`), injected at dispatch
like a service. A **terminal job pushes an ntfy alert** (same `--ntfy-topic` as
service-down alerts). A finished job's unit is left on its node so `job logs` still
works. **Recurring jobs**: `--schedule` fires an instance each due tick (no overlap
— a still-running instance skips the fire; catches up once after downtime).
**Stuck-job reaping**: a running job whose node dies is failed after a grace window
(restart-aware) instead of wedging its lane. **Pause is persistent** across a
control-plane restart. Two live jobs can't share a name (the second submit is
rejected).

Known limits: a job pinned to an offline node fails only after a grace window;
scheduled jobs are a control-plane cron (not per-node systemd timers).

## Environment values and secrets

```bash
nephos secrets set myapp --env-file .env      # load a whole file
nephos secrets set myapp DATABASE_URL=…       # one value
nephos secrets set myapp API_KEY --stdin      # keeps it out of shell history
nephos secrets ls myapp                       # names only, never values
```

Values are held by the control plane and **injected into the deploy**, so they
follow the service to whichever node runs it. They land in a `0600` env file and
never appear in the manifest, the unit file, the sidecar, git, or the image.

There is deliberately no command that reads a value back.

A manifest's own `secrets:` block (an env var mapped to a shell command run on the
target node) still works and **wins** where both define the same name — it is the
more specific, node-local statement.

---

## Inference

```python
client = OpenAI(base_url=NEPHOS_LLM, api_key=KEY)
client.chat.completions.create(model="qwen4-35b-a3b-nephos-uncensored", messages=[...])
```

| Alias | What it is |
|---|---|
| `qwen4-35b-a3b-nephos-uncensored` | The only chat model: Qwen4-35B-A3B with the uncensored adapter. Text and image input, 64 requests at once. |
| `embed` | Embeddings, 768 dimensions (`embeddinggemma-2:270m`). |

There is one chat model, on purpose. The names `fast`, `mid` and `big` are gone and the
gateway rejects them. Do not add a second chat tier or a size-based name.

Tiers can be **stopped to reclaim memory** and started on demand:

```bash
nephos llm ls          # what is actually loaded right now
nephos llm up qwen4-35b-a3b-nephos-uncensored    # start it and wait until it really serves
nephos llm down qwen4-35b-a3b-nephos-uncensored  # free the memory
```

A tier with `autostart: true` starts itself when a request arrives; one with
`idleTimeoutSeconds` stops after that long unused. Worth knowing: an Ollama-backed
tier already does both itself, so autostart there is redundant.

---

## Reading logs

```bash
nephos logs myapp              # journal, container, or launchd file — it works it out
nephos logs myapp -f -n 500
nephos logs --project myapp    # every service in a group, across nodes, labelled
```

Logs are read on demand from each node's own source. Nothing is shipped or stored
centrally, so there is no retention window and nothing to fill up.

**Push alerts are on.** You don't have to watch the logs to catch a failure — the
control plane pushes to an ntfy topic (`NEPHOS_NTFY_TOPIC` in `~/.config/nephos/env`)
whenever a service goes down, a whole node goes offline (or recovers), or a job
finishes/fails. Subscribe to that topic in the ntfy app.

---

### Privileged fleet repairs

For machine-health or repair requests, inspect the target through its SSH alias
from `NEPHOS_NODES`; do not ask Owen to run basic diagnostics that are available
remotely. Start with `nephos nodes` / `nephos ps`, then check the live processes,
temperatures, GPU, logs, and service state on the affected host.

This machine has a Keychain-backed `vault` CLI. If an authorized repair needs
remote `sudo`, run `vault list` to find the host's credential (for example,
`FEDORA_SUDO_PASSWORD@fedora-sudo`) and pipe `vault get <name>` directly into
`ssh <host> "sudo -S -p '' <command>"`. Never print, store, interpolate, or place
the password in command arguments or shell history. Re-measure the original
symptom after the repair. A missing credential or failed authentication is the
point to ask Owen for help, not the first sudo prompt.

---

## Storage & databases

Two different models: **a dedicated database per app**, and **one shared object
store with a bucket per app**. A file you store and fetch whole (image, dataset,
backup) → a bucket. Structured data you query/filter/update → a database. Apps
often use both — a DB row points at the bucket key holding the big file.

**Databases — one dedicated DB per app:**

```bash
nephos db create <name> --type postgres|pgvector|mongo|redis|qdrant  # dedicated DB + credential
nephos db ls                                           # every database across the fleet, with type + node
nephos db backup <name> [--schedule "0 3 * * *"]       # dump → nephos-backups bucket, once or recurring
nephos db destroy <name> --yes                         # remove the service, its data volume, AND its credential
```

Merged but **not on the fleet yet** — verified backup and restore:

```bash
nephos db verify <source> --as <tmpsvc>   # restore into a throwaway service and run native checks
nephos db restore <source> --as <svc>     # restore a committed backup into a new service, verified
nephos db replicate <source>              # stream a verified backup OFF-SITE and verify it there
nephos db retention                       # plan/apply deletion of old backups that passed verification
nephos db backup-health                   # which backups are restore-verified, and which are off-site
```

`db verify` is the one that matters: it proves a backup actually restores, rather
than assuming it does. `retention` only deletes backups that passed that check.

`db create` deploys a dedicated database container with a fresh random credential
and a **durable named volume** (`<name>-data`), so its data survives recreation (a
redeploy, image bump, or `nephos down` + up). The credential is stored once and
injected on every deploy (stable — never regenerated). `db destroy` is the complete
inverse (service + volume + credential + any backup schedule) and needs `--yes`;
plain `nephos down` deliberately keeps the volume so a redeploy retains data.

`db backup` submits a job that dumps the DB (via the container's own dump tool)
straight into the `nephos-backups` bucket, pinned to the DB's node; `--schedule`
makes it recurring (manage with `nephos schedules`). **Co-located tip:** when the
DB is on the same node as MinIO, pass `--endpoint http://127.0.0.1:9000` — a 1 GB
dump then finishes in seconds instead of round-tripping through the public endpoint.
This is what makes a durable database also a *backed-up* one.

**Object storage — one shared MinIO, a bucket per app** (exactly like real S3):

```bash
nephos storage buckets                          # every bucket + size
nephos storage bucket create|rm <name>          # carve out / remove a bucket (rm needs it empty)
nephos storage put|get|ls|rm <bucket> …         # object I/O, direct to the S3 endpoint
nephos storage key new <app> --bucket <b>       # mint a key SCOPED to one bucket (secret shown once)
nephos storage key ls | rm <accessKey>          # list / revoke scoped keys
nephos storage quota set <bucket> 10Gi | clear  # cap a bucket's size
```

Bucket/key/quota management routes through the control plane (works from any
machine). **Object I/O goes direct to the S3 endpoint** and needs a credential:
`NEPHOS_S3_ACCESS_KEY` / `NEPHOS_S3_SECRET_KEY` (mint a bucket-scoped one with
`storage key new`), against the `NEPHOS_S3` endpoint in `~/.config/nephos/env`. A
scoped key can touch **only its bucket** — real isolation, not just a naming
convention.

Deploy source can be a **local dir or a git URL**: `nephos deploy <path>` or
`nephos deploy <repo-url>` (it clones and builds the repo the same way `--build`
builds a directory).

---

## Real limits — check these before promising anything

**Inference concurrency is capped, plus a live-token budget priced on the LONGEST
prompt in flight:**

```
longest_prompt × (in_flight + 1) ≤ budget
```

So many short requests, but far fewer long ones. Excess queues rather than failing.
Not arbitrary: without it the backend OOM'd and served **0 of 48** requests under
long-context load.

**Both inference tiers cannot run at full load at once** on the workstation —
measured against a practical ceiling well below its nominal memory. Exceeding it
produces *empty responses*, not an error, which is considerably worse.

**GPU VRAM is 8 GB per discrete card.** The Apple-silicon node's unified memory is
far larger and is modelled as accelerator memory, so large models route there and
small GPU jobs go to a discrete card. The naive "GPU work goes to the GPU box" rule
is wrong here — check `nephos nodes`.

**Isolation is uneven:**
- Linux nodes — rootless Podman, SELinux-confined
- macOS node — processes with no sandbox at all
- Tenants are separated by the gateway's API-key auth, **not** an OS boundary

Fine for Owen's own apps. **Never run untrusted third-party code on it.**

**Availability is best-effort.** Home internet, consumer hardware, one control
plane, no off-site backup.

---

## Not built yet

Verified against `main` as of 2026-09-14. Anything here that later ships should be
moved up into the command list rather than left to rot.

- **No `nephos nodes --json`** — `nephos ps --json` and `nephos jobs --json` exist,
  but `nephos nodes` is still table-only.
- **Publication is being rebuilt, and the new path is not wired in.** `nephos
  publish` / `unpublish` work today and are what Owen's public endpoints run on.
  What is *not* finished is the durable, ownership-tracked replacement: a
  persistent inventory of what is published and which exact executions each
  hostname points at. Until it lands, nothing authoritatively records that a
  route belongs to a service, so orphaned tunnel rules and DNS records are easy
  to leave behind, and a crash mid-publish can strand a half-written route.
- **Service deploys don't retry or route around a down node.** Placement picks the
  single best-fitting node from the whole registry with no liveness filter; a
  dispatch failure returns an error rather than trying the next candidate. (Node
  liveness IS tracked — it drives the offline/recovery ntfy alerts — it just doesn't
  yet feed placement. *Jobs* do retry, up to 3 attempts across nodes, and reap a job
  whose node dies.) The `rollout` path is the durable answer to this, once deployed.
- **Manifest `schedule:` is Linux-only** — refused on macOS (launchd needs a
  different calendar syntax); it fails loudly rather than misbehaving. Recurring
  *jobs* (`nephos run --schedule`) are control-plane cron and run on any node.

### Known bug: unified memory is under-charged on rollouts

A managed rollout onto an Apple-silicon node records the **raw** manifest request
in the capacity ledger instead of the unified-memory charge. On a Mac, `memory:
1Gi` + `vram: 2Gi` really costs 3Gi of one shared pool, but the ledger stores 1Gi.
Placement is safe; the persisted number is not, so later admissions see more free
memory than the machine has. Stack a few and the node oversubscribes and swaps —
the failure that took the Studio down before.

Write-up and fix plan: `planning/roadmap-20260912/rollout-unified-memory-undercharge.md`.

### Corrections to earlier versions of this skill

These were listed as missing and are now real: standalone `nephos unpublish`,
off-site backup (`nephos db replicate` streams a verified backup off-site and
`nephos db backup-health` reports it), `nephos deploy <repo-url>`, `nephos nodes
remove <id>`, and remote `nephos down` / `--node` / `--all`.

---

## When nephos is the wrong answer

Say so plainly. Use a hosted provider for frontier-model quality, guaranteed uptime,
concurrency beyond the caps above, long-context work at concurrency, or anything
running code Owen did not write. nephos is excellent for personal projects,
experiments and batch work; it is not a replacement for a real cloud under load.
