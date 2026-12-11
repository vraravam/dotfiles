---
applyTo: "**/files/--ZDOTDIR--/**,**/files/--XDG_CONFIG_HOME--/zsh/**,**/files/--HOME--/.shellrc,**/files/--HOME--/.zshenv,.zprofile"
name: dotfiles-zsh-startup
description: Use when editing or suggesting changes to zsh startup files in this dotfiles repo -- .shellrc, .aliases, .zshenv, .zshrc, .zprofile, .zlogin, or anything under files/--ZDOTDIR--/ or files/--XDG_CONFIG_HOME--/zsh/. Covers the mandatory startup-impact verification, startup performance, no-subshell-fork rules, zsh/stat module, Homebrew shellenv caching, antidote plugin loading, compinit caching, and zsh-defer deferral patterns.
---

# Zsh Startup Performance Instructions

> Part of the [tool-agnostic instruction set](../instructions.md) for this repository.

Apply these rules when editing `.zshenv`, `.zshrc`, `.zprofile`, `.zlogin`, or any file
sourced during zsh startup.

Syntax choices follow the decision-making priority defined in
[`instructions.md`](../instructions.md) (startup speed + maintainability first; POSIX and
zsh built-ins where they do not conflict with those). When a startup-path
optimisation uses zsh-specific syntax, add a comment explaining why.

## Scope

**This file applies to**: Zsh startup files and performance-critical shell initialization, including:
- `.zshenv` - Always sourced first (minimal, env vars only)
- `.shellrc` (`files/--HOME--/.shellrc`) and `.aliases` (`${ZDOTDIR}/.aliases`) - sourced on every shell start
- `.zshrc` - Interactive shell initialization (heavy lifting)
- `.zprofile` - Login shell initialization (not used in this repository)
- `.zlogin` - Post-initialization tasks (compilation, cache generation)
- Autoload functions in `${XDG_CONFIG_HOME}/zsh/`
- Cache generation scripts (Homebrew shellenv, Starship init, mise activate)
- Plugin management (Antidote bundle, compinit)

**Related files**:
- [`shell-scripting.md`](./shell-scripting.md) - General shell patterns and utilities
- [`logging-conventions.md`](./logging-conventions.md) - DEBUG and profiling output
- [`path-constants.md`](./path-constants.md) - Environment variables set in `.zshenv`

**Does NOT apply to**: Scripts that run after shell startup completes, non-interactive shell scripts, or Ruby scripts (which have their own performance considerations).

## Startup File Load Order

```
.zshenv   → always, first (keep minimal -- env vars only)
.zprofile → login shells (not used here)
.zshrc    → interactive shells (heavy lifting)
.zlogin   → after .zshrc, for post-init work (compilation, etc.)
```

## No Subshell Forks in Startup Code

Every `$(...)` command substitution in startup code forks a new process.
Avoid them in the hot path:

```zsh
# BAD -- forks a subshell
ARCH=$(uname -m)

# Good -- use cached value from .shellrc
# .shellrc caches ARCH to avoid fork on every source (see architecture cache section)
# Direct MACHTYPE usage is unsafe: reports 'x86_64' on Apple Silicon vanilla macOS (zsh bug)
if is_arm; then
  # arm-specific logic
fi

# BAD
CURRENT_USER=$(whoami)

# Good
CURRENT_USER="${USER}"
```

## zsh/stat Module for Zero-Fork File Operations

The `zsh/stat` module provides built-in access to file metadata without forking external commands.
Use it for mtime checks, size queries, and permission checks in startup code.

```zsh
# BAD -- forks stat command on every shell start
config_mtime=$(stat -f %m "${config}" 2>/dev/null)
theme_mtime=$(stat -f %m "${theme}" 2>/dev/null)

# Good -- zsh/stat module, zero forks
zmodload -F zsh/stat b:zstat 2>/dev/null
local config_mtime theme_mtime
zstat -F "%s" +mtime -A config_mtime "${config}" 2>/dev/null
zstat -F "%s" +mtime -A theme_mtime "${theme}" 2>/dev/null
```

