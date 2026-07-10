# Stage 1 — Common base (macOS)

Both projects need this stage: Homebrew, Git, SSH key, GitHub + GitLab access.
**One step at a time, verify each one.**

---

## 1.1 Xcode Command Line Tools

Many things (including git and compilers) depend on it.

```bash
xcode-select --install
```

Click install if a dialog appears; skip if it says already installed. Verify:

```bash
xcode-select -p          # should print a path
```

## 1.2 Homebrew

Check whether it's already installed:

```bash
brew --version
```

If not, install it (official command, will ask for your password):

```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
```

> **Apple Silicon (`arm64`)**: after install, add brew to PATH. The installer usually prints the
> exact commands — follow those. Typically:
> ```bash
> echo 'eval "$(/opt/homebrew/bin/brew shellenv)"' >> ~/.zprofile
> eval "$(/opt/homebrew/bin/brew shellenv)"
> ```
> Intel installs under `/usr/local` and usually needs no manual PATH step.

Verify:

```bash
brew --version
brew doctor              # warnings are usually fine; address errors
```

## 1.3 Git

```bash
brew install git
git --version            # need >= 2.34.0 (Navi's minimum)
```

Set identity (use the company email; real name):

```bash
git config --global user.name  "Your Name"
git config --global user.email "your.name@gaiatechs.com"
git config --global init.defaultBranch main
git config --global pull.rebase true
```

## 1.4 SSH key (one key works for both GitHub and GitLab)

Check for an existing key first:

```bash
ls -al ~/.ssh
```

If there's no `id_ed25519.pub`, generate one (use your own email):

```bash
ssh-keygen -t ed25519 -C "your.name@gaiatechs.com"
```

Accept the defaults (press Enter; you may leave the passphrase empty or set one). Start the
agent and add the key:

```bash
eval "$(ssh-agent -s)"
ssh-add --apple-use-keychain ~/.ssh/id_ed25519
```

Copy the **public** key (to paste into GitHub / GitLab):

```bash
pbcopy < ~/.ssh/id_ed25519.pub   # now on the clipboard
cat    ~/.ssh/id_ed25519.pub      # or just view it
```

## 1.5 Add the key to GitHub (navi3 lives here)

1. Open <https://github.com/settings/keys> → **New SSH key** → paste the public key → save.
2. Verify the connection:
   ```bash
   ssh -T git@github.com
   ```
   `Hi <your-account>! You've successfully authenticated` means it worked.
3. Confirm you can see org repos. If you lack access, ask the team to invite you to `gaia-rd`
   before trying to clone (see `navi3.md`).

## 1.6 Add the key to GitLab (Navi lives here)

1. Open <https://gitlab.gaia.net/-/user_settings/ssh_keys> → paste the **same public key** → save.
2. Verify the connection:
   ```bash
   ssh -T git@gitlab.gaia.net
   ```
   `Welcome to GitLab, @your-account!` means it worked.
   - If the company GitLab is behind VPN / the internal network, make sure they're on the
     company network or connected to the VPN first.

## 1.7 (Recommended) GitHub CLI and an editor

```bash
brew install gh                          # GitHub CLI, handy for opening PRs later
brew install --cask visual-studio-code   # or Cursor: --cask cursor
```

`gh auth login` is optional — follow the prompts (choose SSH).

---

### Stage 1 checklist

- [ ] `brew --version` OK
- [ ] `git --version` >= 2.34
- [ ] `git config --global user.email` is the company email
- [ ] `ssh -T git@github.com` authenticates
- [ ] `ssh -T git@gitlab.gaia.net` authenticates

Once all are checked, continue to `navi3.md` or `navi.md` as needed.
