# Stage 2b — Navi local environment

**Repo:** GitLab `gitlab.gaia.net/rd/navi` (not GitHub)
**Stack:** Python API server + Kubernetes (on OrbStack's built-in K8s) + Helm + Make + devcontainer

> Prerequisite: Stage 1 (`00-common-macos.md`) is done, including GitLab SSH, and you're on the
> company network / VPN.
> Defer to the repo's `README.md` and Wiki for exact steps and versions.
> The base branch is **`dev`** (not main); name features `feature/xxx` or `hotfix/xxx`.

---

## Prerequisites (from the README)

| Tool | Version | Install |
|---|---|---|
| OS | macOS / Linux | — |
| Git | >= 2.34.0 | done in Stage 1 |
| GNU Make | >= 3.81.0 | macOS built-in (or `brew install make`) |
| GNU Gettext | >= 0.21.1 | `brew install gettext` |
| Docker | >= 27.4.0 | **OrbStack** |
| Helm | >= 3.17.1 | `brew install helm` |
| AWS CLI | latest | see below |
| kubectl | latest | see below |
| OrbStack | — | built-in K8s, replaces Docker Desktop |
| VS Code / Cursor | — | supports devcontainer |

---

## 2b.1 Install the CLI tools

```bash
brew install gettext helm awscli kubectl
brew install --cask orbstack        # skip if navi3 already installed it
```

Verify:

```bash
make --version          # >= 3.81
gettext --version
helm version             # >= 3.17.1
aws --version
kubectl version --client
docker version           # provided by OrbStack
```

> AWS CLI can also be installed via the official docs:
> <https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html>

## 2b.2 Enable Kubernetes in OrbStack

1. Open the OrbStack app → Settings → enable **Kubernetes**.
2. Per the README's `readme/orbstack-k8s-settings.png`: enable the cluster and expose services to
   local network devices.
3. Verify:
   ```bash
   kubectl config current-context   # should point to orbstack
   kubectl get nodes                # a ready node appears
   ```

## 2b.3 Clone the repo (GitLab)

```bash
cd ~/work 2>/dev/null || mkdir -p ~/work && cd ~/work
git clone git@gitlab.gaia.net:rd/navi.git    # SSH (recommended)
# or https: git clone https://gitlab.gaia.net/rd/navi.git
cd navi
```

## 2b.4 One-time setup (the README's One-Time Setup, in order)

> **Get the values for `env/env.yaml` from the team lead — do not make them up.**

```bash
# Step 1: create env/env.yaml (use env/example.yaml for the keys; get values from the team)
#         you can start from the template:
cp env/example.yaml env/env.yaml   # then fill in the real values

# Step 2: build the development images
make build-dev

# Step 3: generate the local development certificate
make cert

# Step 4: enable K8s in OrbStack and expose services (see 2b.2, GUI step)

# Step 5: compile i18n
make compile-i18n

# Step 6: initialize the database
make init-db
```

Check each step's output for errors; if something is stuck, see `troubleshooting.md` or ask the team.

## 2b.5 Start the dev server

```bash
make start
```

Verify the pages (local):

| Item | URL |
|---|---|
| Web | <https://localhost:30443> |
| API | <https://localhost:30443/api/v1/> |
| API Docs (internal) | <https://localhost:30443/api/v1/docs> |

> The local certificate is self-signed, so the browser shows a security warning — in dev you can
> proceed (it's produced by `make cert`).

## 2b.6 (Optional) Dev Container

1. Open the project in VS Code / Cursor.
2. Install the **Remote Development Extension Pack** (`ms-vscode-remote.vscode-remote-extensionpack`).
3. Command Palette → `Remote-Containers: Reopen in Container`.
4. Close the auto-forwarded ports (30080 & 30443).

## 2b.7 Development workflow & common commands

- Branch `feature/xxx` or `hotfix/xxx` off `dev`.
- When done → commit / push → open a PR on GitLab → get approval → merge into `dev`
  (a **squash merge** is recommended).
- List all available commands:
  ```bash
  make help
  ```
- The full flow for adding an environment variable (env.yaml / example.yaml / description.yaml +
  chart + config.py) is in the README's "How to Add a New Environment Variable".

---

### Navi checklist

- [ ] `make`, `gettext`, `helm`, `aws`, `kubectl`, `docker` versions all meet requirements
- [ ] OrbStack K8s enabled; `kubectl get nodes` is healthy
- [ ] `env/env.yaml` filled in with values obtained from the team
- [ ] `make build-dev` / `make cert` / `make compile-i18n` / `make init-db` all succeed
- [ ] after `make start`, <https://localhost:30443> loads