**Benefits:**
- **Zero subprocess overhead**: No fork/exec of `/usr/bin/stat`
- **Faster**: ~0.1ms vs ~1-2ms per stat call
- **Built-in**: Ships with zsh, no external dependencies

**Common patterns:**
```zsh
# Check file mtime (modification time)
zmodload -F zsh/stat b:zstat 2>/dev/null
local file_mtime
zstat -F "%s" +mtime -A file_mtime "${file}" 2>/dev/null

# Check file size
local file_size
zstat +size -A file_size "${file}" 2>/dev/null

# Multiple attributes at once
local -a file_stats
zstat -F "%s" +mtime +size -A file_stats "${file}" 2>/dev/null
# file_stats[1] = mtime, file_stats[2] = size
```

**When to use:**
- File mtime comparisons in cache validation
- Size checks before expensive operations
- Any file metadata access during startup

**When NOT to use:**
- One-time operations outside hot path (e.g., install scripts)
- When external `stat` is already cached/optimized
- Cross-platform scripts (zsh/stat is zsh-only)

## Function Existence Check

```zsh
# BAD -- forks a subshell
type is_shellrc_sourced > /dev/null 2>&1

# Good -- zsh built-in, no fork
(( $+functions[is_shellrc_sourced] ))
```

## Homebrew Shellenv Caching

`brew shellenv` is slow. Cache its output and source from cache:

```zsh
# Cache file: ${XDG_CONFIG_HOME}/zsh/homebrew-shellenv-cache.zsh
if is_file_older_than "${_brew_cache}" "${_brew_bin}"; then
  "${_brew_bin}" shellenv >| "${_brew_cache}"
fi
load_file_if_exists "${_brew_cache}"
```

## `source` vs `load_file_if_exists`

`load_file_if_exists` is defined in `.shellrc`. It is only usable **after**
`.shellrc` has been sourced. In `.zshrc`, `.zlogin`, and other zsh startup
files (which always run after `.shellrc` is available), always prefer
`load_file_if_exists` for optional files:

```zsh
# Good -- safe for files that may not exist yet (e.g., antidote bundle on first login)
load_file_if_exists "${ZDOTDIR}/.zsh_plugins.zsh"

# Use source only when the file is guaranteed to exist
source "${HOME}/.shellrc"
```

## Antidote Plugin Manager

Antidote replaces OMZ. Key rules:
- `ANTIDOTE_HOME` uses `~/Library/Caches/antidote` -- macOS-specific, comment near definition.
- The generated bundle file must exist in the home git repo for vanilla OS installs.
- Source the bundle with `load_file_if_exists "${ZDOTDIR}/.zsh_plugins.zsh"` -- it
  may not exist on first login (before antidote has been run).
- `ZSH` and `ZSH_CUSTOM` env vars from OMZ must be unset.
- Run `antidote bundle` in a clean subshell: `zsh --no-rcs -c "antidote bundle < ..."`.
  This prevents ANSI escape codes from the interactive shell leaking into `eval`.

## Path Variables

Export path arrays with `typeset +x` (not `export`):

```zsh
# BAD -- exporting an array causes issues
export fpath=( ... )

# Good -- mark as not exported
typeset +x fpath
fpath=( ... "${fpath[@]}" )
```

## ZWC Compilation in `.zlogin`

```zsh
# Recompile startup scripts if source is newer than .zwc
find_in_folder_and_recompile "${XDG_CACHE_HOME}"

# recompile_zsh_autoload_dir is kept separate from find_in_folder_and_recompile
# because autoload dirs have special semantics (lazy-loading functions).
# Do NOT replace it with find_in_folder_and_recompile.
recompile_zsh_autoload_dir "${ZDOTDIR}/functions"
```

## Antidote .zwc Compilation

