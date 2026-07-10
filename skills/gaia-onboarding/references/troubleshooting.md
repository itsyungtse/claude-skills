# Troubleshooting (common on macOS)

When the new hire pastes an error, check here first; if it's not covered, search the web or ask
the team.

---

## General

**`brew: command not found` (right after installing Homebrew)**
PATH isn't set. On Apple Silicon:
```bash
eval "$(/opt/homebrew/bin/brew shellenv)"
echo 'eval "$(/opt/homebrew/bin/brew shellenv)"' >> ~/.zprofile
```
Reopen the terminal and retry.

**Edited `~/.zprofile` / `~/.zshrc` but nothing changed**
Reopen the terminal, or `source ~/.zprofile`.

**`xxx: command not found` (right after `brew install`)**
Usually the package path isn't on PATH. Check the end of `brew info <pkg>` for caveats and add
the `export PATH=...` line it gives to `~/.zprofile`.

---

## SSH / Git

**`git@github.com: Permission denied (publickey)`**
1. Confirm the key is in the agent: `ssh-add -l` (if empty, run
   `ssh-add --apple-use-keychain ~/.ssh/id_ed25519`).
2. Confirm the public key is pasted into GitHub/GitLab.
3. Test: `ssh -T git@github.com` / `ssh -T git@gitlab.gaia.net`.

**`ssh -T git@gitlab.gaia.net` won't connect / times out**
The company GitLab usually requires the internal network or VPN. Make sure they're on the company
network or connected to the VPN.

**Clone says "repo not found" (but the URL is right)**
No access to that repo. Ask the team to add them to the GitHub `gaia-rd` org / GitLab `rd/navi`
project.

---

## OrbStack / Docker / K8s

**`docker: command not found`, or can't reach the daemon**
Open the OrbStack app once so it starts. `docker version` should show both Client and Server.

**`kubectl` context isn't orbstack**
```bash
kubectl config get-contexts
kubectl config use-context orbstack
```

**Navi: K8s services won't start / can't reach 30443**
Confirm Kubernetes is **enabled** in OrbStack settings and services are exposed to the local
network (the README's orbstack-k8s-settings screenshot).

**Port already in use (3000 / 4000 / 30443 ...)**
Find what's holding it, then decide what to stop:
```bash
lsof -i :3000
```

---

## navi3-specific

**`mix setup` reports a missing `vector` extension**
1. Confirm pgvector is installed: `brew list pgvector`.
2. Create it on the DB manually:
   ```bash
   psql gaia_dev -c "CREATE EXTENSION IF NOT EXISTS vector;"
   ```

**Can't connect to PostgreSQL**
```bash
brew services list           # is postgresql@15 started?
brew services restart postgresql@15
psql postgres -c '\l'        # list DBs, confirm gaia_dev exists
```

**`mix smoke` fails**
It needs `mix phx.server` already running on `localhost:4000`. Confirm the backend is up first.

**Rust / Rustler compile failure**
Confirm `rustc --version` prints something; if not, `source "$HOME/.cargo/env"` and retry.

---

## Navi-specific

**Browser still blocks https://localhost:30443 after `make cert`**
The local cert is self-signed; in dev, choose "proceed" in the browser. If it won't open at all,
confirm `make start` succeeded and the K8s services are healthy.

**Missing `env/env.yaml` values cause services to fail to start**
Get the correct values from the team lead and fill each key against `env/example.yaml` — don't
force it to run with fake values.

---

> When you can't find it here, or the environment is genuinely weird: **stop, paste the full
> error to look at together, and suggest asking the team lead** — don't try destructive commands.
