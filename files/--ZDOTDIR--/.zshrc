#!/usr/bin/env zsh

# vim:filetype=zsh syntax=zsh tabstop=2 shiftwidth=2 softtabstop=2 expandtab autoindent fileencoding=utf-8

################################################################################
# This file is sourced only for interactive shells. It should contain commands
# to set up aliases, functions, options, key bindings, etc.
#
# file location: ${ZDOTDIR}/.zshrc
# load order: .zshenv [.shellrc], .zshrc [.shellrc, .aliases [.shellrc]], .zlogin
################################################################################

# Optimizing zsh:
# https://htr3n.github.io/2018/07/faster-zsh/
# https://blog.mattclemente.com/2020/06/26/oh-my-zsh-slow-to-load/

# execute 'DEBUG=true zsh' to debug the load order of the custom zsh configuration files
if [[ -n "${DEBUG:-}" ]]; then echo "loading ${0}"; fi

# for profiling zsh, see: https://unix.stackexchange.com/a/329719/27109
# execute 'ZSH_PROFILE=true zsh -i -c exit' and run 'zprof' to get the details
if [[ -n "${ZSH_PROFILE:-}" ]]; then zmodload zsh/zprof; fi

# Re-source guard is inside .shellrc itself -- safe to call unconditionally.
source "${HOME}/.shellrc"

# ──────────────────────────────────────────────────────────────────────────────
# starship-ftl: Instant prompt (draw before rest of .zshrc loads)
#
# Draws the prompt immediately before heavy loading (antidote bundle, completions,
# etc.), then swaps to the real prompt when ready. Provides instant visual feedback
# while the rest of zsh initialization continues in the background.
#
# Requirements:
#   - Interactive shell with ZLE on a terminal
#   - starship binary in PATH (brew shellenv sourced in .zshenv)
#   - antidote bundle must include mattmc3/starship-ftl (see .zsh_plugins.txt)
#
# The ftl-prompt.zsh file is sourced directly from antidote's cache because it
# must run BEFORE the bundle loads (chicken-and-egg). The bundle itself only
# adds starship-ftl to fpath for the theme lookup.
# ──────────────────────────────────────────────────────────────────────────────

