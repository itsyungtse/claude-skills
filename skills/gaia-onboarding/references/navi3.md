# Stage 2a — navi3 local environment

**Repo:** GitHub `gaia-rd/navi3`
**Stack:** Elixir / Phoenix 1.8 + Rust (Rustler, `native/`) + React 19 / Vite (`frontend/`) +
PostgreSQL 15+ (pgvector) + MinIO (via docker-compose)

> Prerequisite: Stage 1 (`00-common-macos.md`) is done, including GitHub SSH.
> The install commands are recommendations; **defer to the repo's `README.md` / `AGENTS.md`
> for exact versions and details.**

---

## Prerequisites (from the README)

| Tool | Version | Purpose |
|---|---|---|
| Elixir | ~> 1.15 | Backend |
| Node.js | 20+ | Frontend |
| PostgreSQL | 15+ with `pgvector` | Primary DB + vectors |
| Rust toolchain | latest stable | ~47 crates under `native/` |
| Docker | any (**use OrbStack**) | Runs MinIO |
| Python | 3 | Used by `mix smoke` |

---

## 2a.1 OrbStack (replaces Docker Desktop)

```bash
brew install --cask orbstack
```

Open the OrbStack app once so it initializes. Verify:

```bash
docker version
docker compose version
```

## 2a.2 Elixir / Erlang

```bash
brew install elixir          # pulls Erlang/OTP as well
elixir --version             # confirm ~> 1.15 (or newer)
```

> If the team pins versions with a version manager (asdf/mise), use that instead to match CI —
> ask the team whether a specific version is required.

## 2a.3 Node.js 20+

```bash
brew install node@20
node --version               # v20.x
npm --version
```

> Prefer nvm? `brew install nvm`, then `nvm install 20 && nvm use 20`.

## 2a.4 Rust toolchain

```bash
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh
source "$HOME/.cargo/env"
rustc --version
cargo --version
```

## 2a.5 PostgreSQL 15 + pgvector

```bash
brew install postgresql@15
brew services start postgresql@15
brew install pgvector            # provides the vector extension for brew's postgres
```

Add `psql` to PATH (Apple Silicon example; follow the terminal's caveats):

```bash
echo 'export PATH="/opt/homebrew/opt/postgresql@15/bin:$PATH"' >> ~/.zprofile
source ~/.zprofile
psql --version
```

Create the dev DB / role (the README defaults are user `gaia` / pass `gaia_dev` / db
`gaia_dev`; defer to the actual `config/dev.exs`):

```bash
psql postgres -c "CREATE USER gaia WITH PASSWORD 'gaia_dev' CREATEDB;"
psql postgres -c "CREATE DATABASE gaia_dev OWNER gaia;"
```

> `mix setup` usually handles migrations and the extension. If it reports a missing `vector`
> extension, see `troubleshooting.md`.

## 2a.6 Python 3

```bash
python3 --version            # macOS usually ships it; otherwise: brew install python
```

## 2a.7 Clone the repo

```bash
cd ~/work 2>/dev/null || mkdir -p ~/work && cd ~/work   # pick your own workspace dir
git clone git@github.com:gaia-rd/navi3.git
cd navi3
```

## 2a.8 Install dependencies + start services (the README quick start)

Run each line and check the result:

```bash
mix setup                    # deps + DB + migration + seeds
cd frontend && npm install && cd ..
docker compose up -d         # start MinIO
./start.sh start             # backend 4000 + frontend 3000
```

## 2a.9 Verify it's running

- Frontend: <http://localhost:3000>
- Backend API: <http://localhost:4000>
- MinIO Console: <http://localhost:9001> (`minioadmin` / `minioadmin`)

Smoke test (needs the backend already running on 4000; ~10s, ~44 assertions):

```bash
mix smoke
```

## 2a.10 Development / pre-commit

```bash
mix phx.server               # dev server (hot reload)
mix test                     # tests
mix precommit                # required before committing: warnings-as-errors + format + test

cd frontend
npm run dev                  # Vite HMR
npm run lint
```

> Backend style rules are in the repo's `AGENTS.md` (Phoenix 1.8 / Ecto / test conventions —
> e.g. HTTP client only via `Req`, no `Process.sleep` in tests).

---

### navi3 checklist

- [ ] `elixir`, `node`, `rustc`, `psql`, `docker` versions all meet requirements
- [ ] `mix setup` succeeds; `docker compose up -d` brings MinIO up
- [ ] after `./start.sh start`, ports 3000 / 4000 / 9001 all load
- [ ] `mix precommit` is green