antidote 2.1.1+ (released July 2026) fixed the `.zwc` bytecode crash (issue #270).
The source-detection check now matches both `file` and `filecode` eval contexts.

`antidote.zsh` can now be compiled to `.zwc` like any other zsh script. The
`find_in_folder_and_recompile "${ANTIDOTE_HOME}"` call in `.zlogin` handles it
automatically.

**Historical note**: antidote 2.1.0 and earlier used `[[ ":${ZSH_EVAL_CONTEXT}:" == *:file:* ]]`
to distinguish sourced-library mode from CLI mode. When loaded from `.zwc` bytecode,
zsh sets the eval context token to `filecode` (not `file`), causing the pattern
mismatch to trigger CLI mode which called `exit 1` and crashed every shell startup.
This was fixed in 2.1.1.

When `delete_caches` is run to remove `.zwc` files, do NOT chmod/chown them.
Just delete and let zsh regenerate on next startup.

`delete_caches` deletes `.zwc` files only under the roots `.zlogin`/`.zshrc` compile into (`$HOME` at
depth 1, `XDG_CONFIG_HOME`, `PERSONAL_BIN_DIR`, `PROJECTS_BASE_DIR`, `ANTIDOTE_HOME`, `XDG_CACHE_HOME`,
`HOMEBREW_PREFIX` without `-L`). The earlier `find $HOME -maxdepth 10` plus a symlink-following crawl of
the Homebrew prefix took 9-14s and grew with every repository cloned. It uses `-exec rm -f {} +`, never
`-delete`, next to `-prune`: `-delete` implies `-depth`, which silently disables `-prune`. Files whose
names match `*stamp*` or `*last-update*` under `XDG_CACHE_HOME` are not caches (they record that an
expensive job already ran, e.g. `dev-environment-setup-stamp`) and survive the wipe; new stamp files
must keep `stamp` or `last-update` in their name. On `FIRST_INSTALL` the `XDG_CACHE_HOME` wipe is
skipped (nothing stale exists), the `.zwc` deletion still runs.

## The Completion Dump And The Prompt Hooks

- **`_deferred_compinit` touches the dump after a full `compinit`.** A full `compinit -d` does not
  rewrite the dump when the number of completion files is unchanged, so its mtime stayed older than the
  `fpath` directory that made it look stale -- and every later shell repeated the full `compinit` plus
  `compaudit` (~8ms of `first_command_lag`). The `touch` is on the stale path only and deferred.
- **`mise`, `direnv` and `omz_termsupport_cwd` leave `precmd` after the first prompt**
  (`_deferred_trim_prompt_hooks`, queued after `_deferred_mise_activation`). Each cost real time before
  every prompt (zprof: `_mise_hook_precmd` 15-30ms, `_direnv_hook` ~10ms, `omz_termsupport_cwd` ~4ms)
  and all three are also `chpwd` hooks, so only the redundant per-prompt call is dropped
  (`zsh-bench`: `command_lag` ~60ms to ~27ms, startup unchanged). The starting directory is covered by
  the first precmd (direnv), mise's deferred startup call and one explicit cwd report. **Tradeoff**:
  editing `.envrc`/`.mise.toml` in place, or `direnv allow`, is no longer picked up at the next
  prompt -- `cd` away and back, or `direnv reload`. `ZSH_PROMPT_HOOKS_EVERY_PROMPT=1` restores the old
  behavior without editing the file.

## `is_shellrc_sourced` Sentinel

`.shellrc` defines `is_shellrc_sourced` as a sentinel. In `.zshrc` and other
zsh files, source `.shellrc` unconditionally -- the sentinel prevents double-loading:

```zsh
# Good
source "${HOME}/.shellrc"

# BAD -- guard is already inside .shellrc
[[ "$(type is_shellrc_sourced)" == *function* ]] || source "${HOME}/.shellrc"
```

## Plugin Option Variables

Plugin option variables (e.g. `ZSH_AUTOSUGGEST_STRATEGY`) **must be set before
the antidote bundle is sourced**. Plugins read these variables at load time; setting
them after `load_file_if_exists "${ZDOTDIR}/.zsh_plugins.zsh"` has no effect:

```zsh
# Good -- set before bundle
export ZSH_AUTOSUGGEST_STRATEGY=(history completion)
unset ZSH ZSH_CUSTOM   # clear stale OMZ values before antidote loads OMZ libs
load_file_if_exists "${ZDOTDIR}/.zsh_plugins.zsh"

# BAD -- too late, plugin already loaded
load_file_if_exists "${ZDOTDIR}/.zsh_plugins.zsh"
export ZSH_AUTOSUGGEST_STRATEGY=(history completion)
```

## `compinit` Caching

`compinit` must be called with `-C` (skip `compaudit` security scan) when the
dump file already exists, and without `-C` on the first run. Store the dump in
`${XDG_CACHE_HOME}` (not `~/.zcompdump`) to keep `${HOME}` clean.
Set `skip_global_compinit=1` in `.zshenv` to prevent `/etc/zshrc` from running
its own `compinit` before ours:

```zsh
# In .zshenv:
skip_global_compinit=1

# In .zshrc:
export ZSH_COMPDUMP="${XDG_CACHE_HOME}/zcompdump"
() {
  autoload -Uz compinit
  if is_file "${ZSH_COMPDUMP}"; then
    compinit -C -d "${ZSH_COMPDUMP}"   # fast path -- skip audit on subsequent starts
  else
    compinit -d "${ZSH_COMPDUMP}"      # first run -- run audit to catch permission issues
  fi
}
```

The anonymous function `()` scopes the `autoload` so it does not pollute the
global function table.

## Deferring Expensive Operations with zsh-defer

**Pattern**: Defer non-essential operations to the first idle ZLE event using `zsh-defer`.

zsh-defer schedules functions to run after the first prompt is rendered but before the user can type. This moves expensive work off the critical startup path without impacting user experience.

**Benefits:**
- **Faster first prompt**: 30-50% improvement by deferring heavy operations
- **No user-visible impact**: Deferred work completes before first keypress
- **Graceful degradation**: Falls back to synchronous load when zsh-defer unavailable

**Common candidates for deferral:**
- Large function/alias files (`.aliases` with 1000+ lines)
- Large completion files (git-extras: 482 lines, 16KB)
- Completion system initialization (`compinit` with fpath scanning)
- Background maintenance checks (daemon restart validation, update checks)
- Tool activation caching (mise/direnv when cache exists)

**Pattern: Named function + conditional defer**
```zsh
# Named function required (not anonymous ()) -- zsh-defer needs a function name
_check_updates() {
  # Expensive check logic here
  if [[ -f "${cache}" ]]; then
    # Fast path using cached data
    return
  fi
  # Slow path: check for updates, write cache
  unfunction _check_updates
}

# Defer if available, run synchronously otherwise (.zshrc's _defer_or_run helper does the
# '(($+functions[zsh-defer]))' check at call time -- do not repeat the if/else at call sites)
_defer_or_run _check_updates
```

**Presence checks belong inside the deferred body**: a file-scope `(($+commands[tool]))` gate
forces zsh to rebuild its command hash on the first-prompt path whenever PATH changed since
the last lookup (~3.6ms). Define the function unconditionally and test `$+commands[tool]`
inside it (`unfunction` self and return when the tool is absent).

**Pattern: Defer file loading**
```zsh
# .aliases contains 1000+ lines of function definitions
# Defer to after first prompt (saves ~15-20ms on startup)
_defer_or_run load_file_if_exists "${ZDOTDIR}/.aliases"
```

**Pattern: Defer completion initialization**
```zsh
_deferred_compinit() {
  unfunction compdef 2>/dev/null
  autoload -Uz compinit
  # ... compinit logic ...
  unfunction _deferred_compinit  # Clean up after running
}

_defer_or_run _deferred_compinit
```

**When to defer:**
- ✅ Large file sourcing (1000+ lines)
- ✅ Background checks with caching (5min+ TTL)
- ✅ Completion system setup (unless user needs tab-completion immediately)
- ✅ Plugin initialization that doesn't affect prompt rendering

**When NOT to defer:**
- ❌ Environment variables needed by other startup code
- ❌ PATH modifications (tools must be available immediately)
- ❌ Prompt configuration (starship init, etc.)
- ❌ Key bindings and ZLE widgets (user expects them immediately)
- ❌ Small operations (<1ms cost)

**Measurement:**
- **Before**: 70ms startup (30ms zsh-patina restart check in hot path)
- **After**: 40ms startup (30ms check deferred, runs after first prompt)
- **Result**: 43% improvement in time-to-first-prompt

**See also:**
- `.zshrc` lines 268-365 (zsh-patina restart check deferral)
- `.zshrc` lines 177-191 (git-extras completion deferral)
- `.zshrc` lines 446-459 (.aliases deferral)
- `.zshrc` lines 461-485 (git version cache deferral)
- `.zshrc` lines 486-541 (compinit deferral)
- `.zshrc` lines 671-703 (autoload function enumeration deferral)

## Debugging Startup

Two env vars are wired into every startup file:

```zsh
# Trace which config files load and in what order:
DEBUG=true zsh

# Profile startup time (run zprof after opening the shell):
ZSH_PROFILE=true zsh -i -c exit
zprof
```

Every startup file (`zshenv`, `zshrc`, `zlogin`, `.shellrc`, `.aliases`, etc.)
has guards for both vars at the top. Do not remove them.

## Performance Targets

**Startup time benchmarks** (after optimizations):

| Hardware | Target | Acceptable | Needs Work |
|----------|--------|------------|------------|
| Apple Silicon (M1+) | <80ms | <120ms | >150ms |
| Intel (2019+) | <100ms | <150ms | >200ms |

**Measure impact:**
```zsh
# Average of 10 runs
for i in {1..10}; do
  /usr/bin/time -p zsh -i -c exit 2>&1 | grep real
done | awk '{sum+=$2} END {print "Avg:", sum/10, "sec"}'
```

**Profile bottlenecks:**
```zsh
# Profile with zprof
ZSH_PROFILE=true zsh -i -c exit
zprof

# Analyze output for:
# - Functions with high call counts
# - Functions with high per-call time
# - Unexpected subprocess forks
```

**Common bottlenecks and fixes:**
- Antidote plugin loading (21ms) - already optimized with deferrals
- Syntax highlighting (2-3ms) - minimize patterns, use fast plugin
- Homebrew shellenv (15ms without cache) - cache based on binary mtime
- Starship prompt (1-2ms) - cache init script
- Starship prompt in a git repo (~35ms of the ~50ms per prompt is git): run it with
  `GIT_CONFIG_NOSYSTEM=1` scoped to the instant-prompt call and to the loaded `PROMPT` command
  (never exported -- real git needs the system `credential.helper`). Without it starship forks
  `git config -l --show-origin` on every run (~12ms). Keep `core.fsMonitor` off in the global git
  config (see `git-config.md`): with it on, starship cannot use gitoxide and forks `git status`.
  **Reftable repositories** (`extensions.refstorage=reftable`, git's default for new repositories and
  the format `git migrate-reftable` converts to) have the same effect: gitoxide cannot read them, so
  starship forks `git symbolic-ref`, `git for-each-ref` (`git_branch`) and `git status` (`git_status`)
  on every prompt, ~12ms more than a files-format repository (32ms vs 20ms measured). The branch is
  therefore not the `git_branch` module but the `[env_var.GIT_BRANCH]` segment fed by the
  `_prompt_git_branch` precmd hook in `.zshrc` (zsh builtins, one cached `git symbolic-ref` per change
  of `.git/reftable/tables.list`); only the `git status` fork remains. Switch back to `git_branch` once
  gitoxide reads reftable or starship stops forking for it (TODO in `starship.toml`).
  Measure prompt changes with `zsh-bench` (`bench_zsh`), which scrubs `GIT_*` from the
  environment, so test config changes in files, not with env overrides.
- Mise activation (1-2ms) - cache activation script

## Startup-Impact Verification (Mandatory)

**Whenever you suggest or make ANY change to `.shellrc`, `.aliases`, `.zshenv`, `.zshrc`,
`.zlogin`, `${ZDOTDIR}/lib/*.zsh`, an autoload function, or anything else sourced or run
during shell startup, you MUST verify -- before presenting the change as done -- that it
has no detrimental effect on shell startup time, and report the evidence.** "It looks
cheap" is not verification.

"Anything run during startup" is broader than the edited lines: a function you change or
call may itself be invoked while the file loads (e.g. `regenerate_repo_aliases` runs at
the end of `.aliases` loading, so a change to what it calls changes startup cost).
Removing a function or moving logic between files counts too -- it shifts cost between
the always-sourced `.shellrc`, the deferred `.aliases`, and first use.

### 1. Static review (every change)

- No new `$(...)` / backticks / external commands on the hot path (see
  [No Subshell Forks](#no-subshell-forks-in-startup-code)).
- **No Ruby spawn at startup unless guarded.** Starting Ruby costs ~100ms (measured: `ruby -e 1`
  ~100-130ms vs ~10ms for a whole shell start). If startup code must call into Ruby, gate it
  behind a pure-shell freshness check (e.g. `is_file_older_than <cache> <source>`) so Ruby only
  runs when there is real work. See `regenerate_repo_aliases` in `.aliases`.
- New top-level statements and `command_exists`/`is_directory` probes are cheap individually
  but add up -- prefer defining functions (parsed once, free until called) over executing
  work at load time.
- Prefer the deferred `.aliases` (loaded via `zsh-defer` after the first prompt) over
  `.shellrc` (always sourced, in the first-prompt path) for anything not needed during
  bootstrap -- see `shell-scripting.md` § `.shellrc` vs `.aliases` Split.

### 2. Measure (any change that adds work, or touches a load-time code path)

Compare **old vs new under identical conditions** -- a one-sided number proves nothing.

```zsh
# Old versions come from git, never from a stash or checkout (see Git State Management).
git show HEAD:files/--HOME--/.shellrc > /tmp/shellrc.old;
cp files/--HOME--/.shellrc /tmp/shellrc.new;
# Compile both: .zlogin compiles the live files to .zwc, so an uncompiled copy
# would unfairly include parse time that real shells do not pay.
zcompile /tmp/shellrc.old; zcompile /tmp/shellrc.new;

# Interleave old/new runs (>= 60 each) to cancel out machine-load drift:
zsh -c 'zmodload zsh/datetime; for w in old new old new; do t=0; for i in {1..60}; do s=$EPOCHREALTIME; zsh -fc "source /tmp/shellrc.$w" >/dev/null 2>&1; t=$((t+EPOCHREALTIME-s)); done; printf "%s: %.2f ms\n" $w $((t*1000/60)); done';
# Baseline for scale: bare 'zsh -f -c exit' (~11ms on Apple Silicon).
```

- For `.aliases` (deferred), time the `source` inside an **interactive** shell
  (`zsh -i -c '...'`) so cached state (`XDG_CACHE_HOME`, keg-only paths, Homebrew env)
  matches real use, and also remember it runs after the first prompt -- it does not add to
  first-prompt lag but still burns CPU and can delay the first command.
- **Pair versions consistently.** The old `.aliases` must be measured against the old
  `.shellrc`: if the running shell already has the new `.shellrc`, the old `.aliases` can fail
  on a function that no longer exists, return instantly, and look falsely fast.
- Remember stale bytecode: an edited file is newer than its `.zwc`, so zsh parses source
  until a login shell (or `delete_caches`) recompiles. Compare compiled to compiled.
- For the end-to-end number use the average-of-N and `zprof` recipes in
  [Performance Targets](#performance-targets); run them several times -- single runs on a
  busy machine vary by tens of ms.

### 3. Report

State in the response: what was measured, old vs new numbers, and the verdict. If there is a
regression, either fix it (cache, defer, or shell-side guard) or document the trade-off in a
comment, following the decision-making priority order (startup speed is #1).

## `zmodload` and `ZSH_VERSION`

In files that may be sourced from bash (e.g., `.shellrc` which is sourced from
`.envrc`), guard zsh-only modules:

```zsh
# Guard zsh-specific code
if [[ -n "${ZSH_VERSION:-}" ]]; then
  zmodload zsh/datetime
  # other zsh-only setup
fi
```

The `is_zsh` utility function can be used in place of the `-n "${ZSH_VERSION:-}"` check.

## `BASH_VERSION` in Antidote

`antidote.zsh` references `BASH_VERSION` which is unset under `set -u` in zsh.
Initialize it near the top of `.shellrc` before sourcing antidote:

```zsh
# Antidote's shell script checks BASH_VERSION; initialize to avoid
# "unbound variable" under set -u when sourcing in zsh.
BASH_VERSION="${BASH_VERSION:-}"
```