if [[ -o interactive && -o zle && -t 1 ]] && (( $+commands[starship] )); then
  # Set cursor style before drawing prompt (applies immediately, before plugins load)
  # Note: blinking-bar requires iTerm Preferences -> Profiles -> Text -> "Blinking cursor" enabled
  zstyle ':ftl-prompt:' cursor blinking-bar

  # Source ftl-prompt function directly from antidote cache
  load_file_if_exists "${ANTIDOTE_HOME}/github.com/mattmc3/starship-ftl/ftl-prompt.zsh"

  # The instant prompt is the cheap '[profiles] ftl-prompt' of starship.toml (drawn with -P below):
  # the directory and character only, no git segments. Rendering the full prompt up front cost a
  # whole starship run (~45ms in a git repo) before anything could be drawn, which was ~75% of the
  # startup profile. The first real prompt then renders in full once the rest of .zshrc has loaded.
  # Do not reuse the instant prompt's string for it: it lacks the git segments.

  # Feeds starship's [env_var.GIT_SIZE] segment (replaces a custom module that forked sh +
  # git + awk on every prompt). Defined and called here, before the instant prompt is drawn,
  # so that prompt shows the repo size too; the precmd hook that keeps it current is
  # registered in the starship init block below. 'size-pack' only changes when a pack file is added or
  # removed, which always changes the mtime of '.git/objects/pack', so that mtime (read
  # with zsh/stat's zstat builtin -- no fork) is a complete cache key: git is re-run only
  # when it changes or the directory is a new repo. A '.git' file (worktree/submodule) has
  # no readable pack dir at that path, so it is simply recomputed each prompt.
  # Outside a repo the variable is unset, which hides the segment.
  #
  # The in-memory cache starts empty in every new shell, and the one git fork it saves is
  # 13-26ms of startup in a repo, so the answer is also kept in a small file per repository
  # (${XDG_CACHE_HOME}/git-size/<path with / as ->): the key line, then the size. A new shell
  # reads it with the 'read' builtin (no fork) and only re-runs git when the key differs. The file
  # is best effort: unreadable, partial (two shells writing at once) or missing means a miss,
  # and an empty size (git failed) is never written.
  zmodload -F zsh/stat b:zstat
  typeset -g _prompt_git_size_key='' _prompt_git_size_val=''
  _prompt_git_size() {
    local dir="${PWD}"
    until [[ -e "${dir}/.git" ]]; do
      if [[ "${dir}" == / ]]; then
        unset _STARSHIP_GIT_SIZE
        return 0
      fi
      dir="${dir:h}"
    done

    local key=''
    local -a mtime
    if zstat -A mtime +mtime "${dir}/.git/objects/pack" 2>/dev/null; then key="${dir}:${mtime[1]}"; fi

    if [[ -z "${key}" || "${key}" != "${_prompt_git_size_key}" ]]; then
      local cache_file="${XDG_CACHE_HOME}/git-size/${dir//\//-}" cached_key='' cached_val=''
      if [[ -n "${key}" && -r "${cache_file}" ]]; then
        { IFS= read -r cached_key; IFS= read -r cached_val; } <"${cache_file}" 2>/dev/null
      fi

      if [[ -n "${key}" && "${cached_key}" == "${key}" && -n "${cached_val}" ]]; then
        _prompt_git_size_val="${cached_val}"
      else
        local out
        out="$(command git -C "${dir}" count-objects -vH 2>/dev/null)"
        # 'size-pack: 2.63 MiB' -> '2.63 MiB'
        # Unquoted on purpose: inside double quotes (f) no longer splits into lines.
        _prompt_git_size_val=${${(M)${(f)out}:#size-pack:*}#size-pack: }
        if [[ -n "${key}" && -n "${_prompt_git_size_val}" ]]; then
          [[ -d "${cache_file:h}" ]] || command mkdir -p "${cache_file:h}" 2>/dev/null
          { print -r -- "${key}"$'\n'"${_prompt_git_size_val}" >| "${cache_file}"; } 2>/dev/null
        fi
      fi
      _prompt_git_size_key="${key}"
    fi
    typeset -gx _STARSHIP_GIT_SIZE="${_prompt_git_size_val}"
  }
  _prompt_git_size

  # Feeds starship's [env_var.GIT_BRANCH] segment, which replaces the git_branch module. In a
  # repository using the reftable ref format starship cannot read the refs itself (gitoxide has no
  # reftable support yet), so for git_branch it forks 'git symbolic-ref HEAD' and 'git for-each-ref'
  # on every prompt (~15ms; a files-format repo needs no fork at all). This does the same job with
  # zsh builtins: .git/HEAD is read with 'read' for a files-format repository ('ref: refs/heads/<name>').
  # A reftable repository keeps only the stub 'ref: refs/heads/.invalid' there, so the name comes from
  # one 'git symbolic-ref', cached until '.git/reftable/tables.list' changes. Every ref update rewrites
  # that file through a lock and a rename (new inode), so inode plus mtime is a complete cache key and
  # a checkout is picked up at the next prompt. Without a readable stack (a worktree or submodule
  # whose '.git' is a file) git is simply asked on every prompt. A detached HEAD shows 'HEAD', like
  # the module; names over 32 characters are cut to 32 plus an ellipsis, like truncation_length.
  # Outside a repository the variable is unset, which hides the segment.
  # Unlike _prompt_git_size this is not called before the instant prompt: that prompt (the
  # '[profiles] ftl-prompt' of starship.toml) has no branch, and in a reftable repository the first
  # call forks git (~10ms of first_prompt_lag); the precmd hook registered below covers the first prompt.
  typeset -g _prompt_git_branch_key='' _prompt_git_branch_val=''
  _prompt_git_branch() {
    local dir="${PWD}"
    until [[ -e "${dir}/.git" ]]; do
      if [[ "${dir}" == / ]]; then
        unset _STARSHIP_GIT_BRANCH
        return 0
      fi
      dir="${dir:h}"
    done

    local gitdir="${dir}/.git" head=''
    if [[ -f "${gitdir}" ]]; then
      # A worktree or submodule: '.git' is a file holding 'gitdir: <path>'.
      IFS= read -r head <"${gitdir}" 2>/dev/null
      gitdir="${head#gitdir: }"
      [[ "${gitdir}" == /* ]] || gitdir="${dir}/${gitdir}"
      head=''
    fi
    IFS= read -r head <"${gitdir}/HEAD" 2>/dev/null
    if [[ -z "${head}" ]]; then
      unset _STARSHIP_GIT_BRANCH
      return 0
    fi

    local branch=''
    if [[ "${head}" == 'ref: refs/heads/.invalid' ]]; then
      local key=''
      local -A stack
      if zstat -H stack -- "${gitdir}/reftable/tables.list" 2>/dev/null; then
        key="${gitdir}:${stack[inode]}:${stack[mtime]}"
      fi
      if [[ -n "${key}" && "${key}" == "${_prompt_git_branch_key}" ]]; then
        branch="${_prompt_git_branch_val}"
      else
        branch="$(command git -C "${dir}" symbolic-ref --quiet --short HEAD 2>/dev/null)"
        : "${branch:=HEAD}"
        _prompt_git_branch_key="${key}"
        _prompt_git_branch_val="${branch}"
      fi
    elif [[ "${head}" == 'ref: '* ]]; then
      branch="${${head#ref: }#refs/heads/}"
    else
      branch=HEAD
    fi
    if ((${#branch} > 32)); then branch="${branch[1,32]}"$'\u2026'; fi
    typeset -gx _STARSHIP_GIT_BRANCH="${branch}"
  }

  # Draw instant prompt (loads starship theme, captures output during startup)
  # Only call if ftl-prompt function was successfully loaded.
  #
  # GIT_CONFIG_NOSYSTEM=1 is set for this call (and, below, for starship's PROMPT command)
  # only -- never exported: starship's gitoxide forks 'git config -l --show-origin' on every
  # run just to locate the system gitconfig (~12ms per prompt), and the only system config
  # here is 'credential.helper=osxkeychain', which a prompt never needs but real git does.
  # A prefix assignment on a function call is restored when it returns, so nothing leaks.
  if (( $+functions[ftl-prompt] )); then
    GIT_CONFIG_NOSYSTEM=1 ftl-prompt -P starship

    # Transient prompt: a finished command line collapses to the short '[profiles] transient'
    # prompt of starship.toml, so scrollback reads as a list of commands. Loaded here and not
    # through the antidote bundle for the same reason as ftl-prompt above (the bundle only adds the
    # plugin directory to fpath, it sources nothing), and it must come after ftl-prompt so that
    # starship's precmd is registered first and the status it records is current when the short
    # prompt is rendered. Costs one starship run per prompt (see ftl-transient.zsh); turn it off
    # with 'ftl-transient off' or by removing these lines.
    # load_file_if_exists "${ANTIDOTE_HOME}/github.com/mattmc3/starship-ftl/ftl-transient.zsh"
    # (( $+functions[ftl-transient] )) && ftl-transient on
  fi
fi

# ──────────────────────────────────────────────────────────────────────────────
# Antidote -- static plugin bundle
#
# antidote is a zsh plugin manager distributed as a zsh script (not a binary).
# It is sourced from the brew-installed path to make the 'antidote' function
# available for 'antidote update' and 'antidote bundle' commands.
# ──────────────────────────────────────────────────────────────────────────────

# Define a lazy 'antidote' stub: antidote.zsh is sourced on first use only (for update/bundle).
# The static bundle (sourced below) does not need the function, and antidote.rb runs antidote
# in its own 'zsh -fc' process, so sourcing it on every shell start only costs ~2-5ms.
# load_file_if_exists is a no-op on a vanilla OS (before brew installs antidote).
# Tradeoff: antidote's own fpath/MANPATH additions (its completion and man page) only
# appear after the first 'antidote' invocation.
#
# Unset ${ZSH} and ${ZSH_CUSTOM} before the bundle is sourced so that the OMZ lib files loaded
# via antidote can self-initialise them to their actual locations in the antidote
# cache.
# Without this, stale values left over from a prior OMZ install (e.g.
# ${ZSH}=~/.oh-my-zsh, ${ZSH_CUSTOM}=~/.oh-my-zsh/custom) would be kept and OMZ
# internals would silently break.
unset ZSH ZSH_CUSTOM
antidote() {
  unfunction antidote
  load_file_if_exists "${ANTIDOTE_ZSH}"
  antidote "$@"
}

# Plugin option variables must be set before the bundle is sourced.
# Pre-set iterm2_hostname to zsh's native ${HOST} (set from uname -n at shell init -- no subprocess).
# The iterm2 shell integration checks [ -z "${iterm2_hostname:-}" ] and forks `hostname -f` if unset.
# ${HOST} equals `hostname -f` on macOS and avoids the ~4ms subprocess cost on every shell start.
iterm2_hostname="${HOST}"

# zsh-autosuggestions -- all options must be set before the antidote bundle is
# sourced; the plugin reads them at load time.
#
# USE_ASYNC: fetch suggestions in a background zpty process so ZLE never blocks
# while waiting for a history/completion lookup -- directly reduces first-keystroke
# and mid-typing latency.
#
# MANUAL_REBIND: skip the full ZLE widget rebind that autosuggestions performs on
# every precmd call. Without this, every prompt incurs ~10-20ms of widget
# re-registration. Widgets are bound once at plugin load and never touched again.
#
# BUFFER_MAX_SIZE: skip suggestion lookups when the command line exceeds this
# length. Avoids expensive history DB scans for long one-liners where a
# suggestion is rarely useful anyway.
#
# HISTORY_IGNORE: skip history entries longer than 100 chars. Reduces regex
# matching cost on large history files -- long entries (URLs, one-liners) are
# almost never the intended suggestion target.
#
# STRATEGY=(history): use only the history strategy. The 'completion' strategy
# spawns a zpty (pseudoterminal) on every suggestion request -- ~10-30ms overhead
# per lookup. History alone is faster and covers the vast majority of useful
# suggestions; completion suggestions are better served by pressing Tab explicitly.
export ZSH_AUTOSUGGEST_USE_ASYNC=1
export ZSH_AUTOSUGGEST_MANUAL_REBIND=1
export ZSH_AUTOSUGGEST_BUFFER_MAX_SIZE=20
export ZSH_AUTOSUGGEST_HISTORY_IGNORE="?(#c100,)"
export ZSH_AUTOSUGGEST_STRATEGY=(history)
# eza plugin: enable icons
zstyle ':omz:plugins:eza' 'icons' yes
# iterm2 plugin: disable built-in shell integration (we handle marks manually in starship.toml)
# Setting to 'no' prevents the plugin from loading iterm2_shell_integration.zsh, which would
# add its own precmd/preexec hooks that conflict with starship's prompt rendering.
# We still get the utility functions (iterm2_profile, iterm2_tab_color, etc.) from the plugin.
zstyle ':omz:plugins:iterm2' shell-integration no
# correction: activated by lib/correction.zsh when ENABLE_CORRECTION is set
export ENABLE_CORRECTION='true'

# Ensure XDG_CACHE_HOME exists before any cache writes below. When delete_caches removes ~/.cache,
# the subsequent cache-write redirections (>|) silently fail and leave caches empty -- breaking fpath
# updates and other lazy-loaded config that only runs through the cache file.
ensure_dir_exists "${XDG_CACHE_HOME}"

# Ensure zsh history directory exists before zsh tries to write to HISTFILE.
# HISTFILE is set in .shellrc to ${XDG_STATE_HOME}/zsh/history.
# ${HISTFILE:h} is zsh parameter expansion for parent directory (dirname equivalent).
ensure_dir_exists "${HISTFILE:h}"

# Load zrecompile for cache bytecode compilation (used after each cache regeneration below).
# Same tool as .zlogin uses for consistency.
# <https://github.com/zimfw/zimfw/blob/master/login_init.zsh>
autoload -Uz zrecompile

# Cache brew shellenv to avoid running the brew binary on every shell startup (it's slow due to Ruby startup).
# The cache is invalidated when the brew binary itself changes (i.e. after brew upgrades).
# The cache pre-evaluates path_helper so sourcing it is a pure-zsh operation (no subprocesses).
# Anonymous function scopes variables to avoid polluting global namespace; this is a pure zsh
# file (never bash-sourced), so () syntax is idiomatic and correct here.
() {
  local brew_bin="${HOMEBREW_PREFIX}/bin/brew"
  local brew_shellenv_cache="${XDG_CACHE_HOME}/brew-shellenv-cache.zsh"
  # is_executable checks the absolute path directly (not PATH lookup). Only attempt
  # caching when brew is actually installed -- the else branch below is the vanilla-OS
  # fallback for when it isn't (before fresh-install-of-osx.sh has run).
  if is_executable "${brew_bin}"; then
    # fpath assignment is sufficient -- zsh keeps fpath and FPATH in sync automatically.
    # Exporting FPATH leaks it into child processes and launchd user-session environment;
    # typeset +x at the bottom of this file strips the export flag after all sources.
    _generate_brew_shellenv_cache() {
      "${brew_bin}" shellenv 2>/dev/null
      echo "fpath=('${HOMEBREW_PREFIX}/share/zsh/site-functions' \"\${fpath[@]}\");"
    }
    cache_and_source_command_output "${brew_shellenv_cache}" _generate_brew_shellenv_cache "${brew_bin}"
    unfunction _generate_brew_shellenv_cache
  else
    # No brew - manually set up minimal Homebrew environment.
    # This handles the case where .zshrc runs before Homebrew is installed.
    # Ensures PATH has Homebrew directories even when they don't exist yet on disk.
    export PATH="${HOMEBREW_PREFIX}/bin:${HOMEBREW_PREFIX}/sbin:${PATH}"
    export MANPATH="${HOMEBREW_PREFIX}/share/man${MANPATH+:${MANPATH}}:"
    export INFOPATH="${HOMEBREW_PREFIX}/share/info:${INFOPATH:-}"
    fpath=("${HOMEBREW_PREFIX}/share/zsh/site-functions" "${fpath[@]}")
  fi
}

# Runs the given command after the first idle ZLE event via zsh-defer, or immediately when
# zsh-defer is not (yet) defined -- e.g. before the antidote bundle that provides it has
# loaded, or on a vanilla OS before antidote is installed. The check is made at call time,
# so a call placed before the bundle loads runs synchronously. The deferred command must be
# a function (or other command word) -- zsh-defer cannot defer a bare compound statement.
# Usage: _defer_or_run <command> [args...]
_defer_or_run() {
  if (($+functions[zsh-defer])); then
    # -mpr: skip zsh-defer's per-task precmd hooks (-m), 'zle reset-prompt' (-p) and 'zle -R' (-r).
    # By default all three run after EVERY task, and the reset-prompt re-renders the whole starship
    # prompt (~50ms, git forks included): with ~22 deferred tasks that was ~1.4s of idle-time work
    # that also blocks input. One default-options task at the very end of this file does them once.
    zsh-defer -mpr "$@"
  else
    "$@"
  fi
}

# Defer git-extras completion to after first prompt (large file - 482 lines, 16KB).
# git-extras commands (git-effort, git-summary, git-changelog, etc.) are rarely
# used immediately after shell start, so completion definitions can load after
# prompt renders without impacting user experience. Saves ~1.5-3ms from first prompt.
_deferred_git_extras_completion() {
  load_file_if_exists "${HOMEBREW_PREFIX}/opt/git-extras/share/git-extras/git-extras-completion.zsh"
  unfunction _deferred_git_extras_completion
}

_defer_or_run _deferred_git_extras_completion

# compinit is deferred to after the antidote bundle and .aliases load (see
# _deferred_compinit below). Deferring achieves two things:
#   1. Saves ~10ms from time-to-first-prompt (compinit runs after the first
#      ZLE idle event, before any keypress -- invisible to the user).
#   2. Fixes a fpath ordering bug: the antidote bundle adds zsh-completions/src
#      and plugin fpath entries AFTER this point. Running compinit here means
#      those entries are absent from both the staleness check and the dump,
#      so zsh-completions functions are never registered.
#
# Plugins loaded synchronously or via zsh-defer may call compdef before
# compinit defines the real one. The stub below captures those calls in
# _compdef_queue; _deferred_compinit replays them after compinit runs.
export ZSH_COMPDUMP="${XDG_CACHE_HOME}/zcompdump"
typeset -ga _compdef_queue=()
compdef() { _compdef_queue+=("$*"); }

# Pre-set git_version to skip the `git version` subprocess fork inside the OMZ git plugin.
# The git plugin parses git_version="${${(As: :)$(git version 2>/dev/null)}[3]}" at initialization
# and uses it for 4 conditional alias decisions (thresholds 2.8, 2.13, 2.30).
# Since git is always well above those thresholds on this machine, we cache the version
# string keyed on the git binary mtime -- the same mtime-invalidation pattern used for
# brew shellenv, mise activate, and starship init. Saves ~14ms on every shell startup.
# (($+commands[git])) is a single O(1) hash probe; command_exists does 4.
# .zshrc is zsh-only so the zsh arithmetic syntax is always safe here.
#
# Performance note: This check happens before the deferred .aliases load, so the
# git_version var is available immediately when the git plugin (loaded via antidote)
# initializes. If this were deferred, the plugin would fork `git version` before
# the cache becomes available.
# Regenerate antidote bundle if plugins.txt is newer than the generated bundle.
# Source .aliases to make the regeneration function available, then call it automatically.
# The re-source guard in .aliases makes this safe even if .aliases loads again later via zsh-defer.
if is_file "${ANTIDOTE_PLUGIN_ZSH}" && is_file "${ANTIDOTE_PLUGIN_TXT}"; then
  if is_file_older_than "${ANTIDOTE_PLUGIN_ZSH}" "${ANTIDOTE_PLUGIN_TXT}"; then
    load_file_if_exists "${ZDOTDIR}/.aliases"
    if (($+functions[update_antidote_and_regenerate_plugin_bundle])); then
      info "antidote: '$(yellow "${ANTIDOTE_PLUGIN_TXT}")' is newer than the bundle -- regenerating automatically."
      update_antidote_and_regenerate_plugin_bundle
    elif is_file "${ANTIDOTE_PLUGIN_TXT}"; then
      # Only warn if plugins.txt actually exists (not vanilla OS where both files are missing)
      warn "antidote: '$(yellow "${ANTIDOTE_PLUGIN_TXT}")' is newer than the bundle -- run '$(cyan 'update_antidote_and_regenerate_plugin_bundle')' manually to regenerate it."
    fi
  fi
elif ! is_first_install; then
  # Both files come from the home repo, which a first install has not cloned yet when the zsh
  # configs are first loaded, so their absence is expected there and not worth a warning.
  warn "antidote: either '$(yellow "${ANTIDOTE_PLUGIN_ZSH}")' or '$(yellow "${ANTIDOTE_PLUGIN_TXT}")' are not present - skipping regeneration"
fi

# Source the pre-generated antidote static bundle.
# On a vanilla OS (before brew installs antidote) this file is present because
# it is checked into the home repo. No antidote binary is needed during the
# shell startup.
#
# Some bundled plugins (e.g. OMZ eza) reference bare positional parameters like
# $3 without a default, which crashes under NOUNSET (set -u). The fresh-install
# script runs with `set -euo pipefail`, so NOUNSET is active when load_zsh_configs
# sources this file. Suspend NOUNSET for the duration of the bundle source only.
#
# CRITICAL: Do NOT wrap this in an anonymous function () { ... } -- functions
# defined inside the bundle (like zsh-defer) would be scoped to that function
# and destroyed when it returns. Use setopt/unsetopt directly at file scope.
#
# Save the current NOUNSET state, disable it for bundle loading (some plugins
# reference bare positionals like $3 without defaults), then restore it after.
if is_file "${ANTIDOTE_PLUGIN_ZSH}"; then
  local _nounset_was_set=0
  if [[ -o NOUNSET ]]; then _nounset_was_set=1; fi
  unsetopt NOUNSET
  load_file_if_exists "${ANTIDOTE_PLUGIN_ZSH}"
  if (( _nounset_was_set )); then setopt NOUNSET; fi
  unset _nounset_was_set
fi

# Activate zsh-patina for syntax highlighting (replaces fast-syntax-highlighting).
# zsh-patina is 62% faster for input lag (1.4ms vs 3.6ms) and uses a Rust daemon
# for sub-millisecond highlighting. It provides dynamic highlighting (invalid
# commands shown in red, existing files underlined) and uses high-quality Sublime
# Text syntax definitions via syntect.
#
# Installation: brew install zsh-patina (added to Brewfile)
# Configuration: ~/.config/zsh-patina/config.toml (optional)
# Theme: Uses default "patina" theme with balanced colors
#
# Activation must happen after antidote bundle loads (which sets up ZLE hooks).
# The guard ensures graceful degradation on vanilla OS before brew installs it.
#
# Performance optimisation -- cache `zsh-patina activate` output to avoid forking
# the binary on every shell start. Same pattern as mise/starship caches. The cache
# is keyed on the zsh-patina binary mtime and regenerated only when zsh-patina is
# updated (e.g. after `brew upgrade`).
if (($+commands[zsh-patina])); then
  # Anonymous function scopes cache-related locals; pure zsh file, () is idiomatic here.
  () {
    local patina_bin="${commands[zsh-patina]}"
    local patina_activate_cache="${XDG_CACHE_HOME}/zsh-patina-activate-cache.zsh"
    _generate_patina_activate_cache() { zsh-patina activate; }
    cache_and_source_command_output "${patina_activate_cache}" _generate_patina_activate_cache "${patina_bin}"
    unfunction _generate_patina_activate_cache
  }

  # Restart the daemon once per new shell startup. DEFERRED to first idle ZLE
  # event to avoid blocking shell startup. Named function required (not
  # anonymous ()) -- zsh-defer needs a function name.
  #
  # 'zsh-patina restart' is idempotent (it starts fresh if not already running,
  # otherwise restarts) -- see its --help output. This also picks up any
  # config.toml/theme edits, which the daemon caches at startup and never
  # re-reads on its own. software-updates-cron.rb runs the same command hourly
  # as a fallback for daemon deaths (OS sleep/wake, crash) that happen while no
  # NEW shell is opened to trigger this check.
  _check_patina_restart() {
    # Skip if not yet configured (first-time setup, not yet installed).
    if [[ ! -f "${XDG_CONFIG_HOME}/zsh-patina/config.toml" ]]; then return; fi

    # Backgrounded so shell startup (and this deferred idle callback) never blocks on it.
    (zsh-patina restart >/dev/null 2>&1 &)
    unfunction _check_patina_restart
  }

  # Defer the restart check to first idle ZLE event (non-blocking)
  _defer_or_run _check_patina_restart
fi

# Defer mise activation to after first prompt. mise sets up shims for version-managed
# tools (node, python, ruby, etc.) which are rarely needed immediately at prompt render.
# Deferring the entire activation (cache validation + sourcing) saves ~0.5-1ms from
# first prompt. The deferred work completes before any command can be typed, so all
# mise-managed tools are available before first keypress with zero user-visible impact.
#
# The OMZ mise plugin referenced ${ZSH_CACHE_DIR} (undefined without OMZ) so it has been
# removed from ${ANTIDOTE_PLUGIN_TXT} and replaced with this direct activation.
_deferred_mise_activation() {
  if (($+commands[mise])); then
    # Anonymous function scopes cache-related locals; pure zsh file, () is idiomatic here.
    () {
      local mise_bin="${commands[mise]}"
      local mise_activate_cache="${XDG_CACHE_HOME}/mise-activate-cache.zsh"
      # Generate the activation cache, but replace the bare '_mise_hook' call at the end
      # (which forks the mise binary once at startup to seed the environment) with a
      # deferred version via zsh-defer. zsh-defer fires after the first idle ZLE event --
      # before any command can be typed -- so tools are active before the first keypress
      # while saving ~25ms from time-to-first-prompt. Falls back to a synchronous call
      # when zsh-defer is not available (e.g. a vanilla OS before antidote is installed).
      # grep -v filters only the bare '_mise_hook' line; the function definition
      # (_mise_hook() { ... }) and indented references are multi-line/indented and do not match.
      _generate_mise_activate_cache() {
        mise activate zsh 2>/dev/null | /usr/bin/grep -v '^_mise_hook$'
        # -mpr, like _defer_or_run: this task must not re-run the precmd hooks or re-render the whole
        # starship prompt (zsh-defer's defaults), which would be one more reset-prompt (~50ms) after
        # everything else; it only has to export mise's environment.
        printf '%s\n' 'if (( $+functions[zsh-defer] )); then zsh-defer -mpr _mise_hook; else _mise_hook; fi'
      }
      cache_and_source_command_output "${mise_activate_cache}" _generate_mise_activate_cache "${mise_bin}"
      unfunction _generate_mise_activate_cache
    }
  fi
  unfunction _deferred_mise_activation
}

_defer_or_run _deferred_mise_activation

# Prompt hooks that only need to run when the directory changes (and once at startup), not before
# every prompt. Each costs real time per prompt, measured with zprof: _mise_hook_precmd ~15-30ms,
# _direnv_hook ~10ms, omz_termsupport_cwd ~4ms. All three already run for the starting directory
# (direnv in the first precmd, mise through its deferred startup call above, the iTerm/terminal cwd
# report explicitly below) and are also registered as chpwd hooks, so removing them from precmd
# only drops the redundant per-prompt call.
#
# Tradeoff to know about: editing .envrc / .mise.toml in place, or running 'direnv allow', is no
# longer picked up at the next prompt -- 'cd' away and back, or run 'direnv reload' / 'mise
# hook-env'. Set ZSH_PROMPT_HOOKS_EVERY_PROMPT=1 (e.g. in ~/.zshenv) to keep the old behavior
# without editing this file.
#
# Queued after _deferred_mise_activation (zsh-defer runs its queue in order), because mise's
# precmd hook only exists once that has sourced its cache, and after the bundle's deferred
# termsupport source, which registers omz_termsupport_cwd.
_deferred_trim_prompt_hooks() {
  if [[ -z "${ZSH_PROMPT_HOOKS_EVERY_PROMPT:-}" ]]; then
    precmd_functions=(${precmd_functions:#(_direnv_hook|_mise_hook_precmd|omz_termsupport_cwd)})
    # Report the starting directory once (precmd used to), then on every cd.
    if (($+functions[omz_termsupport_cwd])); then
      omz_termsupport_cwd
      if (( ! ${chpwd_functions[(I)omz_termsupport_cwd]} )); then
        chpwd_functions+=(omz_termsupport_cwd)
      fi
    fi
  fi
  unfunction _deferred_trim_prompt_hooks
}
_defer_or_run _deferred_trim_prompt_hooks

# Initialize starship prompt (must be after plugins so it wins the PROMPT setup).
#
# Performance optimisation -- cache `starship init zsh` output to avoid forking a
# subprocess on every shell start (~10-15ms saving).  The cache is keyed on the
# starship binary mtime and regenerated only when starship itself is updated
# (e.g. after `brew upgrade`).
#
# Uses regenerate_cache_if_stale (see that helper in .shellrc) rather than
# cache_and_source_command_output (used by the brew/zsh-patina/mise caches above):
# the final 'source' must stay at file scope because of the function-wrapping
# hazard documented immediately below -- any anonymous-function boundary around it
# risks losing 'setopt promptsubst', and this exact failure mode was already hit
# and fixed once (see NOTE).
#
# NOTE: Deferring the source of the cache (via zsh-defer or a precmd hook) was
# attempted but left PROMPT as a literal unexpanded string after the first
# command. Starship's init output registers precmd hooks and sets promptsubst --
# both require file-scope application to interact correctly with zsh's startup
# sequence. The cache is therefore sourced directly at the top level; the ~5ms
# cost of sourcing the pre-parsed .zwc bytecode is acceptable.
#
# CRITICAL: Do NOT wrap this in an anonymous function () { ... } -- the setopt
# promptsubst emitted by starship's init would be scoped to that function and
# destroyed when it returns, leaving PROMPT as a literal unexpanded string.
# Temporary variables are acceptable at file scope here; they will be unset after.
if (($+commands[starship])); then
  # '$commands[]' is an O(1) zsh hash lookup - no subprocess fork needed.
  _starship_bin="${commands[starship]}"
  _starship_init_cache="${XDG_CACHE_HOME}/starship-init-cache.zsh"
  _generate_starship_init_cache() {
    # Strip the eager PROMPT2="$(...)" line that starship emits (double-quoted, forks
    # the binary at source time, ~9-15ms). Replace it with a lazy single-quoted form
    # so the fork only happens when the continuation prompt is actually displayed.
    # PROMPT and RPROMPT are already lazy in starship's output; PROMPT2 is the only
    # outlier. The single-quoted form uses the same pattern as PROMPT/RPROMPT.
    starship init zsh 2>/dev/null | /usr/bin/grep -v '^PROMPT2='
    printf "PROMPT2='\$(%s prompt --continuation)'\n" "${_starship_bin}"
  }
  # Regenerate the cache only when the starship binary is newer than the cache file.
  regenerate_cache_if_stale "${_starship_init_cache}" _generate_starship_init_cache "${_starship_bin}"
  unfunction _generate_starship_init_cache
  # Source directly at the top level (not deferred) so that 'setopt promptsubst'
  # emitted by the cache takes effect globally and is not scoped to a function.
  load_file_if_exists "${_starship_init_cache}"
  unset _starship_bin _starship_init_cache
  # Same system-gitconfig skip as the instant prompt above, for every later prompt. Done on the
  # loaded string rather than in the cached init so an existing cache stays valid (the cache is
  # only regenerated when the starship binary changes). The loaded value starts with '$(' (the
  # quotes in the cache file are shell quoting and are gone once it is sourced); if starship
  # ever changes that shape the anchored pattern simply stops matching and the prompt is
  # unchanged. The right prompt (RPROMPT) has no git segments, so it needs nothing.
  PROMPT=${PROMPT/#\$\(/\$\(GIT_CONFIG_NOSYSTEM=1 }
  if (($+functions[_prompt_git_size])); then precmd_functions+=(_prompt_git_size); fi
  if (($+functions[_prompt_git_branch])); then precmd_functions+=(_prompt_git_branch); fi
fi

# setup paths in the beginning so that all other conditions work correctly
# (${DOTFILES_DIR}/scripts is already appended to PATH unconditionally by .shellrc.)
append_to_path_if_dir_exists "${PERSONAL_BIN_DIR}"
# append_to_path_if_dir_exists '/usr/local/bin'
append_to_path_if_dir_exists "${HOME}/.rd/bin"
append_to_path_if_dir_exists "${HOME}/.cargo/bin"
# zsh-bench: interactive shell benchmarking tool (measures prompt lag, input lag, etc.)
append_to_path_if_dir_exists "${PROJECTS_BASE_DIR}/oss/zsh-bench"

# Defer .aliases (963 lines of function/alias definitions -- no ZLE hooks or setopts)
# to after the first idle ZLE event. zsh-defer fires before any keypress, so all
# aliases are available before the user can type. The same reasoning applies here
# as for the deferred git plugin (431 lines), which was already the largest single
# startup win. Falls back to synchronous load when zsh-defer is not available
# (e.g. vanilla OS before antidote is installed).
# Caveat: autoload functions in ${XDG_CONFIG_HOME}/zsh/ call dispatch_or_fallback
# (defined in .aliases). In practice zsh-defer fires well before any keypress;
# the risk only exists for scripted terminals that send input before ZLE is idle.
_defer_or_run load_file_if_exists "${ZDOTDIR}/.aliases"

# Git version cache: placed AFTER .aliases loads so ${commands[git]} reflects final PATH
# (including Homebrew keg-only paths). Cache key must match the git binary OMZ actually uses.
# DEFERRED to first idle ZLE event since git version rarely changes (only on brew upgrade git).
# Named function required (not anonymous ()) -- zsh-defer needs a function name.
# The '$+commands[git]' presence check lives inside the deferred body: evaluated here at file
# scope it would force a rebuild of zsh's command hash (the PATH was just modified above) on
# the first-prompt path (~3.6ms).
_deferred_git_version_cache() {
  if (($+commands[git])); then
    local git_bin="${commands[git]}"
    local git_version_cache="${XDG_CACHE_HOME}/git-version-cache.zsh"
    if is_file_older_than "${git_version_cache}" "${git_bin}"; then
      # Optimization: Use git's --version flag instead of 'git version' subcommand.
      # Both produce identical output, but --version is a built-in flag handled
      # directly by the git binary (no subcommand dispatch overhead).
      local ver="${${(As: :)$(git --version 2>/dev/null)}[3]}"
      echo "git_version=\"${ver}\"" >|"${git_version_cache}" 2>/dev/null
      recompile_zsh_script "${git_version_cache}"
    fi
    load_file_if_exists "${git_version_cache}"
  fi
  unfunction _deferred_git_version_cache
}
_defer_or_run _deferred_git_version_cache

# Run compinit after all plugins and .aliases have loaded so the fpath staleness
# check sees the full fpath (including zsh-completions/src and plugin dirs added
# by the antidote bundle above). Removes the compdef stub, runs real compinit,
# then replays any compdef calls captured by the stub during plugin loading.
# Named function required (not anonymous ()) -- zsh-defer needs a function name.
# Unfunctioned at the end to avoid polluting the global function table.
_deferred_compinit() {
  # Remove stub; compinit will define the real compdef.
  unfunction compdef 2>/dev/null
  autoload -Uz compinit
  # Staleness check: dump missing OR any fpath dir newer than dump.
  # No early return on the stale path: the compdef replay, the autosuggestions rebind and the
  # unfunction below must run after either compinit variant.
  local dir
  local stale=0
  if ! is_file "${ZSH_COMPDUMP}"; then
    stale=1
  else
    for dir in "${fpath[@]}"; do
      if is_file_older_than "${ZSH_COMPDUMP}" "${dir}"; then
        stale=1
        break
      fi
    done
  fi
  if ((stale)); then
    compinit -d "${ZSH_COMPDUMP}"
    # A full compinit does NOT rewrite the dump when the number of completion files is unchanged,
    # so its mtime stays older than the touched fpath directory that made it look stale -- and
    # every later shell would repeat the full compinit plus compaudit (~8ms of first-command lag).
    # Refresh the mtime so the next start takes the fast 'compinit -C' path. Stale path only, and
    # deferred, so the fork is not on the first-prompt path.
    command touch "${ZSH_COMPDUMP}"
  else
    compinit -C -d "${ZSH_COMPDUMP}"
  fi
  # Replay compdef calls captured by the stub (e.g. from the deferred git plugin).
  # ${(z)call} splits the stored string back into words respecting shell quoting.
  local _call
  for _call in "${_compdef_queue[@]}"; do
    compdef ${(z)_call}
  done
  unset _compdef_queue
  # Re-bind zsh-autosuggestions after compinit redefines completion widgets.
  # compinit calls 'zle -C complete-word ...' (and similar) which replaces the
  # ZLE widget wrappers that autosuggestions installed during its first precmd.
  # With ZSH_AUTOSUGGEST_MANUAL_REBIND=1, autosuggestions never re-wraps on
  # subsequent precmds -- calling bind_widgets here restores the wrapping so
  # that the suggestion region_highlight runs after fast-syntax-highlighting
  # and ghost text appears in the correct dim colour, not FSH's syntax colour.
  if (($+functions[_zsh_autosuggest_bind_widgets])); then
    _zsh_autosuggest_bind_widgets
  fi
  unfunction _deferred_compinit
}
_defer_or_run _deferred_compinit

# erlang history in iex
# export ERL_AFLAGS="-kernel shell_history enabled -kernel shell_history_file_bytes 1024000"

# setopt always_to_end            # move cursor to end if word had one match
# setopt auto_menu                # automatically use menu completion
# setopt correct_all              # autocorrect commands
# setopt glob_dots                # no special treatment for file names with a leading dot
# setopt list_beep
# setopt no_auto_menu             # require an extra TAB press to open the completion menu
# setopt no_clobber               # Prevent overwriting existing files with '> filename', use '>| filename' (or >!) instead.

setopt append_history   # append history list to the history file
# Set HISTSIZE and SAVEHIST symmetrically. Without explicit values zsh uses its
# built-in defaults (HISTSIZE=50000, SAVEHIST=10000). The asymmetry silently
# truncates the in-memory list when replaying a large history file -- the extra
# entries are read from disk then immediately discarded. Matching values prevent
# this; 50000 covers several years of typical usage without noticeable memory cost.
export HISTSIZE=50000
export SAVEHIST=50000
setopt auto_cd          # cd into directory if the name is not an alias or function, but matches a directory
setopt auto_list        # automatically list choices on an ambiguous completion.
setopt auto_pushd       # make cd push the old directory onto the directory stack
setopt beep             # beep on error or on completion of long commands
setopt extended_glob    # Enable zsh's extended glob abilities.
setopt extended_history # save each command's beginning timestamp and the duration to the history file
setopt hist_allow_clobber
setopt hist_expire_dups_first # expire duplicates first
setopt hist_find_no_dups      # ignore duplicates when searching
setopt hist_ignore_all_dups   # do not put duplicated command into history list
setopt hist_ignore_dups       # do not store duplications
setopt hist_reduce_blanks     # remove unnecessary blanks
setopt hist_save_no_dups      # do not save duplicated command
# inc_append_history is intentionally omitted: share_history (below) implies it.
# Setting both is redundant and the zsh manual states share_history subsumes
# inc_append_history -- keep only the stronger option.
setopt list_ambiguous
setopt list_types             # if the file being listed is a directory, show a trailing slash
setopt local_options
setopt no_case_glob           # case-insensitive globbing
# null_glob is disabled: it causes commands that behave differently with zero
# arguments (ls, rm, grep) to silently receive no args instead of a clear
# "no matches found" error. Use the (N) per-glob qualifier where nullglob
# behaviour is genuinely needed (e.g. rm -f *.bak(N)).
# setopt null_glob
setopt pushd_ignore_dups # don’t push multiple copies of the same directory
setopt pushd_silent      # do not print the directory stack after pushd or popd
setopt share_history     # share history between different instances of the shell

# Note: 'autoload -Uz colors && colors' was removed -- none of the active plugins
# use ${fg}/${bg}/${color} from the colors function. Our own color vars (${BLUE}, ${RED}, etc.)
# are defined as $'\e[...' literals in .shellrc and don't depend on colors.

# colorize completion
# zstyle ':completion:*:*:kill:*:processes' list-colors "=(#b) #([0-9]#)*=$color[cyan]=$color[red]"
# zstyle ':completion:*' list-colors ${(s.:.)LS_COLORS}
# zstyle ':completion:*' select-prompt '%SScrolling active: current selection at %p%s'
# case insensitive path-completion -- 2-tier matcher list:
#   tier 1: case-insensitive exact match
#   tier 2: case-insensitive with left/right anchored prefix matching
# The original 4-tier list had tiers 2-4 all identical (l:|=* r:|=*), adding
# cost without benefit when neither tier 1 nor tier 2 matches. 2 distinct tiers
# cover all practical cases; extra tiers only fire when both fail (rare).
zstyle ':completion:*' matcher-list \
  'm:{[:lower:][:upper:]}={[:upper:][:lower:]}' \
  'm:{[:lower:][:upper:]}={[:upper:][:lower:]} l:|=* r:|=*'
# partial completion suggestions
zstyle ':completion:*' list-suffixes
zstyle ':completion:*' expand prefix suffix
# prevent CVS and SVN from being completed
zstyle ':completion:*:(all-|)files' ignored-patterns '(|*/)CVS'
zstyle ':completion:*:cd:*' ignored-patterns '(*/)#CVS'
# ignore completion functions
zstyle ':completion:*:functions' ignored-patterns '_*'
# ignore what's already selected on line
zstyle ':completion:*:(rm|kill|diff):*' ignore-line yes
# hosts completion for some commands
# local knownhosts
# knownhosts=( ${${${${(f)"$(<${HOME}/.ssh/known_hosts)"}:#[0-9]*}%%\ *}%%,*} )
# zstyle ':completion:*:(ssh|scp|sftp):*' hosts $knownhosts
#
# compctl (old pre-compsys completion system) calls were removed:
#   compctl -k hosts ftp lftp ncftp ssh ...  -- $hosts array was never defined (see above);
#   compctl -K man_glob ... -- man           -- custom man_glob function
# These conflicted silently with the compsys (_ssh, _man) completers loaded via
# zsh-completions. compsys takes full ownership of all completions.
# fuzzy matching
zstyle ':completion:*' completer _complete _match _approximate
zstyle ':completion:*:match:*' original only
zstyle ':completion:*:approximate:*' max-errors 1 numeric
# Short-circuit the full matcher-list evaluation when Tab is pressed on a string
# that exactly matches one candidate -- avoids walking all tiers unnecessarily.
zstyle ':completion:*' accept-exact '(N)'
# completion cache
zstyle ':completion:*' use-cache on
zstyle ':completion:*' cache-path "${XDG_CACHE_HOME}/zsh"
# remove trailing slash in directory names, useful for ln
zstyle ':completion:*' squeeze-slashes true
# docker completion
zstyle ':completion:*:*:docker:*' option-stacking yes
zstyle ':completion:*:*:docker-*:*' option-stacking yes

autoload -Uz _git

# Option+arrow word navigation for Terminal.app. Terminal.app's "Use Option as Meta key" covers
# Option+B/F but arrow keys still send \033[1;9D/C -- map them explicitly to ZLE word motion.
# In iTerm2 the Natural Text Editing preset remaps these at the terminal level to \033b/\033f,
# so zsh never receives \033[1;9D/C from iTerm2 -- these bindings are safely inert there.
bindkey '\033[1;9D' backward-word
bindkey '\033[1;9C' forward-word

# predict-on (Ctrl+Xp) and incremental-complete-word (Ctrl+Xi) are disabled.
# predict-on: aggressively fills the command line from history on every keystroke
# when toggled on -- overlaps with zsh-autosuggestions which already does this
# non-destructively via ghost text with no toggle required.
# incremental-complete-word (Ctrl+Xi): narrows completions in real time as you type;
# superseded by fzf-based tab completion. Neither adds startup overhead, but
# predict-on adds per-keystroke cost whenever active.
# autoload -Uz incremental-complete-word predict-on
# zle -N incremental-complete-word
# zle -N predict-on
# zle -N predict-off
# bindkey '^Xi' incremental-complete-word
# bindkey '^Xp' predict-on
# bindkey '^X^P' predict-off

# Enable LSP Tools (used for clause-code)
# export ENABLE_LSP_TOOLS=1

# rspec and cucumber
# export CUCUMBER_COLORS="pending_param=magenta:failed_param=magenta:passed_param=magenta:skipped_param=magenta"
# export RSPEC="true"

# fzy
# load_file_if_exists "${HOME}/.fzy-key-bindings.zsh"

if is_directory "${XDG_CONFIG_HOME}/zsh"; then
  # register folder for custom zsh functions to be lazy-loaded
  append_to_fpath_if_dir_exists "${XDG_CONFIG_HOME}/zsh"

  # Dynamically autoload all files in the custom zsh functions directory.
  # Assumes the filename is the function name.
  # :t extracts the basename -- autoload expects the function name, not the full
  # path; passing the full path would define a function named e.g.
  # '~/.config/zsh/myfunc' which can never be invoked by short name.
  # Only extensionless regular files are registered -- .zwc bytecode files share the same
  # glob but are not function names, and subdirectories (e.g. 'lib') are not functions; autoloading them would create useless entries
  # named 'cc.zwc' etc. in the function table.
  # DEFERRED to first idle ZLE event since autoload functions aren't needed until
  # first command is typed. The autoload mechanism itself is lazy -- functions are
  # only loaded into memory when first invoked, so deferring the registration has
  # no impact on functionality while saving ~0.35ms from first prompt lag.
  # Named function required (not anonymous ()) -- zsh-defer needs a function name.
  _deferred_autoload_functions() {
    setopt localoptions NULL_GLOB
    local func_file
    for func_file in "${XDG_CONFIG_HOME}"/zsh/*; do
      # is_file skips directories (e.g. 'lib', which would otherwise be registered as a
      # function named 'lib' because a directory has no extension either).
      if is_file "${func_file}" && is_zero_string "${func_file:e}"; then
        autoload -Uz "${func_file:t}"
      fi
    done
    unfunction _deferred_autoload_functions
  }

  _defer_or_run _deferred_autoload_functions
fi

# Mole shell completion - deferred to avoid startup slowdown. Also cached (same
# pattern as brew/zsh-patina/mise above) to avoid forking the mole binary on every
# shell start; the cache is keyed on the mole binary mtime and regenerated only
# when mole is upgraded.
# As with _deferred_git_version_cache, the '$+commands[mole]' check lives in the deferred body.
_deferred_mole_completion() {
  if (($+commands[mole])); then
    local mole_bin="${commands[mole]}"
    local mole_completion_cache="${XDG_CACHE_HOME}/mole-completion-cache.zsh"
    _generate_mole_completion_cache() { mole completion zsh; }
    cache_and_source_command_output "${mole_completion_cache}" _generate_mole_completion_cache "${mole_bin}"
    unfunction _generate_mole_completion_cache
  fi
  unfunction _deferred_mole_completion
}
_defer_or_run _deferred_mole_completion

# remove empty components to avoid '::' ending up + resulting in './' being in ${PATH}, etc
path=("${path[@]:#}")
fpath=("${fpath[@]:#}")
# zsh does not auto-tie INFOPATH<->infopath (unlike PATH<->path); ensure the tie exists
# so that the array form is available. typeset -T is safe to call even if already tied.
typeset -gT INFOPATH infopath ':'
infopath=("${infopath[@]:#}")
manpath=("${manpath[@]:#}")

# Set up RUBYLIB paths (from .shellrc). Creates RUBYLIB<->rubylib tie if needed,
# deduplicates, and exports. Safe to call multiple times (idempotent).
setup_rubylib

# remove duplicates from some env vars
typeset -gU cdpath CPPFLAGS cppflags FPATH fpath infopath LDFLAGS ldflags MANPATH manpath PATH path PKG_CONFIG_PATH

# fpath/FPATH and cdpath/CDPATH must NOT be exported -- both are zsh-internal variables
# (autoload search path and cd search path respectively). Exporting them causes their
# contents to leak into child processes and persist in the macOS launchd user-session
# environment, where they are inherited by every new shell before any rc file runs.
# All other *path vars (PATH, MANPATH, INFOPATH, CPPFLAGS, LDFLAGS, PKG_CONFIG_PATH)
# are intentionally exported -- child processes need them. RUBYLIB is also exported
# and deduplicated by setup_rubylib above.
typeset +x FPATH fpath CDPATH cdpath

# for profiling zsh, see: https://unix.stackexchange.com/a/329719/27109
# execute 'ZSH_PROFILE=true zsh' and run 'zprof' to get the details
# Queued last, so it runs after every other deferred task (zsh-defer runs its queue in order), and
# with zsh-defer's default options on purpose: the precmd hooks (a deferred plugin's, e.g. the
# terminal title) and one 'zle reset-prompt' happen once here instead of after each task (see
# _defer_or_run, and the defer-options in scripts/utilities/antidote.rb for the antidote bundle).
if (($+functions[zsh-defer])); then zsh-defer :; fi

if [[ -n "${ZSH_PROFILE:-}" ]]; then zprof; fi

# iTerm2 shell integration: output marks C (command start) and D (command end).
# These complement marks A (prompt start) and B (prompt end).
# The complete set of 4 marks enables full iTerm2 features: command cycling, selection, etc.
# Only register hooks in iTerm2 sessions (check ITERM_SESSION_ID).
#
# NOTE: Hook registration stays in .zshrc (not moved to .shellrc) for three reasons:
#   1. Timing: Must register AFTER starship init (which happens late in .zshrc)
#   2. Scope: precmd_functions/preexec_functions are zsh-specific (.shellrc is bash-compatible)
#   3. Ordering: Our hooks must run before/after starship's hooks for correct mark placement
# The mark escape sequences are emitted inline (OSC 133: A = prompt start, C = command start,
# D;<exit-code> = command end).
#
# MARK PLACEMENT STRATEGY:
#   Mark A: output by starship at start of prompt (always fresh, even after ⌘K)
#   Mark B: output by starship at end of the prompt's segments
#   Newline: output in precmd BEFORE starship renders (for spacing)
#   Marks C/D: wrap command execution in preexec/precmd
#
# KNOWN LIMITATION - Post-⌘K Prompt:
#   The prompt visible immediately after ⌘K won't have marks until you run a command.
#   This is because ⌘K repositions the existing prompt (doesn't re-render it), and we
#   can't inject marks into an already-rendered prompt. Starship only outputs marks
#   when rendering a NEW prompt (which happens after a command completes).
#   Workaround: Run a no-op command like ':' or 'true' after ⌘K to get a marked prompt.
if [[ -n "${ITERM_SESSION_ID:-}" ]]; then
  # precmd that runs BEFORE starship: outputs just the newline
  # Mark A is now embedded in starship format (always present, even after ⌘K).
  # Must be prepended (not appended) to run before prompt_starship_precmd.
  _iterm2_precmd_before() {
    printf '\n'
  }

  # precmd that runs AFTER command completes: outputs mark D
  _iterm2_precmd_after() {
    printf '\033]133;D;%s\007' "$?"
  }

  # preexec runs RIGHT BEFORE a command executes (after user presses Enter).
  # Output mark C to tell iTerm2 "command execution starting now".
  _iterm2_preexec() {
    printf '\033]133;C\007'
  }

  # Register hooks: prepend _before to run before starship, append _after to run after
  # Ensure arrays exist before modifying (guards against 'parameter not set' under set -u)
  precmd_functions=(_iterm2_precmd_before "${precmd_functions[@]:-}")
  precmd_functions+=(_iterm2_precmd_after)
  preexec_functions+=(_iterm2_preexec)

  # Output mark A manually for the initial prompt that's already visible.
  # This ensures the very first prompt (which appeared during .zshrc loading) has marks,
  # allowing ⌘↑ to wrap around to it. Without this, ⌘↑ stops at the first command.
  # Note: This doesn't trigger a new prompt render, it just injects mark A into the
  # current prompt that's already on screen. The next prompt render (after first command)
  # will have marks via the starship env_var segments.
  printf '\033]133;A\007'
fi

# Reset script depth counter for every new shell session.
# Scripts increment this counter when they run; if a script exits with an error before
# the EXIT trap fires, the counter can get stuck at 1+, causing subsequent scripts
# to suppress their banners (they think they're nested when they're not).
# Unsetting here ensures every new shell starts with a clean slate (defaults to 0).
unset _DOTFILES_SCRIPT_DEPTH
