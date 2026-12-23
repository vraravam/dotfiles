As documented in the README's [adoption guide](README.md#-getting-started) and [Adoption.md](Adoption.md), this repo and its scripts are aimed at developers/techies. If you are stuck or need help in any fashion, you can reach out to the [owner of the parent repo](https://github.com/vraravam) from where this was forked.

For those who follow this repo, here's the changelog for ease of adoption:

---

### 4.0.35

* Set and use `transfer.connectivityCheck = auto` in git config.

---

### 4.0.34

* Added a new alias to print all colors
* Cleaned up leftover executables in `/usr/local/bin` when installing `keybase`
* Renamed `edit` to `e` and `edit-gist` to `e-dot` for lesser typing
* Removed `stash.untracked = true` from git config since this isn't working.

#### Adopting these changes

* Quit and restart your Terminal app for the ZSH autocorrect changes to take effect

---

### 4.0.33

#### Faster zsh startup and prompt (cheap instant prompt, far fewer idle-time prompt redraws, hook-fed git branch), a leaner `starship.toml`, and stronger ssh crypto defaults

* *[files/--XDG_CONFIG_HOME--/starship.toml, files/--ZDOTDIR--/.zshrc]* The instant prompt is now the new `[profiles] ftl-prompt` (OS icon, directory, prompt character; same colors as the real prompt, no git segments), drawn with `ftl-prompt -P starship`. It used to render the full prompt up front, which was one whole starship run (~45ms in a git repo) and about 75% of the profiled startup. The `_ftl_prompt_expand` override and the `_ftl_first_ps1` / `_ftl_restore_ps1` reuse of the instant prompt for the first real prompt are removed, because the instant prompt no longer holds the git segments. `zsh-bench`: `first_prompt_lag` about 120ms to about 50ms; `first_command_lag`, `command_lag` and `exit_time` unchanged within noise. **Tradeoff:** in a git repo the instant prompt shows no git segments until the real prompt replaces it.
* *[files/--ZDOTDIR--/.zshrc, scripts/utilities/antidote.rb, spec/utilities/antidote_spec.rb]* `zsh-defer` runs every task with all its actions on by default (`12dmszpr`), which re-runs the precmd hooks (`m`) and does `zle reset-prompt` (`p`) and `zle -R` (`r`) after EACH task, so the ~22 deferred tasks re-rendered the whole starship prompt ~22 times (~50ms each) in the idle time after startup, blocking input meanwhile. All deferred work now uses `-mpr`: `_defer_or_run`, the antidote bundle (new `Antidote::BUNDLE_SCRIPT`, which sets `zstyle ':antidote:bundle:*' defer-options -mpr` before `antidote bundle`), and the deferred `_mise_hook` of the cached mise activation. One final `zsh-defer :` with the default options, queued last in `.zshrc`, runs the precmd hooks and one `reset-prompt` after everything has loaded. `zprof`: `reset-prompt` 22 calls (~1.1s) to 1, deferred queue ~1.4s to ~0.45s; `zsh-bench` does not capture this idle-time work, so its lag metrics are unchanged.
* *[files/--ZDOTDIR--/.zshrc, files/--XDG_CONFIG_HOME--/starship.toml, spec/zshrc_git_branch_spec.rb]* The `git_branch` module is replaced by the `[env_var.GIT_BRANCH]` segment, fed by the new `_prompt_git_branch` precmd hook. In a reftable repository (`extensions.refstorage=reftable`, git's default for new repositories, and what `git migrate-reftable` produces) gitoxide cannot read the refs, so starship forks `git` 3 times per prompt (`symbolic-ref` and `for-each-ref` for `git_branch`, `status` for `git_status`): 32.1ms against 19.9ms and 0 forks for the same repo in the files format. The hook reads `.git/HEAD` with zsh builtins (following a `.git` file to its gitdir for worktrees and submodules); for the reftable stub it runs one `git symbolic-ref`, cached until the inode or mtime of `.git/reftable/tables.list` changes (every ref update rewrites that file). A detached HEAD shows `HEAD`, names over 32 characters are cut to 32 plus an ellipsis, and the segment is hidden outside a repository, all like the module. It is not called before the instant prompt, where a first fork would only delay the first prompt. Forks per prompt 3 to 1 (the `git status` of `git_status` remains), about 5ms less per prompt; the rendered prompt is byte-identical in 10 scenarios (both formats, detached, long name, unborn branch, worktree). `starship.toml` carries a TODO to switch back to `git_branch` once gitoxide reads reftable or starship stops forking for it. New `spec/zshrc_git_branch_spec.rb` (13 examples).
* *[files/--XDG_CONFIG_HOME--/starship.toml, files/--ZDOTDIR--/.zshrc]* Removed the `ITERM2_MARK_A` / `ITERM2_MARK_B` `env_var` segments from `format` and their `[env_var.*]` modules, along with the `_STARSHIP_ITERM2_MARK_*` exports and the mark handling in `.zshrc`, with starship `1.28.0`.
* *[files/--XDG_CONFIG_HOME--/starship.toml]* Dead and redundant config removed; the rendered prompt is byte-identical (checked for exit statuses 0, 1, 127 and 130, the right prompt with jobs and a long duration, an SSH session, vi mode, and inside and outside a repo). Gone: `[mise]`, `[direnv]`, the 14 `disabled = true` module blocks (`aws` to `package`) and `[env_var.DIRENV_DIR]`, none of which are in `format` and so were never rendered; `[character]` (all three symbols were the defaults); settings equal to the defaults or unused because `format` hardcodes the colors (`use_12hr`, `show_milliseconds`, the `jobs` thresholds, `home_symbol`, `style` and `symbol` on the git modules, the redundant `status` symbols and `map_symbol`, `ssh_only`, `show_always`, and the unused `style_user` / `style_root`); and the unused palette entries. Added TODOs for starship PR 7751 (built-in repo size, next to the existing note on `GIT_SIZE`) and PR 7935 (native zsh transient prompts), and rewrote the stale transient-prompt comment.
* *[.ai/domains/zsh-startup.md]* Documented that reftable repositories make starship fork `git` (and why the branch is a hook-fed segment), correcting the "zero forks" claim.
* *[files/--HOME--/.ssh/global_config]* `Host *`: set `Ciphers aes256-gcm@openssh.com,aes256-ctr`, `KexAlgorithms` (hybrid `mlkem768x25519-sha256` and `sntrup761x25519-sha512` first, then `ecdh-sha2-nistp521` and `-nistp384`) and `MACs hmac-sha2-512-etm@openssh.com,hmac-sha2-512`. `HostKeyAlgorithms` and `PubkeyAcceptedAlgorithms` with the hybrid post-quantum algorithms are left commented out, because GitHub does not support them yet and pushes fail.

#### Adopting these changes

* Regenerate the antidote bundle so it carries the `-mpr` defer options: `update_antidote_and_regenerate_plugin_bundle;` (`plugins.txt` did not change, so it is not regenerated automatically).
* Remove the cached mise activation once so it is rebuilt with the deferred `-mpr` call: `rm -f "${XDG_CACHE_HOME}"/mise-activate-cache.zsh "${XDG_CACHE_HOME}"/mise-activate-cache.zsh.zwc;`.
* Quit and restart the Terminal/iTerm application to pick up the `.zshrc` and `starship.toml` changes (the starship-ftl cache rebuilds itself when `starship.toml` changes).
* Make sure starship is `1.28.0` or newer (`brew upgrade starship;`).
* The new ssh algorithm lists apply to the next connection. A server that only offers other ciphers, key exchanges or MACs will refuse it; override them in a `Host` block for that server.
* No re-run of `install-dotfiles.rb` or `fresh-install-of-osx.sh` is needed: no file was added to or removed from `files/`, and the fresh-install logic is untouched.

---

### 4.0.32

#### Introduce `ketodisk` to reclaim disk space (APFS clones and compression) from the software-updates cron

* *[scripts/utilities/ketodisk.rb]* New `Ketodisk` utility module, modelled on `antidote.rb`. `Ketodisk.optimize_folders(folders:, report_dir:)` runs the read-only `ketodisk scan <dir>` and then `ketodisk apply --yes --report <file> <dir>` for each folder (`--yes` because there is no TTY under cron). Folders that do not exist are skipped, a missing `ketodisk` binary is skipped quietly, and a failed scan or apply is recorded as a warning (a failed scan skips that folder's apply) without stopping the remaining folders. `default_folders` is `PROJECTS_BASE_DIR`, `~/personal`, `~/Documents` and `~/Desktop`; media folders and `~/Library`, `~/Applications` and `~/Downloads` are deliberately left out (already-compressed media, live databases, running app bundles and transient files).
* *[scripts/utilities/ketodisk.rb]* `ketodisk apply --report` refuses to overwrite an existing file and one file cannot hold several folders' reports, so each folder gets its own audit report, `~/Downloads/ketodisk-audit-<folder>.json` (via `Ketodisk.report_path`), and the previous run's report is removed right before the new one is written (kept in dry-run mode).
* *[scripts/software-updates-cron.rb]* New `ketodisk` step (after the antidote step; the step counter goes from 20 to 21) that runs `Ketodisk.optimize_folders` at most once every 24 hours, using the `ketodisk-last-run` marker in `XDG_CACHE_HOME`, because `apply` rewrites files in place and changes their inode/ctime, which makes backup tools re-index them.
* *[files/--HOME--/Brewfile]* Install `subwaycookiecrunch/ketodisk` (trusted).
* *[spec/utilities/ketodisk_spec.rb, spec/software_updates_cron_spec.rb]* New spec for the module (scan-then-apply order, per-folder reports, previous-report removal, skip and failure paths, dry-run, missing binary); the cron spec now expects 21 steps.

#### Adopting these changes

* No manual step is required: the next `software-updates-cron.rb` run installs `ketodisk` and, once `ketodisk` is installed, optimizes the folders above. `ketodisk apply` rewrites files in place (there is no documented undo), so keep live databases and running VM images out of those folders, or edit `Ketodisk.default_folders` before the first run.

---

### 4.0.31

#### Make `template-repository-cloner.rb` a standalone script, fix its bugs, document it and add specs

* *[scripts/template-repository-cloner.rb]* Now depends only on the Ruby stdlib (`fileutils`, `find`) and nothing under `scripts/utilities/`, so it can be copied to a machine without the dotfiles checkout. Output goes through a small nested `Log` module (plain `[INFO]`/`[SUCCESS]`/`[ERROR]`/`[DEBUG]` lines) instead of a global `Logging` module. Follows the dual-mode pattern: `TemplateRepositoryCloner.run(template_url:, project_name:, package_name:, skip_git_init:, base_dir:)` returns a boolean, `parse_args` turns `ARGV` into those keywords, and the CLI block exits `0`/`1`.
* *[scripts/template-repository-cloner.rb]* `String` extensions (`blank?`, `titleize`, `dot_to_hyphen`, `dot_to_folder`, `to_class_name`, `safe_gsub`) and `File.update_if_content_changed` are kept; `dot_to_folder`, `to_class_name` and the `safe_gsub` pattern are memoized per input. Template-derived values (`SOURCE_FOLDER_NAME`, `SOURCE_APPLICATION_FILE_NAME`, `GIT_DIR_NAME`, `GIT_CLONE_ARGS`, etc.) are constants, and `DEBUG` is read once.
* *[scripts/template-repository-cloner.rb]* Bug fixes: git is invoked in array form (no shell, so a URL or folder name cannot inject shell syntax); the `.git`/`node_modules` exclusion now matches whole path segments (it used to skip `.gitlab-ci.yml` and `.github/`); the kebab/dot patterns use `\A`/`\z` and an escaped dot; a template without the application class file no longer crashes; non-UTF-8 files are skipped; empty-directory pruning stops at the repo root; replacement text is taken literally. The commented-out per-file-type block was removed, and the header and method docs were corrected (argument order, project name is used only for the folder name).
* *[spec/template_repository_cloner_spec.rb]* New spec covering the standalone guarantee, the `String`/`File` extensions, argument parsing and validation, and end-to-end runs against a local git template (folder moves, class rename, content rewrite, exclusions, git-init branches, failure paths).
* *[Extras.md]* New `template-repository-cloner.rb` section (and table-of-contents entry).

#### Adopting these changes

* No user action required - the script is not wired into any other script. Run it directly: `template-repository-cloner.rb <template-repository-url> <target-project-name> <target-package-name> [--skip-git-init];`

---

### 4.0.30

#### Add a `pre_commit_me` and `test_me` per-project helpers, always install `git-remote-gpg-encrypt`, and point git at an SSH allowed-signers file

* *[files/--ZDOTDIR--/.aliases]* New `pre_commit_me` and `test_me`, alongside `launch_me`, `debug_me` and `build_me`: they run the executable `pre-commit-<current-directory-name>.sh` and `test-<current-directory-name>.sh` found in `PATH` (typically in `${PERSONAL_BIN_DIR}`), and warn and return 1 when the respective target script is not found.
* *[files/--HOME--/Brewfile]* The `vraravam/tap/git-remote-gpg-encrypt` formula is now installed unconditionally: the `if encrypted_backup_enabled` guard around it is commented out (the `encrypted_backup_enabled` variable is still computed above it).
* *[files/--XDG_CONFIG_HOME--/git/config]* New `[gpg "ssh"]` section setting `allowedSignersFile = ~/.ssh/allowed_signers`, the file git reads to verify SSH-signed commits and tags.

#### Adopting these changes

* Restart the Terminal/iTerm application to pick up `pre_commit_me` and `test_me` (or, to avoid a restart, run: `unfunction is_aliases_sourced; DEBUG=true load_file_if_exists ${ZDOTDIR}/.aliases`). Add a `pre-commit-<directory-name>.sh` and/or `test-<directory-name>.sh` script to `${PERSONAL_BIN_DIR}` for each project that should use it.
* Run `brew bundle` to install `git-remote-gpg-encrypt` if you had not enabled the encrypted backup remotes.
* Create `~/.ssh/allowed_signers` (one `<email> <public key>` line per trusted signer); until it exists, `git log --show-signature` and `git verify-commit` cannot verify SSH signatures.

---

### 4.0.29

#### Ruby streaming and allocation cleanups across scripts

* *[all ruby scripts]* Changed collection pipelines from intermediate-array idioms (`map` + `compact`, `select` + `map`, `reject` + `first`, `each_with_object([])`) to single-pass `filter_map`, eliminating short-lived allocations during array filtering. Opened the utility modules that needed it with `require_relative 'utilities/enumerable_ext'` (polyfill for Ruby 2.6).
* *[scripts/utilities/core.rb]* `read_lines_utf8` now delegates to `each_line_utf8` (one encoded file-reading implementation); `each_line_utf8` can return a streaming `Enumerator` when called without a block.
* *[scripts/utilities/dev_environment.rb]* `_config_digest` now streams its entries straight into `Digest::MD5` (incremental update) instead of building and joining a large intermediate array.
* *[scripts/utilities/default_shell.rb]* `/etc/shells` membership check is now streamed with `Core.each_line_utf8(...).any?` instead of reading all lines into an array.
* *[scripts/utilities/macos.rb]* `running_processes` now backs membership testing with a `Set` (`O(1)` lookups instead of repeated `Array#include?`).
* *[scripts/utilities/background_job.rb]* `tail` now uses a bounded ring buffer instead of materialising every line before taking the last few.
* *[scripts/cleanup-browser-profiles.rb]* `_scan_profile` was split into a shared `_scan_profile_walk` that yields `(:sqlite, path)` / `(:delete, path)` events; SQLite files are vacuumed as they are discovered and only deletion paths are retained. `_read_pattern_file` also became a single-pass `filter_map`.
* *[scripts/utilities/git_processor.rb, scripts/utilities/git_commands.rb, scripts/utilities/git_hooks.rb, scripts/utilities/cron.rb, scripts/capture-prefs.rb, scripts/setup-login-item.rb, scripts/utilities/ollama.rb, scripts/utilities/profiles_repo.rb]* Converted `push_urls`, `parse_args`, hook filtering, old-backup cleanup, domain matching, login-item app-name / missing-name extraction, Ollama / profiles-repo scanning to `filter_map`/`find` for single-pass filtering.
* *[scripts/utilities/git_processor.rb]* `push_urls` no longer internally stores the collection before filtering.

#### Adopting these changes

* No user action required - this is a non-behavioural refactor and optimization pass across Ruby utilities. Existing cleanup and script entry points behave as before.

---

### 4.0.28

#### Optimize AI instruction docs (token budget), split performance topics, add layout spec, and disable encrypted backup env vars by default

* *[.ai/]* Trimmed and deduplicated instruction files (logging depth detail now single-sourced in `script-depth-tracking.md`); corrected `path-constants.md` `applyTo` metadata; renamed duplicate "Quick Reference" heading in `edit-checklist.md`; updated example constants in `ruby-infrastructure.md`.
* *[.ai/]* Split Ruby string-method performance guidance out of `ruby-performance-idioms.md` into `ruby-performance-string-ops.md` (with topic file index/agent routing updates).
* *[.ai/]* Condensed the shell common-mistakes appendix; added frontmatter `name`/`description` to `whitespace-rules.md` and `edit-checklist.md`.
* *[spec/ai_docs_spec.rb]* New spec that validates domain frontmatter, on-demand skill symlinks, and relative markdown links.
* *[AGENTS.md]* Routing table updated to reference the new performance topic file.
* *[files/--HOME--/Brewfile]* Added trial casks (`gridcraft`, `pdfcraft`, `wordcraft`).
* *[files/--HOME--/.shellrc]* Commented out `ENCRYPTED_HOME_REPO_URL` and `ENCRYPTED_PROFILES_REPO_URL`, disabling encrypted git backup remotes by default.

#### Adopting these changes

* No required action for the `.ai/`/spec changes; re-run `rspec spec/ai_docs_spec.rb` if you edited docs.
* `brew bundle` will install the new trial casks if desired.
* To re-enable encrypted backup remotes, uncomment both `ENCRYPTED_*_REPO_URL` lines in `~/.shellrc` (and configure `git-remote-gpg-encrypt`), then source `~/.shellrc` (or restart the terminal).

---

### 4.0.27

#### Rename secondary encrypted backup remote, enable it by default, add opt-in per-repo push-to-all-remotes, and drop the Ruby wrapper from `cc`

* *[Adoption.md, Extras.md, KeybaseMigration.md]* Updated documentation throughout to rename the secondary encrypted backup remote from `'origin2'` to `'backup'`. This provides a cleaner name that better reflects its role as the encrypted backup mechanism.
* *[TechnicalDeepDive.md, files/--HOME--/.shellrc]* The gpg-encrypted backup mechanism is now enabled by default via uncommented `ENCRYPTED_HOME_REPO_URL` and `ENCRYPTED_PROFILES_REPO_URL` environment variables. This gives adopters a dual-backup strategy (Keybase + encrypted) out of the box for enhanced disaster recovery.
* *[scripts/resurrect-repositories.rb, Extras.md, spec/resurrect_repositories_spec.rb]* New optional `push_to_all_remotes` key (boolean, default false) in the repositories YAML. When true, `origin` gets one push URL per remote (itself plus every `other_remotes` entry), so a bare `git push` updates all of them with no wrapper or extra arguments. Only push is affected: `git pull`/`git fetch` already read every remote via `fetch.all = true`. Leave it off for forks whose other remotes (e.g. `upstream`) are read-only, so a push still goes to `origin` only. Re-runs only rewrite the push URLs when they differ.
* *[scripts/utilities/generate_bootstrap_repositories_yaml.rb, spec/utilities/generate_bootstrap_repositories_yaml_spec.rb]* The generated entries for home and browser-profiles carry `push_to_all_remotes: true` whenever both Keybase and the encrypted backup are configured, so a bare `git push` updates both.
* *[scripts/utilities/git_processor.rb, spec/utilities/git_processor_spec.rb]* New `GitProcessor#push_urls` and `#set_push_urls`.
* *[scripts/recreate-repository.rb, scripts/utilities/git_recreate.rb, spec/utilities/git_recreate_spec.rb]* `_recreate` (used by force-squash) now restores `origin`'s push URLs; it previously rebuilt `.git` with only the remote URLs, which would have silently dropped the fan-out.
* *[Adoption.md, TechnicalDeepDive.md]* Documented the push URL setup for manual installs and the generated bootstrap entries.
* *[files/--ZDOTDIR--/.aliases, scripts/git-command.rb, scripts/utilities/git_commands.rb, spec/utilities/git_commands_spec.rb, .ai/domains/, Advanced.md, Extras.md, TechnicalDeepDive.md]* `cc` is now `alias cc='git cc'`. It used to go alias -> `git-command.rb` (Ruby start-up, about 100ms) -> `git cc` alias -> `scripts/git-cc`, although `git-cc` already does its own per-repo override dispatch. `GitCommands::COMMANDS` is now `push pull upreb`; `GitCommands.cc` stays for Ruby `cc-<basename>.rb` overrides (e.g. `cc-browser-profiles.rb`) to call back. The `.aliases` load time is unchanged and nothing new runs at startup.
* *[scripts/shared/git-common.sh, spec/git_scripts_spec.rb]* Fixed `dispatch_override` (used by `git cc` and `git upreb`): it looked for the override script relative to the repo directory, so it never found one in `PERSONAL_BIN_DIR`, and it called `section_header`/`cyan`, which only exist in `.shellrc` and fail under plain `sh`. It now resolves the script through `PATH` and prints a plain `==> Using override:` line to stdout, like the other `==>` lines in these scripts. New specs run `git cc` against a throwaway repo with and without an override.
* *[KeybaseMigration.md, Adoption.md, TechnicalDeepDive.md]* Removed the statements that the two remotes are "never fanned out" / "pushed explicitly and separately"; they now describe `push_to_all_remotes` and the optional `set-url --add --push` step.
* *[spec/]* Updated specs to reflect the new remote naming convention.

**Adopting these changes:**
- Machines that have already configured the encrypted backup with `'origin2'` will need to manually rename the remote or re-run `fresh-install-of-osx.sh` to use the new `'backup'` name.
- By enabling encrypted backups by default, new installs and deliberate re-runs of `fresh-install-of-osx.sh` will now set up both backup strategies unless explicitly disabled via the commented-out env vars.
- On a machine where home or browser-profiles already has both remotes, run once per repo (substituting the URLs of `git remote -v`): `git remote set-url --add --push origin <origin-url>; git remote set-url --add --push origin <backup-url>`. Afterwards a plain `git push` updates both.
- Add `push_to_all_remotes: true` to any other repositories YAML entry that should push everywhere; leave it out for forks.
- Reload the aliases in open shells (or restart Terminal/iTerm): `unalias cc; alias cc='git cc'`.
- Optional cleanup in `${PERSONAL_BIN_DIR}`: `upreb-homebrew-cask.rb` only calls the default `upreb`, so it can be deleted, as can the orphaned `*.sh.zwc` files that have no matching script.

---

### 4.0.26

#### Correct gem installation process for pre-commit in this repo

* *[.envrc]* Simplify gem installation process by using `bundle` command directly instead of a ruby wrapper for gems in `$DOTFILES_DIR`. Deleted `scripts/install-ruby26-gems.rb` due to this consolidation.
* *[scripts/cleanup-browser-profiles.rb]* Moved code into new `sqlite.rb` module and invoke the new implementation.

#### Simplify `dry-run` handling

* *[scripts/utilities/command_utils.rb]* New dry-run mode: inside `CommandUtils.with_dry_run(enabled) { ... }` the state-changing methods (`run_silent`, `run_interactive`, `capture_output`, `stream_command`) log `Would run: <command>` and report success without executing, so callers no longer need an "if dry_run then log else run" branch. Read-only calls (`query`, `check_status`) always run, so logic that depends on real state still sees it. `CommandUtils.dry_run?` exposes the mode; the previous mode is restored on exit (also on an exception or non-local return).
* *[scripts/utilities/keybase.rb, scripts/recreate-repository.rb]* `ensure_logged_in`, `delete_repo`, `create_repo` and `recreate_repo` lost their `dry_run:` parameter and branches: each step runs its own checks and the underlying command logs itself. `ensure_logged_in` now really reads the login status in a dry run. `RecreateRepository.run` wraps its work in `CommandUtils.with_dry_run(dry_run)` (`GitProcessor` keeps its own dry-run, which has a `read_only:` escape hatch for queries).
* *[scripts/utilities/cron.rb]* `with_cron_suspended` lost its `dry_run:` parameter and early-return branch. In dry-run mode every step still runs: `crontab -r` and the crontab install log through `CommandUtils`, and the backup write, delete, rename and pruning log "Would ..." instead of touching the real backup file. `crontab -l` in `recron` is now a read (`Open3`), so it runs for real. `suspend_cron`, `resume_cron` and `recron` no longer print their "Cron jobs suspended/resumed" and "Crontab set up" success messages in a dry run.

#### Misc & General cleanup

* Added an easy way to disable ZSH auto-correction - add each command as a separate line into `${HOME}/.zsh_nocorrect` and restart your terminal.
* *[scripts/utilities/command_utils.rb, scripts/utilities/core.rb, scripts/utilities/brew.rb, scripts/utilities/mise.rb, scripts/utilities/ollama.rb]* `stream_command(cmd, stdin_data:)` moved from `Core` to `CommandUtils` (it runs a process, which `Core`'s dependency-free contract excludes; the `English` require moved with it). Same semantics: live output, optional stdin, integer exit status. The callers and their specs are updated.

#### Adopting these changes

* Quit and restart your Terminal app for the ZSH autocorrect changes to take effect

---

### 4.0.25

#### Ollama utility module extraction

* *[scripts/utilities/ollama.rb]* Extracted local AI model operations from `software-updates-cron.rb`. Now provides `.list` (returns array of locally-pulled model names) and `.pull(model:, timeout:)` methods.
* *[utilities/ollama_spec.rb]* Added minimal specs for contract verification.

#### Added missing specs

* Increased code coverage for ruby scripts

#### Adopting these changes

* If you were manually invoking `ollama pull` commands in scripts, they'll now be handled automatically by `software-updates-cron.rb`.

---

### 4.0.24

#### More extensible script overrides

* *[files/--ZDOTDIR--/.aliases]* `build_me`, `debug_me` and `launch_me` now search for executable scripts/aliases/functions in `PATH` instead of only looking for shell scripts in `PERSONAL_BIN_DIR`.
* *[scripts/shared/git-common.sh, scripts/utilities/git_overrides.rb]* Git commands/wrappers (like `cc`) were not using the folder-specific overrides - a bug introduced at some point in the recent past. This has now been rectified. An example script for `PERSONAL_PROFILES_DIR` has been included into this repo called `cc-browser-profiles.rb` - running `cc` within the `PERSONAL_PROFILES_DIR` will pick this executable script instead of the "normal" `cc` functionaity in any other folders.

#### Adopting these changes

* Restart the Terminal/iTerm application to reload the zsh configuration (or, to avoid a restart, reload the function definitions in the current shell: `unfunction is_aliases_sourced; DEBUG=true load_file_if_exists $ZDOTDIR/.aliases;`).

---

### 4.0.23

:white_check_mark: Tested on a vanilla macOS machine

#### Make the fresh install much faster and safer to re-run (background Homebrew and defaults baseline, one preferences bracket, shallow first-install clones, batched `defaults`, ssh multiplexing); cheaper zsh prompt and completion handling

##### Fresh install: shell side

* *[scripts/fresh-install-of-osx.sh]* The Homebrew installer starts in the background right after the Xcode Command Line Tools step (`_start_early_brew_install`), so it overlaps the dotfiles clone and install-dotfiles instead of following them: the cache-busted, retrying download and `NONINTERACTIVE=1 /bin/bash install.sh` run in one disowned subshell (its own ERR/EXIT traps cleared, stdin from `/dev/null`) with output in `${TMPDIR:-/tmp}/dotfiles_brew_install.log`, and `_DOTFILES_BREW_INSTALL_PID` / `_DOTFILES_BREW_INSTALL_LOG` exported for the Ruby step. A re-run adopts a still-running installer; if the script fails the installer is deliberately left running (killing it half-way leaves a broken Homebrew) and the EXIT trap prints its pid and log. Opt out with `FRESH_INSTALL_NO_EARLY_BREW=1`.
* *[scripts/fresh-install-of-osx.sh]* `softwareupdate --list` (5.4s) no longer runs when `xcode-select -p` already succeeds. When the tools are missing it runs under a portable bounded wait (`_run_with_timeout`, 120s -- vanilla macOS has no `timeout`), parses the "Command Line Tools" label (`_parse_clt_label`) and installs only that (`sudo softwareupdate -i "<label>"`) instead of `-ia --force`, which installs every recommended update; it falls back to the old command with a warning if no label is found.
* *[scripts/fresh-install-of-osx.sh]* The crontab backup is never overwritten by an empty one (a run that crashed after `crontab -r` used to lose the only copy on the next start), and the EXIT trap restores a leftover non-empty backup when cron is empty (`_restore_leftover_cron_backup`).
* *[scripts/fresh-install-of-osx.sh, files/--HOME--/.shellrc]* The first dotfiles clone, which has no `git-with-retry` yet, now does 3 attempts with `-c http.lowSpeedLimit=1000 -c http.lowSpeedTime=30` (a stalled transfer aborts instead of hanging) and wipes the temp folder between attempts. The Jio DNS lookup runs concurrently with the `.shellrc` download (`_start_jio_dns_lookup` / `_finish_jio_dns_setup`; the download is moved into place only on success and retried once after a DNS change). The first-install `GIT_SSH_COMMAND` adds `ControlMaster=auto`, `ControlPersist=120` and a short `ControlPath` under `/tmp/.dotfiles-ssh-cm-<uid>/` (created mode 700, owner checked) -- each git operation otherwise pays a ~2.2s handshake and a fresh repo does 3-5.
* *[files/--HOME--/.shellrc]* `keybase://` clones are guarded by growth in the clone folder instead of a fixed 60s wall clock: measured with keybase 6.6.3 on a real repository, `.git/objects` grows steadily during the transfer (137MB at 4s, 1.04GB at 20s), contrary to the old comment, so a slow but steady clone was being killed on every attempt. The allowance is `KEYBASE_CLONE_INACTIVITY_SECS` (default 120s; 600s with 2 attempts on a `FIRST_INSTALL`), and a first install no longer runs completely unguarded (it still does while `git-with-retry` is not on `PATH` yet, or with `KEYBASE_CLONE_UNWRAPPED=1`). New `_wait_for_keybase_git_backend` retries a `git ls-remote` through the helper (every 5s, up to `KEYBASE_READY_ATTEMPTS`, default 12) before cloning, because the `Server: block does not exist` failure happens while the generic KBFS folder already lists; the existing `keybase fs ls` check stays as the cheap first gate. Neither is fatal. Every other clone (https, ssh) gets the same two knobs, transport-agnostic: `GIT_CLONE_INACTIVITY_SECS` (default 25) and `GIT_CLONE_ATTEMPTS` (default 5, or 3 for the inline fallback of the very first dotfiles clone), validated by `_git_clone_guard` (a bad value is warned about and ignored). `Extras.md` gains an "Environment variables" reference listing every variable with its default, effect and reader (previously documented only in `.ai/` files, script headers and this file).
* *[files/--HOME--/.shellrc]* With `FIRST_INSTALL` set, `_post_clone_maintenance` skips `git unshallow`, `maintain` and `siu` for every repository except `${DOTFILES_DIR}` (the reftable migration still runs; the reftable-race comment for the dotfiles repo is kept): a first install used to unshallow and backfill each of ~222 repos inline. Stale "unshallows in the background" comments corrected.
* *[files/--ZDOTDIR--/.aliases]* `delete_caches` no longer crawls: `find $HOME -maxdepth 10` (4-10s) and `find -L $HOMEBREW_PREFIX` (4.4s) are replaced by deleting `.zwc` files under the roots `.zlogin` compiles into (about 1.3s together, and no longer growing with the number of repos). It uses `-exec rm -f {} +` because `-delete` implies `-depth` and silently disables `-prune`. Files whose names match `*stamp*` or `*last-update*` under `XDG_CACHE_HOME` now survive the cache wipe -- it used to defeat the dev-environment, bat and gem stamps every run -- and the wipe is skipped on `FIRST_INSTALL`. It no longer removes stray `.zwc` files outside the known roots.
* *[files/--ZDOTDIR--/.aliases, scripts/setup-login-item.rb]* `implode` now leaves a machine close to a vanilla OS for testing the shell and Ruby parts of a first install without a second machine: it clears the crontab first (a fresh install then starts from its cron fallbacks, and an hourly job cannot fail against a wiped repo), unregisters the login items of every app this repo registers (new `setup-login-item.rb --remove-managed`: the active `-a` names of the Brewfile's `setup_login_items_script` lines plus `MacOS::LOGIN_ITEM_APPS`, using SMAppService on macOS 14-25 and System Events otherwise; apps that are not installed or have no login item are skipped), and deletes the stale `${TMPDIR}/crontab_backup*`. The reverse, `setup-login-item.rb --register-managed` (`SetupLoginItem.register_managed`, idempotent, skips apps that are not installed), is called by `BrewBundle.run` after the install: `brew bundle` only runs a cask's `postinstall` when it installs the cask, so a re-run of the fresh install after `implode` would otherwise never restore the login items of casks that are still installed. It deliberately leaves Homebrew and its packages, the Command Line Tools, the Keybase login, the login shell, `/etc/pam.d/sudo_local` and the log files under `~/Downloads` alone, so those first-install paths (early Homebrew install, CLT install, Keybase login, cold Keybase backend) are not exercised by this shortcut. New specs run `implode` against a throwaway `HOME` with every system command stubbed. Also fixed in the specs: the `_git_clone_guard` examples now read only their own result line (CI prints extra lines when `.shellrc` is sourced), and the two pre-existing rubocop offenses in `aliases_delete_caches_spec.rb` and `shellrc_post_clone_maintenance_spec.rb`.
* *[scripts/fresh-install-of-osx.sh, scripts/utilities/fresh_install_post_clone.rb]* The closing summary of a fresh install (the "Finished" line, the collected warnings and errors, the duration) was missing when the script was started from a terminal that already had `_DOTFILES_SCRIPT_DEPTH` exported: `main()` added 1 to the inherited value, the depth became 2, every line was indented one level too deep, and `print_script_summary` (which only prints at depth 1) printed nothing. The script is always the outermost one, so it now sets the depth to 1 outright. The Ruby steps' `Total` column was always `0s` because only `print_script_start` set the start time; it now counts from the epoch the shell passes (`--start_time`).
* *[files/--HOME--/.shellrc, files/--ZDOTDIR--/.zshrc, files/--ZDOTDIR--/.zlogin, scripts/install-dotfiles.rb]* A first install on a vanilla macOS no longer prints warnings for states that are expected there: an empty `~/.ssh` / `~/.gnupg` is now an info line, the antidote "plugins.zsh or plugins.txt are not present" and the "Directory ... not found for zsh script recompilation" warnings (the home repo, the personal scripts and the project folders are cloned after the zsh configs are first loaded) are skipped when `FIRST_INSTALL` is set, and so is the reminder that the `custom.git*` files are copied (nothing can be stale yet). The same states on a configured machine still warn. The mise failures of a first install are a different matter (a Ruby that cannot be built), and are not touched here.
* *[scripts/brew-update-cleanup.rb, scripts/setup-login-item.rb, scripts/utilities/brew_bundle.rb]* Login items follow the Brewfile. `brew bundle` only runs a cask's `postinstall` (which registers its login item) when it installs the cask, so after `implode` or a manual removal nothing restored the login items of casks that were still installed. `setup-login-item.rb --register-managed` (`SetupLoginItem.register_managed`) registers only the installed apps listed in the Brewfile's `setup_login_items_script` lines that have no login item yet (one System Events query, or one Swift status lookup on macOS 14-25; apps awaiting approval count as registered) and prints nothing when nothing is missing. `BrewBundle.run` and `bupc` call it. `SetupLoginItem.unregister_removed`, run by `bupc` before the first cleanup uninstalls the app, removes the login item of exactly the apps that left the Brewfile since the previous run, one by one (remembered in `${XDG_STATE_HOME}/dotfiles/login-item-apps`; the first run only records, and a removal that fails is retried next time).
* *[scripts/utilities/brew.rb, scripts/utilities/brew_bundle.rb]* `Brew` is back to plain command wrappers shared by `bupc`, cron and the machine setup: the sentinel, `base_brewfile_content` and the background install moved into `BrewBundle`, together with the retry loop; `Brew.sync_bundle` takes no arguments (`bundle_check || bundle_install`) and the two ways of running `brew bundle install` (stdin content or the Brewfile on disk) live in one `Brew.bundle_install`. No behavior change.

##### Fresh install: Ruby steps

* *[scripts/utilities/background_job.rb (new), scripts/utilities/preferences_restore.rb, scripts/utilities/fresh_install_post_clone.rb]* New `BackgroundJob` helper (start a child with stdout/stderr appended to a log and stdin closed, poll, wait with a bound, read the log tail; requires only `pathname` for `--disable-gems`). On a first install `PreferencesRestore.start_baseline_in_background` runs `osx-defaults.sh -s` from right after install-dotfiles, in the background, only when `sudo -n true` works, with output in `~/Downloads/osx-defaults-baseline.log`; the preferences step joins it (30 min bound) before the import, replays the last 30 log lines and records a failure or timeout as an error. Opt out with `FRESH_INSTALL_SERIAL_DEFAULTS=1`. If the run stops early, `finish_pending` joins it and closes the bracket.
* *[scripts/utilities/preferences_restore.rb, scripts/capture-prefs.rb, scripts/utilities/plist.rb]* One bracket for the whole preferences step: the software-update schedule is suspended and the login-item apps stopped once, `DOTFILES_APPS_BRACKETED=1` goes into the children's environment, and one `reload_macos_prefs`, app restart and schedule resume happen at the end (in an `ensure`); `osx-defaults.sh` and `CapturePrefs.run(manage_apps:)` honor the variable, and a standalone `capture-prefs.rb` still brackets itself. The step is now an export **or** an import, never both: importing right after a successful export only wrote back what was just exported. To avoid exporting over a newer backup pulled from another machine, each successful export records `${XDG_CACHE_HOME}/capture-prefs-export-stamp` (only after the commit succeeded) and the backup is imported instead when the home repo's last commit touching `defaults/` is newer than it; a machine without a stamp exports as before, so the first run after upgrading can still overwrite a pulled backup once. The per-domain export and import run on up to `CAPTURE_PREFS_JOBS` threads (default 6, `1` = serial): workers never log, results are replayed in order from the main thread (377 real domains: 5.3s serial, 1.5s with 6 jobs, byte-identical output). The "backup predates `osx-defaults.sh`" timestamp check no longer exists.
* *[scripts/utilities/homebrew_install.rb, scripts/utilities/brew_bundle.rb, scripts/utilities/brew.rb]* `HomebrewInstall` waits for the early installer's pid (polling, a log-tail line every 30s, 15 min bound, SIGTERM on timeout) before looking for `bin/brew` -- the file can exist while the installer still runs -- and falls back to its own install if the early one failed; its own run is capped at 30 min overall and 10 min without output. On a first install the full-file `brew bundle check -v` (always fails on a vanilla OS, ~2.3s, evaluates the Brewfile three times in all) is skipped (`skip_check:`), and a failed `brew bundle install` is retried once after 5s. The detached full-Brewfile job is now tracked (`BrewBundle.full_install_state` / `report_full_install`): a non-zero exit is recorded as a warning naming `~/Downloads/brew-bundle-full-install.log`, and while it is still running the closing user action and notification say so instead of reporting a finished install. `brew bundle` itself is deliberately not bounded (its `-q` output gives no progress to judge a stall by).
* *[scripts/utilities/cron.rb, scripts/utilities/fresh_install_post_clone.rb]* `Cron.recron` ran `crontab -l` after the shell had already run `crontab -r`, so it was always empty, and a missing `crontab.txt` deleted the backup and lost the original schedule. It now falls back live crontab, then a non-empty `crontab.txt`, then the shell's backup, and `Cron.retire_backup` removes the backup only after a successful install and only if it matches what was installed (a differing original becomes `<name>.replaced`, so `resume_cron` cannot put it back over the new one). The cron step moved to after the tracked-repository resurrection, so the hourly `software-updates-cron` cannot fire during the long clone phase or the background Brewfile install (a note is logged if the Brewfile job is still running). Step numbering and `POST_CLONE_STEPS` are unchanged.
* *[scripts/utilities/keybase.rb]* `Keybase.bootstrap_login` remembers a successful login for the process (it ran as its own step and again at the top of `BootstrapRepos`; each `keybase status --json` is ~0.6s), and status queries are bounded at 20s. `keybase login` and other interactive steps are left unbounded on purpose.
* *[scripts/utilities/env_vars.rb]* New `EnvVars.brew_install_pid`, `brew_install_log` and `capture_prefs_jobs`.
* *[scripts/resurrect-repositories.rb]* On `FIRST_INSTALL`, repositories stay shallow, a repository cloned in this run is not fetched a second time (unless it has other remotes that would otherwise never be fetched), and once every catalogue is resurrected one detached low-priority batch (`nice -n 19`, own session, equivalent to `all unshallow`: `run-all.rb git unshallow` with `FOLDER=${HOME} MAXDEPTH=7`) completes them, logging to `~/Downloads/unshallow-batch.log`; opt out with `FRESH_INSTALL_SKIP_BACKGROUND_UNSHALLOW=1`. The closing message now says a background job is fetching the history instead of telling you to run `all unshallow`. Repositories are still processed strictly one at a time, in this process and in path order, so output stays readable. A failed clone's issue is attributed to a "clone repository" section instead of the previous repository's last step, and running with no arguments prints the usage instead of a stack trace.

##### `osx-defaults.sh` and ssh

* *[scripts/osx-defaults.sh]* Re-runs no longer repeat destructive work. ComputerName/HostName/LocalHostName/NetBIOSName embedded a timestamp, so every run renamed the machine; they are now set only when the current names do not match the expected pattern (`_set_computer_names`, an existing timestamp is reused). The LaunchServices rebuild (`lsregister -kill -r`) and the Spotlight re-index (`mdutil -Eda`, `-ai off`) run once per macOS version, guarded by `${XDG_CACHE_HOME}/osx-defaults-lsregister-stamp` / `osx-defaults-spotlight-stamp` (`OSX_DEFAULTS_FORCE=1` overrides; the Spotlight stamp is written only if `mdutil` succeeded). In `-s` mode it never prompts (an `ask` with no default answers "no" instead of looping), counts and reports skipped sudo steps as one warning, and exits non-zero when an error was recorded; with `DOTFILES_APPS_BRACKETED` set it makes no kill/restart/suspend/resume/reload call.
* *[scripts/osx-defaults.sh]* Runs of scalar `defaults write` calls (bool, int, string, floats exact in single precision) go through `_dw` and are flushed per domain with one merging `defaults import <domain> -` instead of ~17ms per write (200 writes: 2.2s to 0.03s; the whole dry run 14.1s to 6.9s). NSGlobalDomain, `-currentHost`, sudo and `/Library` domains, arrays, dicts and `-dict-add`/`-array-add` are never batched and flush the pending batch first, a failed import replays that domain's writes one by one, and `OSX_DEFAULTS_NO_BATCH=1` turns it off. Proven identical, not assumed: `OSX_DEFAULTS_DRY_RUN=1` maps every `defaults` call onto scratch plists, and the per-domain dumps (types included) of the old script, the new unbatched and the new batched run are identical. `_dw` takes the same arguments as `defaults write`, so lines stay copy-pastable.
* *[files/--HOME--/.ssh/global_config, templates/ssh-config.template]* `ControlMaster auto`, `ControlPersist 120` and `ControlPath ~/.ssh/cm-%n-%C` for `github.com`, `gitlab.com` and the `github-*`/`gitlab-*` aliases (with the mandatory hardcoded-`~` warning comment). `%n` is in the path on purpose: `%C` hashes only host, port and user, so `github-personal` and `github-work` would share one authenticated socket and silently ignore the second account's key. Sockets need no `.gitignore` entry (git ignores unix sockets).
* *[files/--HOME--/.ssh/global_config]* Security defaults under `Host *`: `StrictHostKeyChecking no` is now `accept-new` and `ForwardAgent yes` is now `ForwardAgent no`. With `no`, an unknown host's key was accepted and a host whose key had CHANGED -- what a man-in-the-middle looks like -- was connected to anyway, with only a warning that scripts and cron never show; `accept-new` still accepts an unknown host unattended (so the first install's ssh clones never stop at a prompt) but refuses a changed key. With `ForwardAgent yes`, every server you ssh into (including the ad-hoc `ssh -i x.pem ...` ones that have no `Host` block) got a live socket to every key in your agent for the length of the connection. Verified against a throwaway local `sshd`: unknown host connects (rc 0) under both settings, a changed host key connects (rc 0) under `no` and is refused (rc 255) under `accept-new`, and a server sees and can use the forwarded key under `yes` and no agent at all under `no`; `ssh -G` shows the new values for `github.com`, `github-*` and an arbitrary host, and git over ssh to GitHub still works unattended. Git over ssh does not need agent forwarding (the agent runs locally). To forward for one host, add `Host <name>` / `ForwardAgent yes` in `~/.ssh/config` ABOVE the `Match all` and `Include` lines (the first value wins; checked with `ssh -G`), or use `ssh -A`.
* *[files/--HOME--/.ssh/global_config]* `Compression no` for the git hosts (`github.com gitlab.com codeberg.org github-* gitlab-* codeberg-*`), `Compression yes` kept under `Host *` for every other host (ssh uses the first value it finds, so the git block above wins for those hosts; the default stays `yes` for adopters who ssh to servers, where compressing text helps on a slow link). Git already compresses its packs, so ssh compressing them again only costs CPU on both ends: a real clone from GitHub took 5.1s without and 5.2s with, identical bytes. This also removes the conflict with the first install's bootstrap `Compression=no`.
* *[scripts/install-dotfiles.rb, templates/ssh-config.template]* ssh scopes every directive to the nearest preceding `Host`/`Match` block, an `Include` included, so a bare `Include ~/.ssh/global_config` after the last `Host` block applied `global_config` (`Host *`, multiplexing, ...) to that one alias only (`ssh -G github.com` showed none of it). `_ensure_ssh_include_line` now appends `Match all` with the `Include`, and inserts a missing `Match all` directly above an existing `Include` (blank lines and comments between are fine, the check is case-insensitive, it is idempotent, and `-n` only reports). Run `install-dotfiles.rb` once on an existing machine to get it. The template also documents how the file and `global_config` interact (which alias names get multiplexing, keeping aliases under ~30 characters because the control socket path embeds them, and that per-host overrides such as `ForwardAgent yes` must sit above `Match all`) and gains an optional `gitlab-personal` example. On this machine's live config everything already resolved correctly (`ssh -G` for all aliases, longest socket path 77 of 104 characters), and a real `github-personal` connection took 2.2s the first time and ~0.45s on the next two through the multiplexed socket.

##### zsh startup and prompt

* *[files/--ZDOTDIR--/.zshrc]* `_deferred_compinit` touches the completion dump after a full `compinit`: a full run does not rewrite the dump when the number of completion files is unchanged, so once any `fpath` directory was newer every later shell repeated the full `compinit` plus `compaudit` (~8ms of first-command lag).
* *[files/--ZDOTDIR--/.zshrc]* `_mise_hook_precmd`, `_direnv_hook` and `omz_termsupport_cwd` are removed from `precmd_functions` after the first prompt (`_deferred_trim_prompt_hooks`); all three are also `chpwd` hooks and already ran for the starting directory, so only the redundant per-prompt call goes: `zsh-bench` `command_lag` ~60ms to ~27ms, startup unchanged (~46ms). **Tradeoff:** editing `.envrc`/`.mise.toml` in place, or `direnv allow`, is no longer picked up at the next prompt -- `cd` away and back, or `direnv reload`. Set `ZSH_PROMPT_HOOKS_EVERY_PROMPT=1` (e.g. in `~/.zshenv`) to keep the old behavior without editing the file.
* *[files/--ZDOTDIR--/.zshrc]* The `_prompt_git_size` hook keeps its answer in a small file per repository (`${XDG_CACHE_HOME}/git-size/<path with / as ->`: the key line, then the size) in addition to the in-memory cache, which starts empty in every new shell. A new shell in a repository reads it with the `read` builtin and only forks `git count-objects` when the `.git/objects/pack` mtime key differs, which removes a fork of 13-26ms from startup in a repo (measured: the first call in a new shell went from 13.7ms to about 0.5ms; `zsh-bench` first prompt 145ms to 129ms and first command 212ms to 195ms). The file is best effort: a missing, unreadable or partial file is a miss, an empty size is never written, and `delete_caches` just causes one recompute. New `spec/zshrc_git_size_spec.rb` runs the real hook in zsh with a fake `git`.
* *[files/--ZDOTDIR--/.zshrc, files/--XDG_CONFIG_HOME--/starship.toml]* Transient prompt: a finished command line collapses to the short `[profiles] transient` prompt (`$character`, so the success/error color of each command stays visible in scrollback). `.zshrc` sources `ftl-transient.zsh` from antidote's cache and runs `ftl-transient on` right after `ftl-prompt starship` (not from `plugins.txt`: with `kind:fpath` the bundle only adds the directory to `fpath`, so a `post:` there would call `ftl-prompt` a second time and `ftl-transient` would not exist). It costs one extra `starship` run per prompt (measured with `zsh-bench`: `command_lag` about 103ms to 134ms); `ftl-transient off`, or removing those two lines, turns it off. Note: This has been turned off since we lose the right prompt and some related functionality.

##### Specs and documentation

* *[spec/]* New `osx_defaults_spec.rb` (shims and a file-write sandbox, never real preferences), `aliases_delete_caches_spec.rb`, `shellrc_post_clone_maintenance_spec.rb`, `resurrect_repositories_first_install_spec.rb`, `resurrect_repositories_foreground_spec.rb` (one repository at a time, in this process, no fork), `shellrc_keybase_clone_spec.rb` (the keybase readiness and guard decisions with stubbed git/keybase) and `utilities/background_job_spec.rb`; extended `capture_prefs`, `preferences_restore`, `homebrew_install`, `brew`, `brew_bundle`, `cron`, `keybase`, `fresh_install_post_clone` and `install_dotfiles` specs. `capture_prefs_spec.rb` used to run `killall Dock/Finder/cfprefsd` and a full 33-second export against the real home repository; it is stubbed now (0.5s).
* *[.ai/domains/fresh-install.md, .ai/domains/zsh-startup.md, .ai/domains/ruby-scripting.md, .ai/domains/shell-scripting.md, .ai/domains/ssh-config.md, TechnicalDeepDive.md]* Updated for everything above: the background jobs table and opt-outs, the early Homebrew start, Command Line Tools handling, the shallow first-install clones, the preferences step (replacing the stale timestamp-check section), the `recron` fallback chain, `osx-defaults.sh` idempotency and batching, `delete_caches` semantics, the completion dump and prompt-hook notes, the `find -delete`/`-prune` pitfall and the `Match all` requirement.
* *[Extras.md, Advanced.md, Adoption.md]* `Extras.md` gains an "Environment variables" reference (every variable with its default, effect and the script that reads it; before, they were only in `.ai/` files, script headers and this file), linked from `Adoption.md` § 2.3. `Advanced.md` § 5.7 documents how to test a first install without a second machine (what `implode` deletes, the steps, and what it deliberately leaves in place).

#### Adopting these changes

* Restart the Terminal/iTerm application to reload the zsh configuration (or, to avoid a restart, reload the function definitions in the current shell: `unfunction is_shellrc_sourced; DEBUG=true load_file_if_exists ~/.shellrc;`). `.aliases` and `.zshrc` changed too, so also run `unfunction is_aliases_sourced; DEBUG=true load_file_if_exists ${ZDOTDIR}/.aliases;` if you reload instead of restarting.
* ssh now verifies host keys and does not forward your agent by default (effective immediately, `~/.ssh/global_config` is a symlink into the repo): a host you reinstalled, or a cloud IP now owned by another instance, is refused until you run `ssh-keygen -R <host>;` once, and a workflow that relied on agent forwarding (ssh to a server, then `git pull` there with your local key) needs a per-host `ForwardAgent yes` or `ssh -A`.
* Run `scripts/install-dotfiles.rb;` once so `~/.ssh/config` gets `Match all` above its `Include` and the new multiplexing block takes effect (it is idempotent; `-n` shows what it would do). No new files were added under `files/`.
* In-place edits of `.envrc`/`.mise.toml` and `direnv allow` are picked up on the next `cd` (or `direnv reload`) rather than at the next prompt; set `ZSH_PROMPT_HOOKS_EVERY_PROMPT=1` to restore the old behavior.
* The first `osx-defaults.sh` run after this change repeats the LaunchServices rebuild and the Spotlight re-index once more (no stamps exist yet) and then stamps them; the first pre-configured fresh-install after it can still export over a pulled preferences backup once (no export stamp yet).
* `scripts/fresh-install-of-osx.sh` and `scripts/osx-defaults.sh` changed in what a fresh install does: nothing to do on a machine that is already set up beyond the steps above; the new behavior applies the next time the scripts run. On a vanilla install `.shellrc` is downloaded from GitHub, so push this change before relying on it there. A first install now runs the Homebrew installer, the defaults baseline and a final `unshallow` batch in the background: keep the machine online and awake until the logs in `~/Downloads` (`brew-bundle-full-install.log`, `unshallow-batch.log`) stop growing.

---

### 4.0.22

#### Speed up logging, `call_utility`, startup, the git scripts and the Ruby utilities; `git fo` now fails when a fetch fails; `git unshallow` now finishes on a huge repository without help; cheaper starship prompt in git repos; fix a stuck background `find` that made iTerm warn on quit and several shell, git and Ruby bugs

##### Shell startup and `.shellrc` helpers

* *[files/--ZDOTDIR--/.zlogin]* `find_in_folder_and_recompile` piped `find` into a `while read` loop inside the backgrounded `{ ... } &|` block. In an interactive login shell that pipeline made the background subshell try to take over the terminal, the kernel stopped it (`SIGTTOU`) together with its `find`, and they stayed stopped forever, so iTerm2 asked for confirmation when quitting even though no command had been run. The file list is now collected with command substitution (`${(0)"$(find ...)"}`, which creates no job) and looped over as an array; the same scripts are still recompiled in the background.
* *[files/--HOME--/.shellrc]* Logging no longer forks. New `_set_log_indent` (sets `_LOG_INDENT`), `_repeat_char_into` and `_strip_ansi_into` write into variables; `info`, `success`, `warn`, `user_action`, `debug`, `error` and `section_header` use them and the existing color variables instead of `$(_log_indent)`, `$(cyan ...)`, `$(_repeat_char ...)` and `$(_strip_ansi ...)`. About 4ms per log line and 10ms per header saved (`info` ~20x faster). The bash fallback (direnv) is unchanged.
* *[files/--ZDOTDIR--/.zshrc]* `antidote.zsh` is no longer sourced on every shell start; a stub `antidote` function sources it on first use (about 2-5ms saved). The static bundle does not need the function, and `antidote.rb` runs antidote in its own `zsh -fc`; until the first `antidote` call, antidote's own completion and man page are not on `fpath`/`MANPATH`. The two `$+commands[...]` gates around the deferred git-version and mole-completion functions forced a PATH hash rebuild (~3.6ms) on the first-prompt path; the functions are now always defined and test for the command inside the deferred body. A new `_defer_or_run` replaces the eight repeated `zsh-defer ... else ...` blocks, and the four cache-regeneration blocks share the new `regenerate_cache_if_stale` (split out of `cache_and_source_command_output`; starship keeps its file-scope `source`). The `iterm2_mark_*` helpers are inlined at their single caller, the redundant `${DOTFILES_DIR}/scripts` PATH append is gone, and the autoload loop no longer registers the `lib` directory as a function.
* *[files/--ZDOTDIR--/.zshrc]* The starship prompt runs with `GIT_CONFIG_NOSYSTEM=1`, set only for the instant-prompt call and (by rewriting the loaded `PROMPT`, so an existing init cache stays valid) for the prompt command, never exported: starship's gitoxide forked `git config -l --show-origin` on every run just to find the system gitconfig (~12ms per prompt), and the only system config is `credential.helper=osxkeychain`, which real git still needs. Measured with `zsh-bench` (small repo): `first_prompt_lag` ~109 to ~95ms, `first_command_lag` ~177 to ~162ms, `command_lag` ~99 to ~86ms; in its 10,000-file repo about 8-12ms less on each. The rendered prompt is unchanged.
* *[files/--ZDOTDIR--/.zshrc]* Bug fix: `_deferred_compinit` returned early when the dump was stale, skipping the compdef replay, the autosuggestions rebind and its own cleanup; it now falls through after either `compinit` variant.
* *[files/--ZDOTDIR--/.zlogin, files/--HOME--/.shellrc]* Bug fix: `.zlogin` compiled `${ZDOTDIR}/.zshenv` and `load_zsh_configs` sourced it from there, but the file lives at `~/.zshenv`; both now use the right path.
* *[files/--HOME--/.shellrc]* Fewer forks: `$(color ...)` / `$(_array_last ...)` / `$(_strip_ansi ...)` substitutions are replaced by the color variables, `_array_last_into` and `_strip_ansi_into` in `step_end`, `print_script_start`, `print_script_duration`, `print_usage`, `print_script_summary`, `_dotfiles_notify` and the debug call sites (which forked even with `DEBUG` unset); `suspend_cron`/`resume_cron` use the exported `${_DOTFILES_CRON_BACKUP_FILE}`. The `st` and `count` autoload functions use the color variables too (~3-5ms per call).
* *[files/--HOME--/.shellrc]* `recompile_zsh_script` returns early when the `.zwc` is current (~120us down to ~17us per call, called on every cache file and in `.zlogin`). `is_file_older_than` no longer resolves symlinks first (`-nt` already follows them; the resolution cost ~20us per argument across ~26 calls per shell start). The filesystem predicates (`is_file`, `is_directory`, `is_executable`, `is_non_empty_file`, `is_file_older_than`) and the trivial ones (`is_zsh`, `is_macos`, `command_exists`, ...) lost their redundant empty-string guards and are one-line `[[ ]]` bodies; callers keep using them rather than raw tests.
* *[files/--HOME--/.shellrc]* De-duplication: `success`/`info`/`warn`/`user_action`/`debug` share one `_log_line` (output is byte-identical); the step-array twins (`_has_step_*`, `_record_*`, the notification and summary blocks) share `_record_step_issue`, `_has_step_array`, `_append_notification_part` and `_print_step_issues` (zsh-only expansions sit inside `eval` so the file still parses under bash); `clone_repo_into` (~410 lines) is split into `_clone_via_bundle`, `_clone_via_gpg_encrypt`, `_clone_via_network`, `_install_git_dir_from_tmp`, `_checkout_after_git_dir_install`, `_remove_scratch_origin`, `_enforce_target_branch` and `_post_clone_maintenance` with no behavior change.
* *[files/--HOME--/.shellrc]* Bug fixes: `replace_home_with_tilde` used `${1:-//${HOME}/~}` (a default-value expansion that never substituted) and now replaces `${HOME}` with `~` (the `~` is held in a variable because bash tilde-expands a literal one in the replacement); `_colorize` passed the message as the `printf` format string, so `%` and backslashes were misinterpreted, and now passes it as an argument; the top-level `local arch_cache` failed under bash and leaked under zsh; the "refuse in root directory" guard never fired for a direct child of `/` (`${p%/*}` is empty), so one `_is_direct_child_of_root` now serves `ensure_dir_exists`, `recompile_zsh_script`, `clone_repo_into`, `resume_cron` and `delete_caches`; `clone_repo_into` overwrote the caller's EXIT/INT/TERM traps (it now uses `local_traps` under zsh, which keeps `fresh-install-of-osx.sh`'s EXIT cleanup alive).
* *[files/--HOME--/.shellrc, files/--ZDOTDIR--/.aliases, files/--ZDOTDIR--/lib/omz-completion.zsh, files/--ZDOTDIR--/lib/omz-functions.zsh]* Removed dead code: the shell `join_array`, `is_epoch_older_than`, the `_repeat_char`, `_strip_ansi` and `_log_indent` stdout wrappers, `_cron_backup_file`, `_array_last`, `env_default`, the two no-op `WORDCHARS` exports, and the `matcher-list`/`use-cache`/`cache-path` zstyles in `omz-completion.zsh` that `.zshrc` overrides. `replace_home_with_tilde` and every color function are kept.
* *[files/--HOME--/.shellrc]* `call_utility` runs the bridge through `/usr/bin/ruby --disable-gems` (falling back to `ruby` on `PATH`) instead of the `#!/usr/bin/env ruby` shebang, which resolves to the mise shim when mise is active and costs about 100ms per call (see the Ruby section for `--disable-gems`). This bypasses a Ruby pinned in mise; scripts must stay Ruby 2.6-compatible anyway. The bridge path is the new exported `CALL_UTILITY_SCRIPT` (derived from `DOTFILES_DIR`) instead of the `_call_utility_script` function, which is removed; `_call_utility_script_available` and the debug message use it too, and so does the post-clone hand-off in `scripts/fresh-install-of-osx.sh` (set by the `.shellrc` the script has already sourced).

##### Git scripts and aliases

* *[scripts/git-with-retry]* The monitor loop slept 5s before its first liveness check, so even an instantly-finishing command took 5-10s. It now polls every 0.2s for the first 2s and every 1s afterwards, samples disk growth only every 5s without a `cut` fork, and kills the child tree on INT/TERM/HUP. The stderr file argument is now actually populated (the child's stderr goes to it and is replayed after each attempt), so the "Last error:" output works; `/dev/null` still means live pass-through, so the Ruby `_with_retry` contract is unchanged. A stalled attempt is now stopped with SIGTERM to the whole process tree first and SIGKILL only for what survives a grace period (`WITH_RETRY_KILL_GRACE_SECS`, default 5): git removes its own lock files in a signal handler, and the former immediate `kill -9` left a 0-byte `.git/shallow.lock` (held for the whole pack download of a `fetch --unshallow`) that made every later attempt fail at once with "Unable to create ... shallow.lock", so the retries could never succeed.
* *[scripts/git-fo, scripts/git-upreb, scripts/git-unshallow]* `git fo` now exits non-zero when any remote still fails after retries and a `gc` repair (every other remote is still fetched and `dlb` still runs); `fo --rebase` does not rebase after a failed fetch, `git upreb` stops with a message, and `git unshallow` does not backfill. Callers (`GitProcessor#fetch_all`/`#pull`, `GitCommands.pull`, `run-all`, `resurrect-repositories`, `add-upstream-git-config`, `profiles_repo`) already check the status and record a warning or error. It lists the remotes once, reads every promisor flag with one `git config --get-regexp` and checks shallow state once up front instead of forking git per remote. Also: `set-branches` runs only for remotes without the wildcard refspec, the two stale-tmp `find`s are one, one `mktemp -d` with a trap replaces per-remote temp files (a Ctrl-C no longer leaks them), and `unshallow` treats any promisor remote as partial (it only checked `origin`), counts with `grep -c`, and detects `git backfill` with `git --list-cmds=main` instead of matching English text.
* *[scripts/git-fo]* `git fo --rebase` no longer leaves a repository half-rebased. A rebase onto `@{u}` that conflicts is aborted at once (`git rebase --abort`), the repository is left exactly as it was, and the command exits non-zero with a message saying how to resolve it by hand; a rebase that is already in progress is never touched (it skips with a message, so the abort can only undo a rebase `fo` started itself). This broke the hourly software-updates cron on this very repository: after an unpushed amend, `git fo --rebase` rebased local `master` onto the stale remote commit, conflicted, and left conflict markers in `git-fo` and `git-common.sh`, which then stopped parsing (`syntax error near unexpected token '<<<'`) and failed that run.
* *[scripts/shared/git-common.sh (new), scripts/git-cc, scripts/git-fo, scripts/git-maintain, scripts/git-migrate-reftable, scripts/git-unshallow, scripts/git-upreb]* New sourced POSIX-sh helper (`resolve_dir`, `git_common_dir`, `is_shallow`, `is_partial`, `dispatch_override`, `make_tmp`) replaces the drifted copies of the directory/argument parsing and the override dispatch; a symlinked command on `PATH` still finds it. The scripts reject unknown flags (exit 2) instead of treating them as a directory, and `cc` now forwards its arguments to an override like `upreb` does. The folder is `shared/` rather than `lib/` because the global gitignore ignores `lib/`. They (and the `siu`/`pullsub` aliases) also use `git rev-parse --git-common-dir` instead of `<dir>/.git/...`, which was wrong when `.git` is a file (submodules, linked worktrees): hang protection and the stale-tmp sweep silently did nothing there.
* *[scripts/git-unshallow, scripts/shared/git-common.sh]* `git unshallow` now turns a fully backfilled blobless clone into a normal one. A blobless clone keeps `remote.<name>.promisor` and `partialclonefilter` for good, so the "already a full clone" guard never applied: every run (e.g. `all unshallow`) did a full network fetch of every remote and only then reported "No missing blob objects". Now, when the repo is not shallow, every remote already fetches all branches (so `git fo`'s one-time widening is not skipped) and nothing is missing -- checked locally, with no network, over refs, reflogs and the index (milliseconds for ordinary repositories, 25-50s for a 488k-commit one), with any `rev-list` failure counting as "missing" -- the promisor settings are removed (`drop_promisor_config`) and the run ends with "Converted to a normal clone"; every later run says "Already a full clone". The same conversion runs after a backfill that just finished. New helpers `has_wide_refspecs`, `has_missing_objects` and `drop_promisor_config`. Checked on copies of `dotfiles`, `zen-browser-desktop` and `mechvibes-dx` (reftable repos; the last one's promisor remote is `upstream`): `fsck --full`, `status` and `gc` stay clean. Afterwards git fetches whole objects, so `git fo`/`upreb` bring blobs of new commits along (more data per fetch for a busy upstream, but the same data `all unshallow` would have pulled); the command stays local and does not see commits that exist only on the remote.
* *[scripts/git-fo, scripts/git-unshallow]* `git unshallow` now completes unattended on a huge blobless repository (checked end to end on a copy of a shallow 488,162-commit clone: exit 0 in ~10.5 minutes, no longer shallow, 130 tags, no missing objects, `fsck` clean, a rerun is an instant no-op). It never could before, for three independent reasons. (1) A shallow fetch makes the server do work proportional to the number of refs it is asked for *before it sends a byte*, and `git fo` asked for every branch and tag: one branch starts streaming after ~50-80s, two after ~50s, five branches plus 239 tags (which `fetch.pruneTags` adds) never within minutes, while the 60s no-growth timeout killed every attempt just before data would have flowed and each retry restarted the server's work. `git fo` now makes a shallow clone complete with one single-branch, no-tags `--unshallow` fetch (branch from the current branch's upstream, then `refs/remotes/<remote>/HEAD`, then `ls-remote`; falls back to all refs only if none can be picked) with a 900s allowance (`GIT_FO_UNSHALLOW_TIMEOUT_SECS`), then does the ordinary fetch of everything else (~11s). Chunked `--deepen` was measured and is far worse (~240KB per commit for a 100-commit slice against ~0.26KB per commit for the whole history). (2) In a partial clone `git fo` now registers every other remote as a promisor with the promisor remote's filter before fetching it, as `git fetch --filter` itself does: a non-promisor `upstream` sent thin-pack deltas against blobs the clone lacked and died with `did not receive expected object` / `invalid index-pack output`. (3) The blob backfill requested 500 blobs per round trip, and every round trip costs a fixed ~3-5s, so it moved ~23 blobs/s (hours for 367k blobs); it now requests 10,000 per round trip (`GIT_UNSHALLOW_BATCH_SIZE`), about 120 times faster, and every completed batch is kept if a later one fails. The chunked-by-commit-range structure is unchanged. HTTPS remotes were not tested: `http.lowSpeedLimit` may abort the server's silent start there.
* *[scripts/git-maintain, scripts/git-fo, scripts/git-cc]* Bare `git prune` is removed (it ignored `gc.pruneExpire` and could delete objects a concurrent commit or fetch had written but not yet referenced; `gc` already prunes with the grace period). `index.lock` and `commit-graph-chain.lock` are only deleted when older than 10 minutes instead of unconditionally. `cc` drops the per-remote `git remote prune` (it hit the network with no timeout, and `fetch.prune` already covers it), the redundant `pack-refs` and the `all-refs` alias call, and streams refs through `xargs -0` instead of argv.
* *[scripts/git-upreb, scripts/git-fo, scripts/git-unshallow]* The scripts call plumbing directly instead of the `is-shallow`, `has-upstream`, `br` and `is-clean` aliases (34ms vs 11ms for `is-shallow`); `upreb` reads branch and dirtiness from one `git status --porcelain=v2 -b -uno`, refuses a detached HEAD and takes the directory basename with parameter expansion instead of `$(basename $(cd ...))`.
* *[files/--XDG_CONFIG_HOME--/git/config]* `has-upstream` uses `git config --get remote.upstream.url` instead of `git remote | grep`; `dlb` finds gone branches with one `for-each-ref` pass instead of `branch -vv | grep | awk | xargs` (which also fixes `*`, the current branch, being passed to `git branch -D`); `recent-branch` uses `%(ahead-behind:...)` (git 2.41+) instead of ~8 forks per row; `old`/`list-old` compute the cutoff once; `sync-status` uses one `case` instead of three `echo | grep` pipes; `st` uses the same any-promisor check as `unshallow`; `default-branch`, `origin-name` and `rfc` lost forks. All alias names and output are unchanged except `list-old --since=100.years`, which used to list every branch because of a git date-parsing quirk and now lists none. `pullsub` was broken (`git submodule foreach` passed only its first word, so `git unshallow` received `&& git with-retry ...` as arguments); the whole command is now one word and it pulls.
* *[files/--XDG_CONFIG_HOME--/git/config]* `core.fsMonitor` is now `false` (it was `true`). The fsmonitor daemon adds a round trip (~12ms) to every `git status`, which costs more than it saves below roughly 10-20k files (the largest repo here has ~2.5k); it left one `git fsmonitor--daemon` process running per repo ever visited (22 here); and it made starship give up on gitoxide and fork `git status` on every prompt. The starship prompt command in real repos drops from 48-57ms to 32-35ms together with the `GIT_CONFIG_NOSYSTEM` change above. The `feature.manyFiles` comment wrongly said it enables fsmonitor (it sets `index.skipHash`, `index.version=4` and `core.untrackedCache`); corrected. A genuinely huge repo can opt in with `git config --local core.fsmonitor true`.
* *[files/--PERSONAL_PROFILES_DIR--/.envrc]* Unmatched globs stay literal under bash (no `nullglob`), so the "no chrome folders" branch was dead and a literal pattern was passed on; `nullglob` is now set around the array assignment and restored, and the relative `rm -rfv` is anchored to `${PWD}/` and skipped for an empty or path-like name.
* *[scripts/fresh-install-of-osx.sh, scripts/osx-defaults.sh]* Besides using `${CALL_UTILITY_SCRIPT}` (above), the `ipinfo.io` lookup in `_setup_jio_dns` runs on every invocation and had no timeout, so a captive or flaky network could stall the install indefinitely; it now has `--connect-timeout 5 --max-time 10` and fails the same way as any other curl failure. The seven consecutive Terminal `PlistBuddy` adds are one multi-`-c` call.

##### Ruby: entry points, core and git

* *[scripts/git-command.rb, scripts/run-all.rb, scripts/utilities/env_vars.rb, scripts/utilities/git_overrides.rb, scripts/software-updates-cron.rb, scripts/install-dotfiles.rb]* RubyGems is switched off on the hot entry points: `#!/usr/bin/env -S ruby --disable-gems` on `git-command.rb` and `run-all.rb`, `--disable-gems` in `call_utility`, and in `GitOverrides.command_for` (`[RbConfig.ruby, '--disable-gems', script]`; an override that needs a gem must `require 'rubygems'` itself). The two halves go together: `require 'rbconfig'` costs ~32ms once RubyGems is off, so `env_vars.rb` takes the CPU from the core constant `RUBY_PLATFORM`, `git_overrides.rb` and `software-updates-cron.rb` require `rbconfig` at the one place they need `RbConfig.ruby`, and `install-dotfiles.rb` loads `fileutils` (which pulls in `rbconfig`) through `autoload`. `git-command.rb -h` / `run-all.rb -h` / `call-utility.rb --help` drop from ~110 / ~100 / ~90ms to ~27 / ~32 / ~18ms; loading `FreshInstallPostClone` from 71ms to 38ms. `call-utility.rb` keeps its shebang because `plist.rb` needs `rexml`, a bundled gem on Ruby 3+ (`call_utility` runs `/usr/bin/ruby` anyway). Documented in `ruby-scripting.md` (new section "RubyGems -- Off on Hot Entry Points").
* *[scripts/utilities/path_utils.rb]* `PathUtils.command_exists?` scans `PATH` in Ruby instead of forking `which` (~4ms per distinct command, ~25 call sites; 10 commands 194ms to 0.5ms) and caches only hits, so a tool installed later is seen. Removed the unused `PathUtils.dir_size_human`.
* *[scripts/utilities/git_commands.rb]* `GitCommands.run` parses the arguments once: `push`, `pull`, `cc` and `upreb` keep their public `args:` signatures (the override scripts call them) as thin wrappers over private `_push`/`_pull`/`_cc`/`_upreb` taking the already-split folder and switches. `_rebase_if_symmetric_divergence` uses `ahead_behind` (one git call instead of two), and `upreb` lists the current and local branches with one `for-each-ref` (`GitProcessor#current_and_local_branches`, which also stops a detached HEAD from showing up as a branch).
* *[scripts/utilities/git_processor.rb, scripts/utilities/git_recreate.rb, scripts/utilities/git_maintenance.rb]* `GitProcessor`: `repo?`, `config_value`, `current_branch` and `shallow?` cache `false`/`nil` results too (they used `||=`, which re-ran git for every negative result); new `ahead_behind(left:, right:)` uses a single `git rev-list --left-right --count`; the repeated `return _mock_status_response(false) unless repo?` guard is one `_execute_in_repo`; `default_commit_message` serves `smart_commit` and the recreate path; the mutators (`config_set`, `add_remote`, `set_remote_url`, `init`) clear the memoized config/remote/branch/shallow values so a read after a write sees the new value; `rm_cached` takes one path or an array and runs a single `git rm --cached -- ...`. Bug fix: `each_remote` truncated a remote named `my.fork` to `my` (affects the force-squash recreate and `resurrect-repositories`). `Maintenance` has one `_delete_path` (checks existence, rescues only `Errno::ENOENT`; a permission error on a lock file used to be swallowed and now raises). Removed the unused `remove_remote`, `reset_hard`, `common_ancestor?` and `local_branches`.
* *[scripts/utilities/git_overrides.rb, scripts/utilities/git_commands.rb, scripts/run-all.rb]* `GitOverrides::SKIP_ENV` and `GitOverrides.argv_for(script, args)` replace the three copies of the skip-env hash and the duplicated argv assembly; `skip?` reads through `EnvVars` (a whitespace-only `_GIT_OVERRIDE_SKIP` now counts as unset). `run-all` passes `chdir:` instead of calling `Dir.chdir` (a vanished repo directory is now a recorded warning rather than an exception) and stays sequential: parallel output would be too hard to read when something fails.
* *[scripts/utilities/profiles_repo.rb, scripts/utilities/git_processor.rb, scripts/utilities/path_utils.rb, scripts/utilities/collection_processor.rb, scripts/run-all.rb]* Dropped the unneeded `require 'time'`, `ostruct` (replaced by a `GitProcessor::MockStatus` Struct), `path_utils` (in `git_processor.rb`, which pulled `macos.rb` onto the git paths), `set` and `open3`, and `shellwords` loads only inside `clone_repo_into`: about 5-8ms per Ruby launch on the git paths plus ~1.3ms from the transitive loads.
* *[scripts/run-all.rb, scripts/cleanup-browser-profiles.rb]* Bug fix: `RunAll.run` and `CleanupBrowserProfiles` called `nil_or_empty?` without mixing in `Core`, so module-mode use raised `NoMethodError` (it only worked because the CLI block's top-level `include Logging` leaked into `Object`).
* *[scripts/utilities/env_vars.rb, scripts/utilities/env_lite.rb, scripts/utilities/core.rb, scripts/utilities/colorizable.rb]* The five boolean env predicates use `EnvLite.set?`, and the integer/folder readers share small helpers; `Pathname(x)` replaces `Pathname.new(x)` everywhere in `scripts/` and `spec/` (including the `x = Pathname.new(x) unless x.is_a?(Pathname)` guards). Bug fix: `replace_home_path_with_tilde` prefixed `~` to every string when `HOME` was unset. Removed the unused `Core.tty_available?` and `EnvVars.force_color?`.
* *[scripts/utilities/collection_processor.rb, scripts/utilities/git_workspace.rb]* `find_directories_matching` (85 lines, 11 keywords) is split into `_existing_dirs`, `_build_find_cmd` (pure and unit-tested), `_collect_matches` and `_process_one`; the double `strip` and the `Set` dependency are gone. `skip_symlinks` is documented as the no-op it is (`find` without `-L` never reports a symlinked `.git`). `regenerate_repo_aliases` uses the in-memory count instead of re-reading the file it just wrote.
* *[scripts/utilities/command_utils.rb, scripts/utilities/homebrew_install.rb, scripts/software-updates-cron.rb]* New shared `CommandUtils.curl_opts(bootstrap:)` and `CommandUtils.curl_download(url, dest, bootstrap:, interactive:)` own the curl retry and cache-bust constants (`CURL_BOOTSTRAP_RETRY_OPTS`, `CURL_LIGHT_RETRY_OPTS`, `CURL_CACHE_BUST_OPTS`); `HomebrewInstall` and the bat-syntax download in `software-updates-cron.rb` use it with the same flags as before. The shell bootstrap in `fresh-install-of-osx.sh` keeps its own copy because no Ruby exists yet at that point.

##### Ruby: feature modules

* *[scripts/utilities/plist.rb, scripts/capture-prefs.rb]* The preferences export forks `defaults export <domain> -` straight to the file instead of `defaults export` plus `plutil -convert xml1` (byte-identical output checked on every allowed domain; ~11.0s to ~7.7s for 377 domains). Stripping excluded keys scans tab-indented top-level keys with a regex and edits the text, falling back to a lazily required REXML (one pass, re-normalized by `plutil`) for other layouts: 1.47s to 0.26s, and the 27ms REXML load is no longer paid on the common path. Import strips in memory and pipes through `defaults import <domain> -`, so `tempfile`/`fileutils` are gone from `capture-prefs.rb`; its three one-line loaders collapse into `_require_file`, and the dead `.plist` / `*.defaults` legacy cleanup is removed.
* *[scripts/utilities/launch_services.rb]* Reads and writes through stdin/stdout (`defaults export <domain> -`, `plutil` on stdin) instead of three Tempfiles and a JSON round trip, and uses a `Set` for the handler merge; the result matches the old code on the real domain.
* *[scripts/utilities/keybase.rb]* `Keybase.username` and `repo_url` are memoized (`nil` included) and reset after an interactive login, instead of forking `keybase status --json` (~650ms) on every call.
* *[scripts/utilities/git_hooks.rb]* The pre-commit syntax check compiles all staged `.rb` files in one child process instead of one `ruby -c` (~94ms) per file, and `tempfile` loads only when a local hook is replayed.
* *[scripts/utilities/macos.rb, scripts/cleanup-browser-profiles.rb, scripts/capture-prefs.rb]* New `MacOS.running_processes(names)` (one `pgrep -lx` with escaped alternation) replaces the per-app `pgrep` loops; `kill_login_item_apps` now sends one batched TERM, waits once, re-checks once and `-9`s survivors, and skips the trailing sleep when nothing was running (Finder is still restarted, so its relaunch can now race the next defaults writes). Bug fix: the browser-running check used `pgrep -i -f -q 'zen'` against full command lines (it matched 50 unrelated processes here); it now matches exact process names. `MacOS.notify` lost its in-process rate-limit history, which could never fire because every shell call is a fresh process; the unused `ZSH_CMD` is removed.
* *[scripts/cleanup-browser-profiles.rb]* One `Find` walk per profile with precompiled patterns (literals through a hash lookup, globs through `fnmatch`) instead of ~31 recursive `**` globs per profile; the result sets match the old globs on a synthetic tree (20k files: 0.57s to 0.22s). `_format_size` is pure Ruby instead of forking `numfmt` (which is not stock macOS and made the output a bare `"#{kb}K"`); sizes are now human-readable.
* *[scripts/utilities/dev_environment.rb, scripts/utilities/mise.rb]* The hourly cron's `setup_dev_environment` (~4.6s of `mise trust`/`install` and `direnv allow` forks every hour) skips per-directory work when an MD5 of the config-file paths and mtimes is unchanged and its stamp is under 24h old. Force a run with `FORCE_DEV_ENV_SETUP=1` or `force: true`. The stamp is only written when every directory succeeded, so `install_mise_versions` and `activate_all_direnv_configs` now return their results hash.
* *[scripts/install-ruby26-gems.rb, .envrc]* The script touches `${XDG_CACHE_HOME}/install-ruby26-gems-stamp` on success, and `.envrc` starts it only while the stamp is missing or older than the script (a pure-shell check, instead of a ~100ms Ruby start on every direnv load). The stamp path is duplicated in shell and covered by a spec; delete the stamp to force a re-check.
* *[scripts/software-updates-cron.rb]* The bat syntax download and `bat cache --build` run at most once a day (a stamp under `XDG_CACHE_HOME`) instead of every hour.
* *[scripts/install-dotfiles.rb]* The ssh include line and the gitconfig tool symlink now honor `-n`/`dry_run` (they wrote `~/.ssh/config` and created or removed symlinks during a dry run).
* *[scripts/utilities/profiles_repo.rb, scripts/resurrect-repositories.rb]* `prune_old_session_backups` batches `git rm --cached` (chunks of 500, via `GitProcessor#rm_cached`), extracts the date with a regex and skips undated names (they are never pruned); the dead already-a-repo branch in `update_chrome_folders` and the `_profiles_dir` memo of a constant are gone. `ResurrectRepositories` builds one `each_remote` hash per repo for both the origin check and the remote sync.
* *[scripts/utilities/logging.rb, scripts/utilities/bootstrap_repos.rb, scripts/utilities/brew_bundle.rb, scripts/utilities/default_shell.rb, scripts/utilities/fresh_install_post_clone.rb, scripts/utilities/generate_bootstrap_repositories_yaml.rb, scripts/utilities/homebrew_install.rb, scripts/utilities/preferences_restore.rb, scripts/utilities/cron.rb]* New `Logging.run_script_result(name, msg) { ... }` returns the block's value (`run_script` returns `nil` when nested) and replaces the seven `ok = false; Logging.run_script(...) { ok = ... }; ok` copies and the `recron` variant.
* *[scripts/utilities/plist.rb, scripts/utilities/homebrew_install.rb, scripts/utilities/shellrc_check.rb, scripts/utilities/cron.rb, scripts/resurrect-repositories.rb, scripts/utilities/generate_bootstrap_repositories_yaml.rb]* Heavy requires are lazy: `rexml/document` (~30ms), `yaml` (~42ms) only where YAML is used, `tempfile` and `fileutils` in `homebrew_install.rb` and `cron.rb`, and `fileutils` in `shellrc_check.rb` (a `binread` comparison) and `cron.rb` (`IO.copy_stream`). Unused `open3` requires are removed.
* *[scripts/utilities/cron.rb, scripts/setup-login-item.rb]* Comments that said "mirrors the shell function X" are reworded where the shell function is now a thin `call_utility` wrapper (no shell `with_cron_suspended` exists, and there is no `setup-login-item.sh`).

##### Specs and documentation

* *[spec/]* New `run_all_spec.rb` (fails on the old code with `NoMethodError`), `plist_spec.rb`, `cleanup_browser_profiles_spec.rb`, `install_dotfiles_spec.rb` and `scripts/git_scripts_spec.rb` (12 examples for `git-with-retry`, `git-fo` and `git-upreb` against real temporary repositories); extended `env_vars`, `env_lite`, `path_utils`, `git_processor`, `git_commands`, `git_overrides`, `git_workspace`, `collection_processor`, `command_utils`, `homebrew_install`, `profiles_repo`, `dev_environment`, `keybase`, `macos`, `launch_services`, `git_hooks`, `logging`, `mise`, `install_ruby26_gems` and `string_ext` specs.
* *[.ai/domains/, TechnicalDeepDive.md, .github/agents/ruby-script-reviewer.agent.md]* Updated for everything above: `${CALL_UTILITY_SCRIPT}` in the path table, the `Pathname(x)` convention (and `Pathname()` in every example snippet), the starship/`GIT_CONFIG_NOSYSTEM` and `core.fsMonitor` notes in `zsh-startup.md` and `git-config.md`, the `unshallow` conversion row in the no-op guard table, the shallow-clone and batch-size rationale for `git fo` and `backfill_blobs`, the conflicting-rebase abort in the `git fo --rebase` section, the RubyGems-off convention, `CommandUtils.curl_download`, the shared git-script helper, the new `dlb`/`has-upstream` definitions, the `git fo` exit status, `GitOverrides.command_for`, and the removed shell functions.

#### Adopting these changes

* Restart the Terminal/iTerm application to reload the zsh configuration (or, to avoid a restart, reload the function definitions in the current shell: `unfunction is_shellrc_sourced; DEBUG=true load_file_if_exists ~/.shellrc;`). Terminal windows opened before the `.zlogin` fix may still carry stuck background `find` processes; closing them clears these.
* Git aliases take effect immediately (the config is symlinked). `scripts/shared/` is a new folder under `scripts/`, not `files/`, so `install-dotfiles.rb` does not need to run.
* Open a new Terminal/iTerm window for the prompt change (already covered by the restart above). The ~22 `git fsmonitor--daemon` processes started earlier keep running until stopped; to stop them now: `pkill -f 'git fsmonitor--daemon';`. If you have a repo much larger than 10-20k files, re-enable fsmonitor there with `git config --local core.fsmonitor true;`.
* `git unshallow` on a very large shallow clone (e.g. a Homebrew tap) now runs unattended for several minutes -- first with no output while the server prepares the history, then downloading a few hundred MB -- and finishes by itself; let it run. The first `all unshallow` (or `git unshallow`) after this change also converts your already-backfilled blobless clones into normal clones (a local check, no network for those repos). This is one-way: re-adding the promisor config does not restore lazy fetching for objects already present. A fresh `clone_repo_into` still starts blobless and backfills as before.
* A `git fo` that used to report success while a remote was unreachable now exits non-zero; if your own scripts or cron entries wrap `git fo`, `git upreb` or `git unshallow`, check that they handle a failure status.
* A git override script (`${PERSONAL_BIN_DIR}/<command>-<repo>.rb`) now runs without RubyGems; one that needs a gem must `require 'rubygems'` itself.
* The hourly dev-environment setup may be skipped for up to 24 hours when nothing changed; run it once with `FORCE_DEV_ENV_SETUP=1` to apply a change immediately. The direnv gem check starts after `${XDG_CACHE_HOME}/install-ruby26-gems-stamp` exists (the first load after this change creates it).
* `scripts/fresh-install-of-osx.sh` and `scripts/osx-defaults.sh` changed only in what a fresh install does (the `CALL_UTILITY_SCRIPT` hand-off, a network timeout and a merged `PlistBuddy` call): nothing to do on a machine that is already set up; applies the next time the scripts run. On a vanilla install the `.shellrc` is downloaded from GitHub, so push this change before relying on it there.

---

### 4.0.21

#### Remove the unused `eval_shellenv` and retire the `fresh-install-ruby` and `osx-defaults-ruby` branches

* *[files/--HOME--/.shellrc]* Removed `eval_shellenv`: since the Homebrew install and `brew shellenv` export moved into Ruby (`HomebrewInstall`, `MacOS.load_brew_shellenv`) nothing calls it. Anything of your own that calls it must define its own equivalent (`eval "$("$@" 2>/dev/null)"`).
* *[scripts/utilities/env_vars.rb]* A comment named `PathUtils.prepend_to_path`, which does not exist; it is `append_to_path`.
* *[TechnicalDeepDive.md, ToRevisit.md, .ai/context.md, .ai/domains/git-workflow.md, .ai/REBASE-AND-REFACTORING-METHODOLOGY.md]* The `fresh-install-ruby` branch (a full Ruby entry point) cannot work, because its `require_relative` targets only exist after the clone, so the install script stays shell up to the clone and everything after it is Ruby; the `osx-defaults-ruby` branch (a Ruby port of `osx-defaults.sh`) is dropped because `osx-defaults.sh` stays shell (its copy-paste `defaults write` catalogue is its value) and its ~640 settings cannot be verified without a real macOS. Both branches were deleted (no archive is kept) and the docs no longer treat either as live.

#### Adopting these changes

* Restart the Terminal/iTerm application to reload the zsh configuration (or, to avoid a restart, reload the function definitions in the current shell: `unfunction is_shellrc_sourced; DEBUG=true load_file_if_exists ~/.shellrc;`).

---

### 4.0.20

:white_check_mark: Tested on a vanilla macOS machine

#### Run everything `fresh-install-of-osx.sh` does after the dotfiles clone as one Ruby process (`FreshInstallPostClone`), with the shell handing over the issues it recorded

* *[scripts/utilities/fresh_install_post_clone.rb]* New `FreshInstallPostClone.run(steps_done:, start_time:)`, ported from the post-clone part of the `fresh-install-ruby` branch and wired to the modules that already exist here. In order: the stale-`.shellrc` check, scripts on `PATH` and the upstream remote of the dotfiles repo (moved here from the shell's clone step), `InstallDotfiles.run`, recompiling the zsh startup files, restoring `.shellrc` on a first install, loading the zsh configs, `HomebrewInstall.run`, `MacOS.load_brew_shellenv` and `BrewBundle.run`, the reftable migration, `Keybase.bootstrap_login`, `GpgEncrypt.bootstrap_setup`, `BootstrapRepos.run`, `PreferencesRestore.run`, the completions cache, `Cron.recron` (the cron backup is deleted only when it worked; if the run is aborted or `recron` fails the original schedule is restored), `ResurrectRepositories.run(resurrect_all: true)`, `delete_caches` and `DefaultShell.run`. The functions that exist only in zsh run through `zsh -c "source ~/.shellrc; ..."`. A failing `ShellrcCheck`, `install-dotfiles` or Homebrew install aborts; everything else is recorded and the run carries on. Two behaviors are softer than the shell was: a failing reftable migration is now recorded as an error instead of tripping the ERR trap, and a failing recompile or `.shellrc` restore is recorded as a warning. It also prints the closing summary, the manual-step reminders and exactly one notification for the whole run.
* *[scripts/fresh-install-of-osx.sh]* Shrinks from 816 to 528 lines. The script stays shell up to and including the clone; `_run_post_clone_steps` then runs `scripts/call-utility.rb --truthy FreshInstallPostClone.run --steps_done=N --start_time=EPOCH` by path (not through the `call_utility` function, which lives in the `.shellrc` that the module's first step verifies) as a child process, so the EXIT trap still runs, passing `COLUMNS` explicitly. On failure it exits with the module's status and restores cron itself only if the backup file is still there. Removed: `_install_homebrew`, `_set_default_shell`, `_resurrect_bootstrap_repos`, `_merge_ruby_issues`, the shell calls to the `.shellrc` check, `install-dotfiles.rb`, `add-upstream-git-config.rb`, recompile, cron and cache steps, and the closing summary, reminders and notification code. New `_hand_over_shell_issues` appends the warnings and errors the shell recorded before the hand-off to the issues file.
* *[scripts/utilities/logging_summary.rb, scripts/utilities/logging_state.rb]* New `Logging.adopt_issues_file` (loads what the shell wrote into the process's own collections, empties the file and makes this process the owner, whose own issues then stay in memory only) and `Logging.merge_issues_file` (merges what Ruby child processes started by a step, such as the `post_clone` commands of the tracked repos, appended and deletes the file). The file-based hand-off still exists because issues cross a process boundary in both directions (shell to Ruby, Ruby to its subprocesses); it is no longer needed for the Ruby to shell direction.
* *[scripts/utilities/step_counter.rb]* `StepCounter.new(total, start_at:)` continues numbering after steps numbered elsewhere.
* *[scripts/utilities/path_utils.rb, scripts/utilities/macos.rb]* `PathUtils.append_to_path` (appends an existing directory, given as a `Pathname` or a `String`, to the end of `PATH` so it can never shadow a command) and `MacOS.load_brew_shellenv` (evaluates `brew shellenv` in a throwaway `sh` and merges the variables into `ENV`).
* *[scripts/call-utility.rb]* `FreshInstallPostClone` added to the allow-list.
* *[.ai/domains/fresh-install.md, TechnicalDeepDive.md]* Describe the hand-off, how to add a step, the table of which step is which module, why one process rather than a `call_utility` per step, and why the issues file is still needed.
* *[spec/]* Specs for the module (order, step numbering, every fatal and non-fatal path, cron, the issues hand-off, the closing notification), `Logging.adopt_issues_file`/`merge_issues_file` including a real child process, `StepCounter`, `PathUtils.append_to_path`, `MacOS.load_brew_shellenv` and the `call_utility` path.

#### Adopting these changes

* Nothing to do on a machine that is already set up: the new code only runs from `fresh-install-of-osx.sh`, so it takes effect the next time that script runs.

---

### 4.0.19

#### Run `capture-prefs` in-process from `PreferencesRestore`, and fix the latent bugs that made that unsafe

* *[scripts/capture-prefs.rb]* `CapturePrefs.run` restores the software-update schedule and the login-item apps in an `ensure` right after each operation, instead of registering `at_exit` hooks that only fire when the whole process ends (too late in-process, and a new hook stacked on every call). The processing moved into a private `_process`; behavior from the command line is unchanged. Two bugs only an in-process caller could hit are fixed: `_exporting?`/`_importing?` cached their result with `||=`, so an import following an export in the same process was treated as an export again (it would have deleted the backup's `.plist` files and re-exported instead of importing); and the module called `nil_or_empty?`/`file?` without including `Core`, working as a script only because the CLI block's top-level `include Logging` makes them global, so as a library it raised `NoMethodError`.
* *[scripts/utilities/preferences_restore.rb]* Calls `CapturePrefs.run(operation: 'export'|'import')` directly instead of starting `capture-prefs.rb` in a subprocess. An error it raises (`Logging.error` raises) is trapped and printed, so a failing preferences step is recorded and the rest of the setup carries on; the "capture-prefs.rb not found" case is gone, the module is required. `osx-defaults.sh` stays a subprocess (it is a shell script).
* *[scripts/utilities/macos.rb, scripts/software-updates-cron.rb, .ai/domains/fresh-install.md]* Comments and docs no longer say that `capture-prefs.rb` needs a subprocess for its `at_exit` hooks; cron keeps its subprocess call, which could now be a direct `CapturePrefs.run`.
* *[spec/capture_prefs_spec.rb, spec/utilities/preferences_restore_spec.rb]* New specs for `CapturePrefs` (an import after an export in one process, no `at_exit`, restoring on every exit path including a raised error, apps handled only for an interactive import) and `PreferencesRestore` rewritten around the in-process call, including a raised error from either operation.

#### Adopting these changes

* Nothing to do on a machine that is already set up: the new code only runs from `fresh-install-of-osx.sh` and from `capture-prefs.rb` itself, so it takes effect the next time they run.


---

### 4.0.18

:white_check_mark: Tested on a vanilla macOS machine

#### Restructure the `.ai/` instruction set for on-demand loading: a short `AGENTS.md` entry point, core-plus-topic splits of the Ruby, shell and git domain files, and a periodic-review rule

* *[AGENTS.md]* Reduced to the hard rules, a task-to-domain routing table, the post-edit commands and one-line pointers for the common mistakes (the long-form examples now live in the domain files). The related-repositories notes, testing patterns and startup-performance snapshot moved to `.ai/context.md`.
* *[.ai/domains/ruby-scripting.md]* Split into a core file (dual-mode, parameters, validation, exit points, private methods, Ruby 2.6 compatibility, common mistakes) plus topic files `ruby-infrastructure.md` (Logging, `CliParser`, `EnvVars`, colors, `require` ordering, module/class structure), `ruby-shell-git-io.md` (`system()` and escaping, `GitProcessor`, UTF-8 reading, `nil_or_empty?`) and `ruby-performance-idioms.md` (memoization, frozen constants, hoisting, collection and string performance, idioms).
* *[.ai/domains/shell-scripting.md]* Split into a core file plus `shell-functions-autoload.md` (function entry points, autoload structure, `local`/`unset`, positional parameters, expansion operators) and `shell-portability-cron.md` (bash/direnv compatibility, `.envrc`, cron, `is_zsh` guards, globs, caches, shebangs, `exec` wrappers).
* *[.ai/domains/git-config.md]* Per-repo overrides, the folder-context dispatch pattern, native hooks and lifecycle management moved to the new `git-overrides.md`.
* *[.ai/instructions.md]* Reduced to the domain index (with "read when" guidance), a loading strategy, the editing rules and a condensed git-state summary. The git workflow, changelog, SSH config and markdown copy-paste rules moved to the new `git-workflow.md`, `changelog.md`, `ssh-config.md` and `markdown-blocks.md`. The Copilot/GPT tool-mapping text was removed so the instructions stay model-agnostic.
* *[.ai/README.md]* New "Context Budget" and "Periodic Review" sections: size thresholds (always-loaded total, any single domain file, `AGENTS.md`), a measuring command and a checklist for dedupe, promote/demote, cross-reference, skill-symlink and frontmatter checks, and mirroring into sibling projects.
* *[.ai/domains/comment-philosophy.md, .ai/domains/character-encoding.md]* Gained `name`/`description` frontmatter and are now loaded on demand instead of being always-on.
* *[.opencode/opencode.json, .opencode/skills/, .claude/skills, CLAUDE.md]* The always-on instruction list is `instructions.md`, `whitespace-rules.md` and `edit-checklist.md` only; every new domain file has a skill symlink; `.claude/skills` points at the same skills; `CLAUDE.md` imports `AGENTS.md`.
* *[.github/copilot-instructions.md]* The read-every-instruction-file protocol is replaced by loading only the domain files that match the task.
* *[.github/agents/, .opencode/agents/]* The reviewer agents list the core and topic files they need, and section references that moved now name their new file.
* *[.ai/context.md, .ai/REBASE-AND-REFACTORING-METHODOLOGY.md, .ai/FEATURE-PARITY-CHECKLIST.md, .ai/domains/edit-checklist.md, .ai/domains/fresh-install.md, CONTRIBUTING.md, Extras.md]* Cross-references updated to the files that now hold the referenced sections; stale `copilot-instructions.md` pointers fixed.
* *[files/--HOME--/.shellrc, scripts/add-upstream-git-config.rb, scripts/resurrect-repositories.rb]* Comment-only updates so the referenced rule files and sections are correct.

#### Adopting these changes

* No action needed for the shell configuration: the `.shellrc` change is comment-only.
* If you keep your own copy of these instruction files (for example in a fork or a sibling project such as `git-remote-gpg-encrypt`), mirror the split there, and add a `.claude/skills` symlink to `.opencode/skills` if you use Claude Code.

---

### 4.0.17

:white_check_mark: Tested on a vanilla macOS machine

#### Move the home/profiles repo cloning, the encrypted-backup readiness step and the preferences restore of `fresh-install-of-osx.sh` into Ruby (`BootstrapRepos`, `GpgEncrypt.bootstrap_setup`, `PreferencesRestore`), and show the issues recorded by Ruby steps in the script's final summary and notification

* *[scripts/utilities/bootstrap_repos.rb]* New `BootstrapRepos.run(first_install:)` replaces the shell chain in `_resurrect_bootstrap_repos`: `Keybase.bootstrap_login`, `GenerateBootstrapRepositoriesYaml.run` into `~/.bootstrap-repositories.yml`, `ResurrectRepositories.run(resurrect:)` and the early `DevEnvironment.setup_dev_environment` safety net, all as in-process module calls instead of a `resurrect-repositories.rb -r` subprocess and a `command_exists setup_dev_environment` guard. A config-generation failure skips the resurrection (the safety net still runs); every failure is recorded where it happens and `run` returns false.
* *[scripts/utilities/gpg_encrypt.rb]* New `GpgEncrypt.configured?` and `GpgEncrypt.bootstrap_setup` (the mirror of `Keybase.configured?`/`bootstrap_login`): skip when neither `ENCRYPTED_*_REPO_URL` is set or `git-gpg-encrypt-setup` is not installed, otherwise run the tool and report; false (recorded as a warning) only when it ran and failed.
* *[scripts/utilities/preferences_restore.rb]* New `PreferencesRestore.run(first_install:)` replaces the `if` ladder of the 'Restore preferences' step: `osx-defaults.sh -s`, then (on a pre-configured machine only) `capture-prefs.rb -e` to refresh the backup, then `capture-prefs.rb -i`. Both scripts still run as subprocesses, because their `at_exit` hooks must fire right after each operation. A missing script or a failing sub-step is recorded (an error for the baseline and the import, a warning for the refresh) and the next sub-step still runs; `run` returns false if any failed. The scripts are found under `${DOTFILES_DIR}/scripts` rather than through `PATH`.
* *[scripts/utilities/logging_summary.rb, scripts/utilities/env_vars.rb]* `Logging.record_warning`/`record_error` also append `<warning|error><TAB><entry>` to the file named by `_DOTFILES_ISSUES_FILE` when it is set (new memoized `EnvVars.issues_file`, nil when unset), at the moment the issue is recorded; multi-line messages are flattened and write errors are ignored. This hand-off exists only because the install script goes shell -> Ruby -> shell: a Ruby process cannot write into the shell's summary arrays and the shell cannot read a child's `Logging` state. Ruby-only scripts are unaffected.
* *[scripts/fresh-install-of-osx.sh]* `_resurrect_bootstrap_repos` is the step header plus one `call_utility --truthy BootstrapRepos.run` call (the two numbered headers it printed are now one, which also makes the declared total of 14 match the number of numbered steps), and the encrypted-backup step is one `call_utility --truthy GpgEncrypt.bootstrap_setup` call. `main()` exports `_DOTFILES_ISSUES_FILE` and empties it at start; the new `_merge_ruby_issues` folds it into `_step_warnings`/`_step_errors` right before the summary prints (and in `_cleanup_and_exit` on a fatal failure) and deletes it, so the existing colored summary and the closing notification list every issue, including those from `capture-prefs.rb`, `resurrect-repositories.rb` and the modules. The `BrewBundle`, `BootstrapRepos`, `Keybase.bootstrap_login`, `GpgEncrypt.bootstrap_setup` and `PreferencesRestore` steps add no second generic warning (`|| true`): the modules record their own.
* *[scripts/utilities/brew_bundle.rb, scripts/utilities/keybase.rb]* `BrewBundle` records its skip/failure conditions as warnings (instead of printing them), and `Keybase.bootstrap_login` records its login failure.
* *[scripts/call-utility.rb]* `BootstrapRepos`, `GpgEncrypt` and `PreferencesRestore` added to the allow-list.
* *[scripts/utilities/brew_bundle.rb, scripts/utilities/preferences_restore.rb, scripts/fresh-install-of-osx.sh]* `BrewBundle.run` and `PreferencesRestore.run` default `first_install:` to `EnvVars.first_install?` (the `FIRST_INSTALL` environment variable the script's caller exports and its children inherit), so the install script no longer computes and passes a `--first_install=...` flag at its call sites.
* *[scripts/utilities/keybase.rb]* `Keybase.bootstrap_login` takes no `first_install:` any more and is self-contained: it first asks `keybase status --json` whether an account is logged in (errors while asking are trapped and count as not logged in) and carries on if so; only otherwise does it attempt the login, starting the service first. Consequence: a pre-configured machine that is not logged in is now prompted to log in on a re-run instead of being skipped.
* *[scripts/utilities/dev_environment.rb, scripts/utilities/bootstrap_repos.rb, scripts/software-updates-cron.rb, scripts/resurrect-repositories.rb, files/--ZDOTDIR--/.aliases]* `DevEnvironment`'s `first_install:` keyword (which only picked a search depth of 3 instead of 6) is replaced by an explicit `maxdepth:` (default `DEFAULT_MAXDEPTH` = 6; `SHALLOW_MAXDEPTH` = 3). `BootstrapRepos` passes the shallow depth, since only the repos near the top exist at that point; cron, `resurrect-repositories.rb -a` and the `install_mise_versions`/`activate_all_direnv_configs`/`setup_dev_environment` shell functions no longer compute a flag and use the default depth (so the final tracked-repos pass of a first install now searches the full depth). `BootstrapRepos.run` takes no arguments and calls `Keybase.bootstrap_login` instead of its own configured-and-login check.
* *[.ai/instructions.md]* The changelog rules now say that restarting the terminal and reloading function definitions are alternatives, written as a single adoption step, never "restart, then reload".
* *[TechnicalDeepDive.md]* Section 13 no longer implies the whole install script is untouched by Ruby: a new subsection lists which post-clone steps are Ruby modules, what deliberately stays shell and why, and why the issues hand-off file exists; the `fresh-install-ruby` note says its post-clone steps were backported.
* *[.ai/domains/fresh-install.md]* The new modules are listed, and a new section describes the issues hand-off and why it is only needed across the shell/Ruby boundary.
* *[spec/]* Specs for `BootstrapRepos`, `GpgEncrypt`, `PreferencesRestore`, the file hand-off, `EnvVars.issues_file` (including memoization), the newly recorded warnings and the `call_utility` paths.

#### Adopting these changes

* Restart the Terminal/iTerm application to reload the zsh configuration (or, to avoid a restart, reload the function definitions in the current shell: `unfunction is_aliases_sourced; DEBUG=true load_file_if_exists ${ZDOTDIR}/.aliases;`).
* Anything of your own (for example scripts in `${PERSONAL_BIN_DIR}`) that calls `DevEnvironment.setup_dev_environment`, `install_mise_versions` or `activate_all_direnv_configs` with `first_install:` must pass `maxdepth:` instead.
* The install-script changes need no action on a machine that is already set up: they take effect the next time `fresh-install-of-osx.sh` runs.

---

### 4.0.16

#### Move the Keybase login step, the default-shell step, the bootstrap-repositories config generation, the Homebrew install and the stale-`.shellrc` check of `fresh-install-of-osx.sh` into Ruby (`Keybase.bootstrap_login`, `DefaultShell`, `GenerateBootstrapRepositoriesYaml`, `HomebrewInstall`, `ShellrcCheck`)

* *[scripts/utilities/keybase.rb]* New `Keybase.configured?` and `Keybase.bootstrap_login(first_install:)` hold the whole 'Setup Keybase' decision tree (not configured, not installed, already logged in, pre-configured machine, first-time login) that was shell `if`/`elif` in the script. `Keybase.ensure_logged_in` gains `start_service:` and the new `ensure_service_running` (fix the ownership of `~/Library/Application Support/Google` if needed, launch the app hidden, poll for the service), replacing the shell `_ensure_keybase_logged_in` helper.
* *[scripts/utilities/default_shell.rb]* New `DefaultShell.run`: `/etc/shells` registration and `chsh` to Homebrew zsh, with the checks re-run on every call and every failure recorded in the summary (replacing the shell `grep`/`tee`/`dscl | awk` pipeline).
* *[scripts/generate-bootstrap-repositories-yaml.rb -> scripts/utilities/generate_bootstrap_repositories_yaml.rb]* Only `fresh-install-of-osx.sh` ever ran this script, so it is now a plain module (`GenerateBootstrapRepositoriesYaml.run(output_file:)`, no standalone CLI, wrapped in `Logging.run_script`) and the shell calls it with `call_utility --truthy GenerateBootstrapRepositoriesYaml.run --output_file=...`. References in `TechnicalDeepDive.md` and `custom.gitignore` updated; new spec covers the Keybase/encrypted precedence and omitted repos.
* *[scripts/utilities/homebrew_install.rb]* New `HomebrewInstall.run`: skips when `${HOMEBREW_PREFIX}/bin/brew` exists, otherwise creates and takes ownership of the prefix directories, downloads the installer (cache-busting timestamp; `curl_opts` adds the retry flags while `~/.curlrc` is not linked or `CURL_RETRY_OPTS` is set, and the cache-bust headers when `CACHE_BUST_HEADERS` is set) and runs it with `NONINTERACTIVE=1`; the temp file is removed in an `ensure`. Every failure is recorded and returns false. `_install_homebrew` in the shell keeps only the fatal-on-failure check and `eval_shellenv` (a subprocess cannot export `brew shellenv` into the running script). `EnvVars.curl_retry_opts?` added.
* *[scripts/utilities/shellrc_check.rb]* New `ShellrcCheck.matches_repo?`: on a first install, compares the curl-downloaded `~/.shellrc` with the repo copy and, when they differ (GitHub's raw cache is stale), prints the diff head and the recovery steps and returns false. The shell runs it through `scripts/call-utility.rb` directly rather than the `call_utility` function, because that function lives in the possibly stale `.shellrc`.
* *[scripts/call-utility.rb]* `DefaultShell`, `GenerateBootstrapRepositoriesYaml`, `HomebrewInstall` and `ShellrcCheck` added to the allow-list.
* *[scripts/fresh-install-of-osx.sh]* `_ensure_keybase_logged_in` is removed; the Keybase step is one `call_utility --truthy Keybase.bootstrap_login` call, the repository-resurrection step calls `Keybase.ensure_logged_in --start_service=true`, and `_set_default_shell` shrinks to the step header plus `call_utility --truthy DefaultShell.run`. The script stays a shell script; only these logical chunks moved.
* *[spec/utilities/keybase_spec.rb, spec/utilities/default_shell_spec.rb, spec/utilities/homebrew_install_spec.rb, spec/utilities/shellrc_check_spec.rb, spec/call_utility_spec.rb]* Specs for every branch of the new methods.

#### Adopting these changes

* Nothing to do on a machine that is already set up: the new code only runs from `fresh-install-of-osx.sh`, so it takes effect the next time that script runs.

---

### 4.0.15

#### Fix the `FIRST_INSTALL` base-section cut of the Brewfile and move the Brewfile install (base section, background full install, Keybase symlink safety net) out of `fresh-install-of-osx.sh` into Ruby (`BrewBundle`); add `ToRevisit.md`

* *[scripts/utilities/brew_bundle.rb]* New `BrewBundle.run(first_install:)`, the orchestration that used to be 70 lines of shell. On a vanilla macOS it installs only the base section of the Brewfile first (everything above the `# FIRST_INSTALL:` line, fed to `brew bundle install --file=-`) and then starts the whole Brewfile in a detached background job, logging to `~/Downloads/brew-bundle-full-install.log`; on a pre-configured machine it runs the usual check-then-install against the whole Brewfile. It uses the brew in `${HOMEBREW_PREFIX}/bin` (Homebrew may not be on `PATH` yet), links the Keybase command-line tools as a safety net, and returns `false` -- without aborting anything -- when brew or the Brewfile is unusable or `brew bundle` reports errors; a Brewfile without the sentinel is installed whole, with a warning.
* *[scripts/utilities/brew.rb]* `Brew` gains the pure pieces: `base_brewfile_content` (the lines above the sentinel comment, or nil), `bundle_in_background`, and `sync_bundle` now accepts `brew_bin:` and `brewfile_content:` (the cron and `bupc` calls are unchanged). The header comment describes the extra consumer. The cut exists once, in Ruby. The old shell cut (`sed "/^[^#].*FIRST_INSTALL/q"`) skipped comment lines, but the only `FIRST_INSTALL` marker in the Brewfile is a sentinel *comment*, so it never matched and the "base section" was the whole Brewfile -- the split between the bare essentials and the background install was a silent no-op. The cut now removes everything from the `# FIRST_INSTALL:` line down, leaving the 25 formulae and 3 casks above it.
* *[scripts/utilities/keybase.rb]* New `Keybase.link_cli_into(bin_dir)`: symlinks `keybase` and `git-remote-keybase` from `Keybase.app` into the Homebrew `bin`, a no-op when the app is absent (the cask hook only runs when `brew bundle` actually reinstalls the cask).
* *[scripts/call-utility.rb]* `BrewBundle` added to the allow-list, so shell code can call it through `call_utility`.
* *[scripts/fresh-install-of-osx.sh]* The Brewfile block in `_install_homebrew` (the base-section `sed`, the check-then-install, the Keybase links, and the `trap - ERR` / `&|` / `trap` handling of the background job) is replaced by one call: `call_utility --truthy BrewBundle.run "--first_install=${first_install_flag}" || _record_warning ...` (net 53 lines shorter). It runs after the repository is cloned and `install-dotfiles.rb` has linked `~/Brewfile`, like the other Ruby scripts this script already calls.
* *[files/--HOME--/Brewfile, .ai/domains/fresh-install.md, spec/brewfile_spec.rb]* The Brewfile comment notes that the `# FIRST_INSTALL:` prefix is load-bearing, the Brewfile-truncation doc describes the sentinel format, the pitfall and the Ruby implementation, and `spec/brewfile_spec.rb` fails if the sentinel is missing, duplicated or no longer splits the file (checked through `Brew.base_brewfile_content`).
* *[spec/utilities/brew_bundle_spec.rb, spec/utilities/brew_spec.rb, spec/utilities/keybase_spec.rb, spec/call_utility_spec.rb]* Specs for the orchestration (first install, pre-configured, every failure path), the sentinel cut (including UTF-8 and look-alike mentions of `FIRST_INSTALL`), the detached background job, the Keybase links and the `--truthy` call through `call-utility`.
* *[.rubocop.yml, scripts/utilities/brew.rb, scripts/utilities/profiles_repo.rb, spec/utilities/*_spec.rb]* Made the `Lint` workflow's rubocop step pass again. `rufo` (the repo formatter) and rubocop disagreed on chained-call indentation, so `Layout/MultilineMethodCallIndentation`, `Layout/BeginEndAlignment` and `Layout/FirstArgumentIndentation` are disabled in `.rubocop.yml` and left to `rufo`; the specs are re-formatted with `rufo`. Also fixed `Brew.bundle_in_background` (required `log:` keyword now precedes the optional `brew_bin:`), an unused `pruned_count` assignment in `ProfilesRepo`, and a multiline array literal in `launch_services_spec.rb` that `rufo` and rubocop could not agree on (now built from named `let`s).
* *[.ai/instructions.md]* The changelog rule for fresh-install changes now advises a re-run only when it actually repairs or updates an already-set-up machine; otherwise the entry says the change applies the next time the script runs.
* *[ToRevisit.md, README.md]* New `ToRevisit.md`: a record of evaluations that were parked, with findings, decisions and revisit triggers -- zerobrew (formulae-only client; no non-binary casks, no Brewfile DSL, no `HOMEBREW_BUNDLE_FILE`), stout (the full original proposal and the outcome of Homebrew/brew#23652, closed as not planned), the unmerged `deja` branch (full diff preserved) and the postponed decisions. Linked from the README documentation list.

#### Adopting these changes

* Nothing to do on a machine that is already set up: the new code only runs from `fresh-install-of-osx.sh`, so it takes effect the next time that script runs (a vanilla macOS install, or a deliberate re-run); the hourly update job and `bupc` behave as before. Keep a single `# FIRST_INSTALL:` comment line in your own Brewfile to mark the end of the base section. No shell function or startup file changed.

---

### 4.0.14

#### Move the mise/direnv developer-environment setup out of `GitWorkspace` into `Mise`, `Direnv` and `DevEnvironment`; move git housekeeping, pack-size reporting, and the outdated-cask check into `GitProcessor`/`Brew`; drop the redundant hourly repo-aliases regeneration; fix the swapped ahead/behind counts in the starship prompt when a branch has diverged; share the step counter and notification summary between scripts; make `Cron.recron` report success and keep the cron backup when it fails; make a failing preferences baseline, preferences import or `/etc/shells` update non-fatal in `fresh-install-of-osx.sh`; add specs

* *[scripts/utilities/mise.rb]* New `Mise` module of thin command wrappers (same spirit as `Brew`: no iteration, no progress logging): `available?`, `config?(dir)` (the list of tool-version filenames moved here from `GitWorkspace::MISE_CONFIG_FILES`), `trust(dir)` (captured, yields on failure) and `install(dir)` (streamed; returns the exit status).
* *[scripts/utilities/direnv.rb]* New `Direnv` module: `available?`, `envrc?(dir)` and `activate(dir)` (`direnv allow` followed, only if it succeeded, by `direnv exec <dir> true`).
* *[scripts/utilities/dev_environment.rb]* New `DevEnvironment` module owning the per-directory loops, progress logging and orchestration formerly in `GitWorkspace`: `install_mise_versions`, `activate_all_direnv_configs`, `setup_dev_environment` and `collect_ancestor_dirs`. Behavior is unchanged, including collecting the ancestor directories once and sharing them between both operations.
* *[scripts/utilities/git_workspace.rb]* No longer contains any mise/direnv code; it keeps repo discovery, status/update reporting for the tracked repos and the repo-aliases cache. `collect_ancestors` (previously private `_collect_ancestors`) is now public because `DevEnvironment` and `regenerate_repo_aliases` both use it. `update_repo` now delegates the stage-and-commit work to `GitProcessor#commit_all` and keeps only the step header and the "not a git repo" guard.
* *[scripts/utilities/git_processor.rb]* New `GitProcessor#commit_all(paths: nil)`: clears the stale index/commit-graph locks and local hooks, stages the given paths (default: the whole repo) and runs `smart_commit`.
* *[scripts/utilities/git_maintenance.rb, scripts/utilities/git_processor.rb]* New `GitProcessor::Maintenance` mixin (alongside `Recreate`) holding the repository housekeeping operations moved out of `git_processor.rb` unchanged: `compress`, `build_commit_graph`, `delete_index_lock`, `delete_commit_graph_lock`, `delete_hooks_dir` and `bundle_create`. It also now owns the pack-size reporting as `pack_size_human` and `pack_size_mb` (see the `PathUtils` bullet).
* *[scripts/utilities/path_utils.rb, scripts/utilities/profiles_repo.rb]* `PathUtils.git_repo_size_mb`/`git_repo_size_human` (git-specific, used only by `ProfilesRepo.check_size_limit`) are replaced by `GitProcessor#pack_size_mb`/`#pack_size_human`, which build on the processor's own `git -C <dir>` and pass `GIT_SIZE_QUIET` to the child only. `ProfilesRepo.capture_and_commit` now uses `GitProcessor#commit_all` instead of repeating the lock/hook cleanup, stage and commit sequence.
* *[scripts/utilities/brew.rb, scripts/utilities/macos.rb, scripts/software-updates-cron.rb]* `MacOS.check_and_notify_outdated_apps` (purely a `brew outdated --greedy` wrapper) is replaced by `Brew.outdated_greedy`, which only returns the list of outdated packages; the cron step logs the warning and returns the summary text, consistent with `Brew`'s "never logs" rule.
* *[scripts/software-updates-cron.rb]* Removed the hourly "Regenerate repo aliases" step: cron never clones repositories, `.aliases` already rebuilds the cache at shell start whenever it is older than `PROJECTS_BASE_DIR`, and `resurrect-repositories.rb -a` (which `fresh-install-of-osx.sh` runs) regenerates it after cloning. The step count is reduced accordingly.
* *[files/--ZDOTDIR--/.aliases, files/--HOME--/.shellrc, scripts/call-utility.rb, scripts/software-updates-cron.rb, scripts/resurrect-repositories.rb]* Callers switched from `GitWorkspace.install_mise_versions`/`activate_all_direnv_configs`/`setup_dev_environment` to the `DevEnvironment` equivalents; `DevEnvironment` is added to `call-utility.rb`'s allow-list (`GitWorkspace` stays for `status_all_repos`, `update_all_repos` and `regenerate_repo_aliases`).
* *[scripts/utilities/step_counter.rb, scripts/software-updates-cron.rb]* New `StepCounter` class (`next_prefix`, `step(title, header) { ... }`) producing the purple `[Step N of TOTAL]` progress label. `software-updates-cron.rb` uses it instead of its own `@current_step`/`@total_steps` bookkeeping, so other multi-step scripts can number their steps the same way.
* *[scripts/utilities/logging_summary.rb, scripts/software-updates-cron.rb]* New `Logging.issue_summary_parts` returns the "N error(s): ..." and "N warning(s): ..." notification entries (errors first, empty when nothing was recorded); the cron script's inline copy of that logic is replaced by it.
* *[scripts/utilities/cron.rb]* `Cron.recron` now returns `false` when a schedule was found but could not be loaded into the system crontab and `true` otherwise (previously its value was whatever `Logging.run_script` returned, which is `nil` when called from another script). `with_cron_suspended` only deletes the backup file when that reinstall succeeded; on failure it warns and keeps the backup, the only remaining copy of the original schedule.
* *[spec/utilities/mise_spec.rb, spec/utilities/direnv_spec.rb, spec/utilities/dev_environment_spec.rb, spec/utilities/git_maintenance_spec.rb, spec/utilities/git_workspace_spec.rb, spec/utilities/profiles_repo_spec.rb, spec/utilities/brew_spec.rb, spec/utilities/launch_services_spec.rb, spec/utilities/git_processor_spec.rb, spec/call_utility_spec.rb, spec/utilities/step_counter_spec.rb, spec/utilities/logging_spec.rb, spec/utilities/cron_spec.rb]* Specs for the new modules, `commit_all` and `Brew.outdated_greedy`, plus new coverage for previously untested code: repo discovery, ancestor collection, status/update and the aliases cache in `GitWorkspace`; `ProfilesRepo`; and `LaunchServices` export/import. The `call-utility` spec targets `DevEnvironment`. Also specs for `StepCounter`, `Logging.issue_summary_parts`, `Cron.recron` (loaded, failed, `crontab.txt` fallback, nothing to load) and `with_cron_suspended` (backup removed, kept on failure, restored on an exception).
* *[.ai/domains/ruby-scripting.md, scripts/utilities/logging.rb, scripts/utilities/collection_processor.rb]* Documentation and comments updated to the new module names; the new modules are listed among the files following the utility-file section layout, and the `check_size_limit` example uses `GitProcessor#pack_size_*`. `AGENTS.md` lists `git_maintenance.rb`. The dual-mode template's CLI block now shows the `Logging.run_script { ... }` form every script uses (depth tracking, start banner and final summary), the key rules describe it, and a new rule covers long procedural scripts (body in `run` returning a boolean, `at_exit`/`exit`/notification kept in the CLI block) plus the shared `StepCounter` and `Logging.issue_summary_parts` helpers.
* *[files/--XDG_CONFIG_HOME--/starship.toml]* The `[git_status]` `diverged` format interpolated `${ahead_count}` after `⇣` and `${behind_count}` after `⇡`, so a branch ahead by 2 and behind by 1 showed `⇣2⇡1` instead of `⇣1⇡2`. It now renders `⇣${behind_count}⇡${ahead_count}` (incoming, then outgoing); the `ahead` and `behind` formats were already correct.
* *[scripts/fresh-install-of-osx.sh]* A failing `osx-defaults.sh -s`, `capture-prefs.rb -i` or `sudo tee -a /etc/shells` (the default-shell step) no longer aborts the whole install through the `ERR` trap: each is now wrapped in an `if` and recorded with `_record_error` (the message says what to do manually), so the remaining steps still run and the failure shows up in the final summary and notification.

#### Adopting these changes

* Restart the Terminal/iTerm application to reload the zsh configuration, then reload the function definitions: `unfunction is_aliases_sourced; DEBUG=true load_file_if_exists ${ZDOTDIR}/.aliases;`
* Anything of your own (for example scripts in `${PERSONAL_BIN_DIR}`) that calls `GitWorkspace.install_mise_versions`, `GitWorkspace.activate_all_direnv_configs` or `GitWorkspace.setup_dev_environment` must call the `DevEnvironment` method of the same name instead.
* Re-run `./fresh-install-of-osx.sh;` (it is idempotent) to pick up the more forgiving preference and default-shell steps.

---

### 4.0.13

#### Evaluate `.envrc` files right after `direnv allow`, back up and restore default-app handlers, expose `branch` in the repositories YAML, remove the unused `SKIP_POST_CLONE_MAINTENANCE` opt-out

* *[scripts/utilities/git_workspace.rb, files/--ZDOTDIR--/.aliases, scripts/utilities/collection_processor.rb]* `allow_all_direnv_configs` is renamed `activate_all_direnv_configs` (Ruby method, shell wrapper, `Logging.run_script` label, progress messages and comments) because it now does two things per directory: `direnv allow <dir>` followed (only if that succeeded) by `direnv exec <dir> true`. `direnv allow` merely records trust and never evaluates the `.envrc`; the shell hook does that on the next interactive `cd`, so side effects such as the profile symlinks the browser-profiles `.envrc` creates under `~/Library/Application Support` were missing after a fresh install until the user manually `cd`'d into `${PERSONAL_PROFILES_DIR}`. `direnv exec` evaluates the `.envrc` immediately, with no TTY or hook needed. Every caller (`setup_dev_environment`, the early safety-net call in `fresh-install-of-osx.sh`, `resurrect-repositories.rb -a`, `software-updates-cron.rb`) picks this up, so all `.envrc` files are re-evaluated on every run, including cron runs.
* *[scripts/utilities/launch_services.rb]* New `LaunchServices` module that exports and imports the default-application handlers (default browser, mail client, URL schemes, file types) held in the `LSHandlers` array of `com.apple.LaunchServices/com.apple.launchservices.secure`. Export drops the volatile `LSHandlerModificationDate` so an unchanged setup produces no git diff. Import merges entry-by-entry (identity is the content type, content tag or URL scheme, compared case-insensitively) so unrelated handlers already on the machine are kept, writes the result with `defaults import`, and restarts `lsd`. Writing the preference directly avoids the interactive "make this your default browser?" confirmation (previously shown the first time Zen Twilight started on a vanilla OS).
* *[scripts/capture-prefs.rb, scripts/data/capture-prefs-denied-list.txt]* Export and import now also sync the handlers to/from `default-app-handlers.plist` in the defaults backup folder via `LaunchServices`. `default-app-handlers` (the file's base name, not a defaults domain) and `com.apple.launchservices.secure` (the real domain, which must be merged rather than replaced) are on the denied list, so the per-domain loop and `capture-prefs.rb -f` can never `defaults import` them.
* *[scripts/resurrect-repositories.rb, Extras.md]* The repositories YAML accepts an optional `branch` key (a non-empty string) -- the branch to clone, passed as `clone_repo_into`'s optional third argument. `RepositoryConfig#clone_options` returns the keyword arguments for `GitProcessor.clone_repo_into` (`branch`, `bundle`, `post_checkout_hook`); both the primary clone and every `other_remotes` fallback clone use it. The other `clone_repo_into` arguments (`bundle`, `post_checkout`) were already exposed. `-g` (generate) still does not emit `branch`, consistent with its existing handling of `post_checkout`/`post_clone`.
* *[files/--HOME--/.shellrc, scripts/utilities/git_processor.rb, spec/utilities/git_processor_spec.rb]* Removed the `SKIP_POST_CLONE_MAINTENANCE` opt-out from `clone_repo_into` and the matching `skip_maintenance:` parameter of `GitProcessor.clone_repo_into`; no caller on either a vanilla or a pre-configured OS ever used it. The post-clone maintenance block now only checks that `git-maintain` and the `siu` alias are available.
* *[spec/utilities/launch_services_spec.rb, spec/resurrect_repositories_spec.rb]* Specs for the handler merge logic, and for `branch` validation, `to_h` round-tripping and `clone_options`.

#### Adopting these changes

* Restart the Terminal/iTerm application to reload the zsh configuration, then reload the function definitions: `unfunction is_aliases_sourced; DEBUG=true load_file_if_exists ${ZDOTDIR}/.aliases;`
* Run `activate_all_direnv_configs;` (previously `allow_all_direnv_configs`) to allow and evaluate every `.envrc` now.
* Run `capture-prefs.rb -e;` once on the machine whose default apps you want to carry over, so `default-app-handlers.plist` is committed to your defaults backup; later `capture-prefs.rb -i;` runs apply it (the apps, e.g. Zen, must be installed first; a restart of the affected apps may be needed).

---

### 4.0.12

#### Consolidate custom git commands: fold `backfill-blobs` into `unshallow`, `pull-safe` into `fo --rebase`, inline `kill-process-tree` into `with-retry`, merge `oldest-branch` into `recent-branch`, drop `compress`

* *[scripts/git-unshallow]* Absorbed `git backfill-blobs` as an internal `backfill_blobs` function (chunked, `with-retry`-wrapped backfill, no-op guards unchanged). `unshallow` was its only caller, so the separate command is gone. The full-clone guard now uses the `is-shallow` alias instead of repeating the raw `rev-parse --is-shallow-repository` check.
* *[scripts/git-backfill-blobs]* Deleted (see `git-unshallow`).
* *[scripts/git-with-retry]* Absorbed `git kill-process-tree` as an internal `kill_tree` function (children first, then the process); `with-retry` was its only caller.
* *[scripts/git-kill-process-tree]* Deleted (see `git-with-retry`).
* *[scripts/git-fo]* Absorbed `git pull-safe` as `git fo --rebase [<dir>]`: after the normal fetch, rebases onto `@{u}` only if the tree is clean (non-zero exit otherwise), falling back to a hard reset when histories share no ancestor and `pull.allowResetOnDivergedHistory` is set locally. Plain `git fo` is unchanged (fetch only).
* *[scripts/git-pull-safe]* Deleted (see `git-fo`).
* *[scripts/software-updates-cron.rb, scripts/generate-bootstrap-repositories-yaml.rb, scripts/run-all.rb, scripts/utilities/git_commands.rb, spec/utilities/git_commands_spec.rb]* Callsites switched from `git pull-safe` to `git fo --rebase`.
* *[files/--XDG_CONFIG_HOME--/git/config]* `oldest-branch` was a verbatim copy of `recent-branch` with the sort reversed; it is now `git recent-branch --oldest [<refbranch> [<count>]]` and the duplicate alias is removed. `compress` (`rfc && cc`) is removed: it was equivalent to `git cc --expire=now` (a second reflog expiry inside `cc` after `rfc` already expired everything is a no-op, so any `--expire` forwarded through `compress` could never take effect). The external-command list comment is updated.
* *[scripts/utilities/git_processor.rb]* `GitProcessor#compress` runs `git cc --expire=now` instead of the removed `compress` alias; `GitProcessor#pull` runs `git fo --rebase` instead of `git pull-safe`; comments updated to match.
* *[KeybaseMigration.md, Extras.md]* `pull-safe` references now point to `git fo --rebase`.
* *[.ai/domains/git-config.md]* Updated the external-command list, the `recent-branch` argument table, the `unshallow` documentation (now one command with an internal backfill step), and replaced the `compress` section with a note that `git cc --expire=now` covers it.

#### Adopting these changes

* Use `git recent-branch --oldest` where you used `git oldest-branch`, `git cc --expire=now` where you used `git compress`, and `git fo --rebase` where you used `git pull-safe` (including any personal scripts or `repositories-*.yml` `post_clone` entries).

---

### 4.0.11

:white_check_mark: Tested on a vanilla macOS machine

#### Cut first-command lag: no forks per prompt for the git size and iTerm2 marks, and reuse the instant prompt for the first real prompt

* *[files/--XDG_CONFIG_HOME--/starship.toml]* The repo-size segment and the iTerm2 prompt marks A/B are now starship `env_var` modules (`GIT_SIZE`, `ITERM2_MARK_A`, `ITERM2_MARK_B`) instead of `custom` modules. Every `custom` module forked `sh` for its `when` and again for its `command` on every prompt (the size segment alone cost about 55 ms, `git` + `awk` included); rendered prompts are byte-identical to before in and outside iTerm2, in and outside a git repo.
* *[files/--ZDOTDIR--/.zshrc]* New `_prompt_git_size` precmd hook feeds the `GIT_SIZE` segment. `size-pack` can only change when a pack file is added or removed, which always changes the mtime of `.git/objects/pack`, so the hook reads that mtime with the `zsh/stat` `zstat` builtin (no fork) and re-runs `git count-objects` only when it changes; a cached prompt costs about 0.05 ms instead of an 18 ms git call. The variable is unset outside a repo, which hides the segment. It is also called once before `ftl-prompt` so the instant prompt shows the size.
* *[files/--ZDOTDIR--/.zshrc]* The iTerm2 block exports `_STARSHIP_ITERM2_MARK_A` / `_STARSHIP_ITERM2_MARK_B` (replacing the `PROMPT_INITIALIZED` flag the old `custom` segments checked) only after `.zshrc` has finished loading and only inside iTerm2, so no marks appear in other terminals or during initialization.
* *[files/--ZDOTDIR--/.zshrc]* `ftl-prompt` expands `PS1` (one starship run) to draw the instant prompt and, by design, again for the first real prompt (a second run, 60-100 ms in a large git repo). `_ftl_prompt_expand` is overridden to keep the first result, the first real prompt shows that copy (with the iTerm2 marks rendered into it, so mark counts are unchanged), and a one-shot `zle-line-init` hook restores the live `PS1` once it is painted. The kept string is expanded by `prompt_subst` without re-scanning its result, so characters such as `$` or a backtick in a path are not re-evaluated. If a `starship-ftl` update renames or reshapes `_ftl_prompt_expand` the override simply stops applying and the first prompt runs starship twice again, as before.
* *[files/--HOME--/.shellrc]* Comment on `iterm2_mark_prompt_start` updated to describe the new `env_var` segment.
* Measured with `zsh-bench` in a 10,000-file repo (shell started inside the repo): `first_command_lag_ms` about 320 -> about 220, `command_lag_ms` about 158 -> about 147; `input_lag_ms` and `exit_time_ms` unchanged within noise.

#### Adopting these changes

* Run `delete_caches` so no stale `.zwc` bytecode for `.zshrc` is loaded, then quit and restart the Terminal/iTerm application (`.zshrc` and `starship.toml` changed).

---

### 4.0.10

:white_check_mark: Tested on a vanilla macOS machine

#### Fix Logging state sharing and `Core.stream_command` exit status; split the largest utilities; add specs

* *[scripts/utilities/core.rb]* `require 'English'` so `$CHILD_STATUS` exists: `Core.stream_command` always returned 0 before (it also fed the status message in `run-all.rb` and the `mise install` result in `GitWorkspace`). `mark_updated!` now requires `fileutils` lazily.
* *[scripts/utilities/env_vars.rb]* Added `EnvVars::UPSTREAM_GH_USERNAME` (default `vraravam`, mirrors the `.shellrc` export) so Ruby callers cannot hit a `NameError`.
* *[scripts/utilities/logging.rb, scripts/utilities/logging_state.rb]* All mutable Logging state (warnings, errors, current section, script name, step timers, caches) now lives in one process-wide `Logging::State` returned by `Logging#state`. Previously these were instance variables, so a bare `record_warning` after `include Logging` was invisible to `Logging.print_script_summary` (and vice versa); bare and `Logging.`-qualified calls now behave identically. `Logging.state.reset!` is available for specs.
* *[scripts/utilities/logging.rb, scripts/utilities/logging_summary.rb, scripts/utilities/logging_sinks.rb]* Split the 938-line `Logging` module: `Logging::Summary` (script/step timing, deferred warnings and errors, summaries) and `Logging::Sinks` (`LOG_LEVEL` filtering, `LOG_FILE` text/JSON sink and rotation) are mixed in; the public API is unchanged. `json`, `time` and `fileutils` are required only when file logging is actually used.
* *[scripts/utilities/git_processor.rb, scripts/utilities/git_recreate.rb, scripts/utilities/git_url_parser.rb]* Moved the destructive recreate workflow (`verify_and_recreate_local_repo`, `verify_pre_recreation` and helpers) into `GitProcessor::Recreate` and `GitProcessor::GitUrlParser` into their own files; `GitProcessor` keeps the everyday queries and mutations. New `GitProcessor#config_bool`, `#local_branches`, `#same_content_as?` and `#commit_count(range:)`.
* *[scripts/utilities/git_commands.rb]* No longer calls `Open3` directly: `pull` and `upreb` use the new `GitProcessor` methods above.
* *[scripts/utilities/env_lite.rb, scripts/utilities/core.rb, scripts/utilities/colorizable.rb, scripts/utilities/env_vars.rb, scripts/utilities/git_hooks.rb, scripts/utilities/git_overrides.rb]* New dependency-free `EnvLite` for the layers beneath `EnvVars` (`Core`, `Colorizable`), replacing their ad-hoc `ENV.fetch` workarounds; `EnvVars` gained `log_file`, `log_level`, `log_format`, `log_script_name`, `rubylib` and `script_depth=` so `Logging`, `GitHooks` and `GitOverrides` no longer read or write `ENV` directly.
* *[scripts/utilities/env_vars.rb]* Every path constant is built with the one `_fetch_pathname` helper (also treats a blank value as unset); `HOMEBREW_PREFIX` derives the architecture from `RbConfig` instead of forking `uname -m`.
* *[scripts/utilities/path_utils.rb]* `git_repo_size_mb` delegates to `git_repo_size_human`; `GIT_SIZE_QUIET` is passed to the child process only instead of being set (and possibly leaked on an exception) in this process's `ENV`.
* *[scripts/utilities/command_utils.rb, scripts/resurrect-repositories.rb, scripts/add-upstream-git-config.rb, scripts/utilities/antidote.rb, scripts/utilities/collection_processor.rb]* New `CommandUtils.check_status_or_record(stdout, stderr, status, message, severity:)` replaces the repeated `check_status { record_warning/record_error }` blocks (and their "Flay similarity is intentional" comments).
* *[scripts/resurrect-repositories.rb]* `_resurrect_each` (about 150 lines) is split into `_clone_with_fallback`, `_verify_origin`, `_sync_other_remotes`, `_fetch_all_remotes` and `_run_post_clone_commands`, and `RepositoryConfig.from_hash` validates optional fields through one `_invalid_field` helper; behavior and output are unchanged. An `origin` that differs from the configuration is still a fatal error for that repo, but when it equals one of the `other_remotes` URLs (the state an earlier fallback clone leaves behind) the message now says so and how to resolve it. `RepositoryConfig` includes `Core` explicitly.
* *[scripts/software-updates-cron.rb]* Reads `Logging.step_errors` / `Logging.step_warnings` instead of `instance_variable_get`.
* *[files/--HOME--/.shellrc, files/--ZDOTDIR--/.zshrc]* Replaced standalone `[[ ... ]] && x=...` clamps (and the `NOUNSET` save/restore) with explicit `if` blocks per the `&&`-under-`set -e` rule. Full interactive startup is unchanged (median about 64 ms vs 66 ms, interleaved runs).
* *[spec/]* New specs for `Logging` (shared state, summaries, steps, level filtering, file sink and rotation), `CommandUtils`, `PathUtils`, `EnvLite`, `CollectionProcessor`, `Cron` (crontab validation incl. UTF-8 under a US-ASCII default encoding, backup pruning), `ResurrectRepositories` (`RepositoryConfig`, env-var expansion, clone/fallback/verify/remote-sync flow), the new `GitProcessor` methods, `Core.stream_command` and `EnvVars::UPSTREAM_GH_USERNAME`; `spec/utf8_file_reads_spec.rb` fails when any script reads a file without an explicit UTF-8 encoding (suite grows from 220 to 326 examples).
* *[.ai/domains/logging-conventions.md, .ai/domains/ruby-scripting.md, .ai/domains/shell-scripting.md, AGENTS.md]* Documented the shared `Logging::State`, the `logging*.rb` layout, `check_status_or_record`, where `ENV` may be read (`EnvVars` / `EnvLite`), the UTF-8 read spec and the per-command `require` cost guidance.

#### Adopting these changes

* Run `delete_caches` so no stale `.zwc` bytecode from `.shellrc`/`.zshrc` is loaded, then quit and restart the Terminal/iTerm application.

---

### 4.0.9

:white_check_mark: Tested on a vanilla macOS machine

#### Convert shell commands to Ruby where it gives cleaner logging, depth handling and cron bracketing

* *[scripts/resurrect-repositories.rb, files/--ZDOTDIR--/.aliases, scripts/fresh-install-of-osx.sh]* New `-a`/`--all` mode (`ResurrectRepositories.run(resurrect_all: true)`) resurrects every `repositories-*.yml` catalogue in `PERSONAL_CONFIGS_DIR`, lists the catalogues that failed in one warning, then runs `GitWorkspace.setup_dev_environment` and `regenerate_repo_aliases`. This replaces the hand-rolled `resurrect_tracked_repos` shell function (removed); `fresh-install-of-osx.sh` now calls `resurrect-repositories.rb -a` directly. `_run_resurrect` now returns whether that one file had failures/warnings, so multi-file callers can attribute them.
* *[scripts/brew-update-cleanup.rb, scripts/utilities/brew.rb, scripts/software-updates-cron.rb, files/--ZDOTDIR--/.aliases]* The `bupc` shell function is now `alias bupc='brew-update-cleanup.rb'` (same 4 keystrokes; `bcg`/`bcug` unchanged). The `Brew` module (`update`, `sync_bundle`, `cleanup`, `upgrade`) holds the brew steps shared with the hourly cron job, which now calls it instead of duplicating the commands; every method is a plain subprocess with no TTY or login-shell assumption, so cron behaviour is unchanged.
* *[scripts/capture-prefs.rb, files/--ZDOTDIR--/.aliases]* `find_and_append_prefs` (shell function and alias) is removed; use `capture-prefs.rb -f <search-string>` instead (`CapturePrefs.find_and_append`). Behaviour is the same (domain-name match, denied-list warning, case-insensitive sort and dedupe of the allowed list), and it no longer needs `.shellrc`. The data-file paths are now `Pathname` constants (`ALLOWED_LIST_FILE`, `DENIED_LIST_FILE`, `EXCLUDED_KEYS_FILE`).
* *[scripts/install-ruby26-gems.rb, .envrc, .mise.toml]* `install-ruby26-gems.sh` is now Ruby; the pinned gem list lives only in this script and `.envrc` just runs it (it returns immediately and silently once all gems are present).
* *[.github/scripts/check-system-ruby-version.rb, .github/workflows/system-ruby-version-check.yml]* The CI drift check is now a dependency-free Ruby script (heredoc issue body, tempfile cleanup via block); the workflow runs it with `/usr/bin/ruby`.
* *[scripts/call-utility.rb, files/--HOME--/.shellrc, files/--ZDOTDIR--/.aliases, files/--XDG_CONFIG_HOME--/zsh/status_all_repos, files/--XDG_CONFIG_HOME--/zsh/update_all_repos, scripts/fresh-install-of-osx.sh]* `call_ruby_utility` and the `_call_ruby_git_workspace`/`_call_ruby_cron`/`_call_ruby_macos` string-building helpers are replaced by `call_utility <Module.method> [args] [--key=value]`, which runs `scripts/call-utility.rb` with real argv entries (no Ruby source is built from shell values, so quoting is safe; no `RUBYLIB` setup is needed). Only an allow-list of utility modules can be called; `--truthy` maps a nil/false return to exit 1. `status_all_repos` and `update_all_repos` are now aliases of `call-utility.rb GitWorkspace.<method>`.
* *[files/--HOME--/.shellrc]* `suspend_cron`, `resume_cron` and `restore_cron` keep working before the dotfiles repo is cloned: they call Ruby once `scripts/call-utility.rb` exists and otherwise run a pure-shell equivalent (`_call_utility_script_available` selects). `call_utility` uses `command -v` so it also works when direnv sources the file in bash. `with_cron_suspended` (shell, `.aliases`) is removed -- it is `Cron.with_cron_suspended { }` in Ruby only.

#### Folder-aware `push`, `pull`, `cc` and `upreb` in Ruby, with Ruby overrides

* *[scripts/git-command.rb, scripts/utilities/git_commands.rb, scripts/utilities/git_overrides.rb, files/--ZDOTDIR--/.aliases]* `push`, `pull`, `cc` and `upreb` are now aliases of `git-command.rb <command>` (`GitCommands.run`), replacing the four zsh autoload files (deleted). Same behaviour: optional folder plus `--switches`, git-repo guard, `git with-retry` hang protection, `pull-safe` fallback for repos with `pull.allowResetOnDivergedHistory`, symmetric-divergence rebase in `upreb`. `count` and `st` stay zsh autoloads (one-line wrappers, used constantly, where Ruby start-up would be noticeable).
* *[scripts/utilities/git_overrides.rb, scripts/run-all.rb, files/--XDG_CONFIG_HOME--/git/config, files/--ZDOTDIR--/.aliases]* `GitOverrides.script_for` is the single Ruby implementation of the `${PERSONAL_BIN_DIR}/<command>-<repo-dir>.rb|.sh` lookup (a `.rb` file wins). The `cc`/`upreb` git aliases and `dispatch_or_fallback` mirror it in shell, and `run-all.rb` uses it. One variable, `_GIT_OVERRIDE_SKIP`, now bounds recursion everywhere (`_RUN_ALL_OVERRIDE_SKIP` is removed). Ruby overrides are started with the running interpreter (`RbConfig.ruby`) rather than their shebang, because a mise shim launched from a process that was itself started via the shim aborts on mise's recursion guard in directories with no pinned Ruby.
* *[files/--XDG_CONFIG_HOME--/git/hooks/pre-commit, files/--XDG_CONFIG_HOME--/git/hooks/pre-push, scripts/utilities/git_hooks.rb]* The global hooks are now few-line Ruby scripts around `GitHooks`. This also fixes a bug: staged files with spaces or non-ASCII names were silently skipped by the syntax/RuboCop checks (the file list was split on whitespace and git's quoted names failed the existence test); names are now read NUL-delimited. Per-repo hooks may be `.rb` or `.sh`; `pre-push` replays git's stdin to each of them.
* *[~/personal/dev/bin]* (outside this repo) `cc-browser-profiles`, `pull-service-center`, `upreb-zen-browser-desktop`, `upreb-homebrew-brew` and `upreb-homebrew-cask` are converted to Ruby overrides; `upreb-homebrew-common.sh` is removed.
* *[files/--HOME--/custom.gitignore]* Removed the `/.config/zsh/{cc,pull,push,upreb,status_all_repos,update_all_repos}` entries.
* *[.ai/domains/git-config.md, .ai/domains/script-depth-tracking.md, .ai/domains/shell-scripting.md, .ai/domains/ruby-scripting.md, AGENTS.md, Advanced.md, Extras.md, TechnicalDeepDive.md, KeybaseMigration.md, Adoption.md]* Documentation rewritten for the Ruby override mechanism, `call_utility`, `Cron.with_cron_suspended { }` and `capture-prefs.rb -f`.

#### Move the large `!f() { ... }` git aliases to `scripts/git-<name>` external subcommands

* *[scripts/git-with-retry, git-kill-process-tree, git-fo, git-unshallow, git-backfill-blobs, git-maintain, git-migrate-reftable, git-pull-safe, git-cc, git-upreb; files/--XDG_CONFIG_HOME--/git/config]* The ten largest aliases (about 560 lines of escaped config strings) are now plain `#!/bin/sh` scripts that git runs as `git <name>` (any `git-<name>` executable on `PATH` is a subcommand, and takes precedence over an alias). Same arguments, output and exit behaviour -- verified by running every command against scratch repos both as the old alias and as the new script (also under `dash`), including shallow/blobless clones, reftable migration, diverged-history `pull-safe`, stale-process killing and `.sh` overrides. The scripts are strict POSIX (the `cc` bash array became positional parameters) and have no `.shellrc` dependency. The default directory is now the work tree's top level, because git ran aliases from there but runs external commands from the caller's directory. Short aliases stay in the config, which now has a pointer comment listing the moved commands.
* *[files/--HOME--/.shellrc]* `clone_repo_into` detects the commands with `command -v git-with-retry` / `git-maintain` (and the `siu` alias) instead of `git config --get alias.*`; the vanilla-OS bootstrap fallbacks are unchanged.
* *[.ai/domains/git-config.md, .ai/domains/shell-scripting.md, code comments]* Documented alias-vs-external-subcommand and the shebang rule: plain POSIX scripts use `#!/bin/sh` (fixed path; `env` only adds a `PATH` lookup), zsh/Ruby scripts use `env`.

#### Optional `KEYBASE_USERNAME`

* *[scripts/utilities/env_vars.rb, scripts/utilities/keybase.rb, files/--HOME--/.shellrc, Adoption.md, spec/utilities/keybase_spec.rb]* New optional `EnvVars::KEYBASE_USERNAME`: when exported (an optional, commented-out `export KEYBASE_USERNAME='your_username'` is added to `.shellrc`'s "Customizable env vars" section next to `KEYBASE_HOME_REPO_NAME`; it is not needed in the bootstrap command because `.shellrc` is already sourced before the login step), `Keybase.ensure_logged_in` runs `keybase login <username>` instead of the fully interactive flow. Unset keeps the interactive login. It is only used when nobody is logged in yet; an existing login (as any account) is accepted unchanged. It is only a login hint, never a source of truth -- the active username is still derived from `keybase status`.

#### Make a failed gem install non-fatal for `direnv allow` and diagnose toolchain errors

* *[.envrc]* A failed `install-ruby26-gems.rb` no longer aborts `.envrc` under `set -e` (the gems are optional lint tooling): the installer's output now goes to stderr, which direnv shows (stdout was discarded and `warn` is silenced inside direnv, so the reason was hidden), a one-line notice is printed, and the gem `bin` directory is still added to `PATH`.
* *[scripts/install-ruby26-gems.rb, spec/install_ruby26_gems_spec.rb]* When `gem install` fails with a native-extension compile error (`No rule to make target ...`, missing `ruby/config.h`, `extconf.rb failed` -- e.g. `racc`, pulled in by `reek`), the installer checks whether the Ruby header the system Ruby was built against exists, and explains that the Xcode Command Line Tools are probably missing or out of date, with the exact reinstall commands (`xcode-select --install`, `xcrun --show-sdk-path`).

#### Put `${DOTFILES_DIR}/scripts` on `PATH` wherever `.shellrc` is sourced

* *[files/--HOME--/.shellrc]* Appends `${DOTFILES_DIR}/scripts` (home of `run-all.rb`, `git-command.rb`, `call-utility.rb` and the `git-<name>` subcommands such as `git unshallow`) to `PATH`, case-guarded against duplicates, so scripts, direnv and cron-style contexts that source `.shellrc` find them -- previously only interactive shells (via `.zshrc`) did. A terminal that already sourced an older `.shellrc` keeps its old `PATH` (the re-source guard makes a plain `source ~/.shellrc` a no-op): open a new terminal or `exec zsh`.
* *[scripts/fresh-install-of-osx.sh]* The closing "run `all unshallow`" reminder now says to do so in a new terminal, since the one that ran the bootstrap predates the updated `PATH` and aliases.

#### Fix `implode` skipping deletions, and make failed safety guards actually stop

* *[files/--ZDOTDIR--/.aliases]* `implode` used `"${HOME}/*.log"*` and `"${f}"*` loops where the quoted `*` never expanded and zsh's default `NOMATCH` aborted the whole function at the first pattern with no match (so `~/personal` and `PROJECTS_BASE_DIR` were never removed). Every glob now uses the `(N)` qualifier, results are collected into an array, an empty/root `HOME` or an empty/`/`/`HOME` prefix is refused, and `delete_caches` returns after refusing a root-level cache directory.
* *[files/--HOME--/.shellrc]* `ensure_dir_exists` and `clone_repo_into` now `return 1` after their "Refusing ... in root" `error` (which only prints and returns 1 -- it never aborted the caller).

#### Logging conventions

* *[all ruby scripts, .shellrc, .aliases, scripts/fresh-install-of-osx.sh, scripts/osx-defaults.sh, files/--PERSONAL_PROFILES_DIR--/.envrc]* Log calls now follow the colour rules: paths and URLs cyan and quoted, commands cyan, component/tool/remote/key names yellow, preference domains light_cyan, neutral counts purple.
* *[.ai/domains/ruby-scripting.md, scripts/**/*.rb]* New rule: create `GitProcessor` with the block form (`GitProcessor.new(dir:) { |git| ... }`) wherever possible; call sites converted (one long branching method in `resurrect-repositories.rb` keeps the instance form).
* *[.ai/domains/zsh-startup.md, .ai/domains/edit-checklist.md, .ai/instructions.md, .ai/README.md, AGENTS.md]* New mandatory rule: any suggested or made change to `.shellrc`, `.aliases`, `.zshenv`, `.zshrc`, `.zlogin`, `lib/*.zsh` or autoload functions must be verified (static review plus a paired old-vs-new measurement) not to slow shell startup. Measured for this release (compiled, interleaved): `.aliases` load fell from ~160-280 ms to ~13-16 ms because `regenerate_repo_aliases` no longer starts Ruby when its cache is fresh (a pure-shell `is_file_older_than` check gates it); `.shellrc` is unchanged within noise (~1-2 ms).

#### Turned off ENCRYPTED_* backup repo origins

* *[files/--HOME--/.shellrc]* Turned off `ENCRYPTED_*` env variables to effectively disable the publicly encrypted keybase-backup repos.

#### Adopting these changes

* Optionally uncomment `export KEYBASE_USERNAME='your_username'` in `.shellrc` to skip the account prompt on `keybase login`.
* Run `install-dotfiles.rb` (files were added/removed under `files/`), then remove the now-dangling autoload symlinks: `find "${XDG_CONFIG_HOME}/zsh" -maxdepth 1 -type l -exec sh -c 'test -e "$1" || rm -fv "$1"' _ {} \;;`
* Run `delete_caches` so no stale `.zwc` bytecode from the removed/changed zsh files is loaded, then quit and restart the Terminal/iTerm application (`.shellrc`, `.aliases` and the autoload set changed).
* In the dotfiles checkout run `direnv allow` (`.envrc` now runs `install-ruby26-gems.rb`).
* `find_and_append_prefs` is gone: use `capture-prefs.rb -f <search-string>`.
* Any of your own `${PERSONAL_BIN_DIR}/{push,pull,cc,upreb}-<repo>.sh` overrides that `load_file_if_exists` an autoload script and call `_push`/`_pull`/`_cc`/`_upreb`, or `with_cron_suspended`, no longer work: convert them to Ruby (see Advanced.md § 4.5 and Extras.md § Per-project overrides), e.g. `Cron.with_cron_suspended { GitCommands.push(args: ARGV, header: false) }`.
* `${DOTFILES_DIR}/scripts` must be on `PATH` for the moved git commands (it already is for interactive shells, the crontab and `fresh-install-of-osx.sh`); open a new terminal to pick up the updated `~/.config/git/config`.
* Re-run `./fresh-install-of-osx.sh` (idempotent) to exercise the changed bootstrap path.
* Run `git -C "${HOME}" remote remove origin2; git -C "${PERSONAL_PROFILES_DIR}" remote remove origin2` to remove the secondary origin from these 2 repos.

---

### 4.0.8

#### Make `find_and_append_prefs` match on domain names, not key/value contents

* *[files/--ZDOTDIR--/.aliases]* `find_and_append_prefs <search-string>` now filters `defaults domains` for domains whose name contains the search string (case-insensitive) instead of parsing `defaults find` output, which matched on key/value contents and pulled in unrelated domains that merely mentioned the app (Finder recents, launcher usage stats, `Apple Global Domain`, etc.) and could not see domains with an empty plist. It now reports what it did per match: `success` when appended, `info` when already in the allowed list, `warn` (promoted from `debug`, matching the function's documented behavior) when skipped because the domain is on the denied list, and a `warn` when no domain name matches at all (e.g. the app has not written any preferences yet). Returns 1 with a usage error when called without an argument. The allowed list is still sorted and de-duplicated at the end.
* *[Extras.md]* Updated the `find_and_append_prefs` description to reflect domain-name matching and the skip/warn behavior.
* *[scripts/data/capture-prefs-allowed-list.txt]* Added `com.hainguyents13.mechvibesdx`.

#### Process repositories in one consistent, case-insensitive order in `resurrect-repositories.rb`

* *[scripts/resurrect-repositories.rb]* New private `_sort_by_path(items, &block)` helper is the single source of truth for ordering: alphabetical by path, case-insensitive, with the exact path as a tie-breaker (a parent folder always sorts before its own subfolders). `_find_git_repos_from_disk` re-sorts with it (`CollectionProcessor` sorts case-sensitively because it is shared with other callers), `_read_git_repos_from_file` now sorts by `folder` instead of leaving repos in YAML file order, and `_verify_all` uses it for `yml_dirs`, `diff_repos`, and `common_repos` in place of the scattered `.sort` calls. Every mode (generate, resurrect, check, bundle-export) therefore processes and reports repositories in the same predictable order. `_verify_all` also converts a `Pathname` `ref_dir` with `.to_s` where it is compared against the `String` folder paths from the YAML config.

#### Brewfile updates

* *[files/--HOME--/Brewfile]* Added the `vraravam/tap/wobbly` cask (with a `Wobbly` login item) and enabled the `microsoft-teams` cask.

#### Adopting these changes

* Restart the Terminal/iTerm application to reload `.aliases`.

---

### 4.0.7

:white_check_mark: Tested on a vanilla macOS machine

#### Brewfile cleanup

* Replace `mechvibes` with `mechvibes-dx`.
* Comment out `ollama` since I don't seem to use it at all.

### 4.0.6

:white_check_mark: Tested on a vanilla macOS machine

#### Consolidate diverged-history pull recovery into a single `pull-safe` git alias; add no-op guards, argument forwarding, and chunked blob backfill across several git aliases

* *[files/--XDG_CONFIG_HOME--/git/config]* `pull-safe` now handles the full "fetch, then rebase-or-reset" workflow previously split across the alias and `GitProcessor#pull_or_reset`: after `fo` and the existing dirty-tree guard, it checks `git merge-base` between the current branch and `@{u}` -- if a common ancestor exists, rebases as before; if not (e.g. after a remote force-squash), falls back to `git reset --hard @{u}` only when the repo has opted in with `git config --local pull.allowResetOnDivergedHistory true`, otherwise refuses and exits non-zero. This is now the single, canonical implementation of diverged-history-tolerant pulling in the repo.
* *[files/--XDG_CONFIG_HOME--/zsh/pull]* The `_pull` fallback (used only after a bare `git pull` fails and `pull.allowResetOnDivergedHistory` is set) now calls `git -C "${folder}" pull-safe` directly instead of shelling out to `call_ruby_utility` for `GitProcessor#pull_or_reset`. The primary interactive path is unchanged (still a bare, `with-retry`-wrapped `git pull`) so this repo's `autoStash` convenience is preserved for the common case.
* *[scripts/utilities/git_processor.rb]* Removed `GitProcessor#pull_or_reset` (~70 lines) now that its logic lives in the `pull-safe` alias; `#compress` now calls the new `compress` alias directly (see below) instead of running `rfc`/`cc` as two separate `run_alias` steps.
* *[files/--XDG_CONFIG_HOME--/git/config]* New `compress` alias combines `rfc` (reflog expire) and `cc` (repack/gc) into one operation, mirroring how `unshallow` already combines `fo`+`backfill-blobs`.
* *[files/--XDG_CONFIG_HOME--/git/config]* `unshallow` gained a no-op guard: if the repo is already a full, non-partial clone (checked via `rev-parse --is-shallow-repository` + `remote.origin.promisor`), it prints a message and exits immediately instead of paying for a full `fo` fetch cycle.
* *[files/--XDG_CONFIG_HOME--/git/config]* `siu` gained a no-op guard: exits immediately if the repo has no `.gitmodules`, skipping the `with-retry` setup and subprocess fork entirely.
* *[files/--XDG_CONFIG_HOME--/git/config]* `maintain` is now throttled to once per 3h per repo via a `.git/dotfiles-last-maintain` stamp file (mirrors the existing mise-plugin/ollama-model update throttle pattern), since -- unlike `unshallow`/`siu` -- there's no single boolean for "nothing to maintain." Accepts a `--force` flag to always run regardless of the stamp, for the "diagnose a real problem now" case.
* *[files/--XDG_CONFIG_HOME--/git/config]* `backfill-blobs` now backfills in up to 5 chunks (fewer for repos with under 5 commits), newest history first, each independently wrapped in `with-retry`, instead of one single `git backfill` call across all of HEAD -- avoids a single historical path with many large blob versions (e.g. a binary committed directly) producing one multi-GB, unsplittable, unretryable transfer. Stops (rather than continuing) if a chunk exhausts its retries; older history simply lazy-fetches on demand later, same as the existing full-backfill-failure fallback.
* *[files/--XDG_CONFIG_HOME--/git/config]* `st` now also reports any objects still missing locally (via `rev-list --objects --all --missing=print`) when the repo is a partial/blobless clone, so it's visible at a glance whether `unshallow` still has backfill work left to do. Guarded on `remote.origin.promisor` and silent when nothing is missing.
* *[files/--XDG_CONFIG_HOME--/git/config]* Fixed `unshallow`, `maintain`, `compress`, and `st` to end their `f() { ... }; f` invocation with `f "$@"` instead of a bare `f` -- POSIX shell functions don't automatically inherit the outer script's positional parameters, so any of these that read an argument (`maintain`'s new `--force`, `compress`'s forwarded flags) would otherwise silently never see it.
* *[.ai/domains/git-config.md]* Documented all of the above, plus two new general-purpose sections: "No-Op Guards -- Stop Early If There's Nothing To Do" (the `unshallow`/`siu`/`migrate-reftable` pattern, with `maintain`'s time-based exception) and a "Gotcha: Bare `f` vs `f \"$@\"`" writeup of the argument-forwarding issue above.
* *[KeybaseMigration.md]* Updated the `pull.allowResetOnDivergedHistory` explanation to point at the `pull-safe` git alias instead of the now-removed `GitProcessor#pull_or_reset`.

#### Restart notification-related processes so imported `com.apple.ncprefs` changes take effect immediately

* *[scripts/utilities/macos.rb]* `reload_macos_prefs` (called after `capture-prefs.rb -i`) now also kills `NotificationCenter`, `usernoted`, and `usernotificationsd` alongside the existing `Dock`/`Finder`/`SystemUIServer` -- these three own `com.apple.ncprefs` (per-app notification permissions), and without restarting them an imported change stayed invisible until the next logout. All three are launchd-managed and relaunch automatically once killed.

#### Adopting these changes

* No action needed -- all changes are to git aliases (`${XDG_CONFIG_HOME}/git/config`, read fresh on every `git` invocation) and to Ruby/zsh helpers already reloaded by their normal mechanisms. If you use `git maintain` to diagnose suspected corruption, remember it's now throttled to once per 3h per repo -- pass `--force` to bypass.

---

### 4.0.5

:white_check_mark: Tested on a vanilla macOS machine

#### Move home/profiles repo cloning to a YAML-driven `resurrect-repositories.rb` flow; add generic remote-fallback support and a post-checkout permission-fix hook

* *[scripts/resurrect-repositories.rb]* `_resurrect_each` now retries cloning from each `other_remotes` entry (in YAML order) as a fallback clone source if the primary `remote` fails and the target folder still isn't a git repo -- whichever succeeds becomes `origin` (matching `git clone`'s own behavior); the original `remote` (if it failed) is recorded under the fallback's former name so it can still be retried manually later. Fully backward-compatible: unreachable unless the primary clone genuinely fails, so every existing single-remote repo entry is unaffected. `RepositoryConfig` also gained a `post_checkout` field (new `post_checkout` YAML key, validated the same way as `post_clone`); `_resurrect_each` passes it to both the primary clone attempt and every fallback-clone attempt.
* *[scripts/generate-bootstrap-repositories-yaml.rb]* New dual-mode script that generates the YAML config consumed by `resurrect-repositories.rb -r` for the home and browser-profiles repos. For each repo, picks Keybase as the primary remote when `KEYBASE_*_REPO_NAME` is set (historical precedence), records the encrypted-backup mechanism under `other_remotes['origin2']` when both are configured, and omits the repo entirely when neither is set. Home's `post_checkout` resets ssh/gnupg permissions immediately once files are checked out (before anything else -- including a second remote's fetch -- might need SSH auth against those same keys); its `post_clone` patches `/etc/hosts` from the personal config backup if present and runs `git pull-safe`. Profiles' `post_clone` sets `pull.allowResetOnDivergedHistory`.
* *[scripts/fresh-install-of-osx.sh]* Removed `_build_keybase_repo_url`, `_configure_backup_remote`, `_clone_backup_repo`, `_clone_home_repo`, `_clone_profiles_repo` (~180 lines of bespoke dual-backup-mechanism clone/remote-configuration logic), replaced with a single `_resurrect_bootstrap_repos` that runs `_ensure_keybase_logged_in` when needed, then delegates to `generate-bootstrap-repositories-yaml.rb` + `resurrect-repositories.rb -r`. Also removed a now-redundant outer `step_start`/`section_header` wrapper around the old call site that was never matched by a `step_end` -- a pre-existing bug silently corrupting step-duration reporting for the rest of the script's run.
* *[scripts/utilities/keybase.rb]* Added a `PROTOCOL` constant and a new `Keybase.repo_url(repo_name)` builder (used by the new generator script; replaces the removed shell `_build_keybase_repo_url`).
* *[scripts/utilities/gpg_encrypt.rb]* New `GpgEncrypt` module (mirrors `Keybase`'s structure) with a `PROTOCOL` constant and a `url(plain_url)` builder for the `gpg-encrypt::<url>` pseudo-scheme.
* *[scripts/utilities/git_processor.rb]* `GitProcessor.clone_repo_into` gained a `post_checkout_hook:` keyword argument, maintaining positional alignment with `branch`/`bundle` when building the shell command.
* *[files/--HOME--/.shellrc]* `clone_repo_into` now calls `configure_branch_tracking_for_origin` unconditionally once, after the clone-vs-already-exists branch, instead of duplicating the call inside the bundle-import and gpg-encrypt-restore branches individually -- a plain network clone (including `keybase://`) already gets correct tracking natively from `git clone`, but a repo that was already a git repo before the call (e.g. one created by an older version of this function) never went through either branch and could be left without it. Idempotent, so this is now a hard guarantee for every caller instead of something each branch had to remember individually. Also gained an optional 5th argument, `post-checkout-hook`, `eval`'d immediately once files land on disk from a fresh clone/import (any of the three mechanisms: network/keybase, bundle-import, gpg-encrypt-restore) -- strictly before origin/branch cleanup, the reftable-migrate/unshallow/maintain/submodule-update chain, and (back in the caller) any second-remote configuration/fetch. Fixes a real ordering bug: a freshly-checked-out `$HOME` has `.ssh`/`.gnupg` keys at git's default (too-open) permissions, and unshallow/maintain/submodule-update or a second remote's fetch could need SSH auth against those same keys before permissions were ever fixed. Runs in-process (this function's own shell), so any other `.shellrc` function is already in scope -- no `source ~/.shellrc &&` prefix needed. Only fires on an actual fresh clone, never for a pre-existing repo.
* *[files/--HOME--/custom.gitignore]* Added `/.bootstrap-repositories.yml` (generated by `generate-bootstrap-repositories-yaml.rb`, consumed by `resurrect-repositories.rb -r`).

#### Backport general-purpose fixes discovered on the `nix-migration` branch

* *[scripts/fresh-install-of-osx.sh]* `_set_default_shell` is now called as `_set_default_shell || true` -- it legitimately `return 1`s (after already recording the failure via `_record_error`) whenever Homebrew's zsh isn't present, and a bare call was letting that trip `set -e` and abort the whole script, skipping `print_script_summary` and every reminder after it.
* *[scripts/recreate-repository.rb]* The not-a-git-repo precondition check now uses `Logging.record_error` + `return false` instead of `Logging.error` (which raised an uncaught `RuntimeError`, dumping a raw Ruby backtrace instead of a clean error message) -- brings it in line with every other `GitProcessor.repo?` guard in the codebase.

#### Adopting these changes

* Restart Terminal/iTerm2 to reload `.shellrc` (`clone_repo_into` changed).
* Run `install-dotfiles.rb` to propagate the updated `custom.gitignore` to `~/.gitignore`.

---

### 4.0.4

#### Split opencode's AI instructions into on-demand skills, real subagents, and a trimmed always-on core

* *[.opencode/skills/dotfiles-{shell-scripting,ruby-scripting,zsh-startup,fresh-install,git-config,path-constants,logging-conventions,script-depth-tracking,custom-gitignore-maintenance,rebase-methodology}/SKILL.md]* Added 10 new opencode skills, each a symlink into the corresponding `.ai/domains/*.md` file (or `.ai/REBASE-AND-REFACTORING-METHODOLOGY.md` for the last one) rather than a copy -- one physical file now serves both Copilot/Cursor/Windsurf (via the existing `applyTo` frontmatter key) and opencode (via a newly-added `name`/`description` key pair), loaded on-demand only when opencode recognizes the current task matches, instead of always.
* *[.ai/domains/fresh-install.md, .ai/domains/git-config.md, .ai/domains/path-constants.md, .ai/domains/script-depth-tracking.md, .ai/domains/custom-gitignore-maintenance.md, .ai/domains/shell-scripting.md, .ai/domains/ruby-scripting.md, .ai/domains/zsh-startup.md, .ai/domains/logging-conventions.md, .ai/REBASE-AND-REFACTORING-METHODOLOGY.md]* Added the `name`/`description` frontmatter keys backing the skills above. `logging-conventions.md` and `REBASE-AND-REFACTORING-METHODOLOGY.md` previously had no frontmatter block at all and now have one.
* *[.opencode/agents/shell-script-reviewer.md, .opencode/agents/ruby-script-reviewer.md, .opencode/agents/security-reviewer.md]* Ported the three existing `.github/agents/*.agent.md` Copilot-only reviewers (previously usable only by pasting into Copilot Chat) into real, natively-invocable opencode subagents (`mode: subagent`, `edit`/`bash` permissions denied) -- delegable directly via opencode's `task` tool.
* *[.opencode/opencode.json]* Trimmed the `instructions` array from 6 always-force-loaded files (~8,100 lines, injected into every session regardless of task relevance) down to 5 (~1,250 lines): `instructions.md` plus only the four domains that are genuinely cross-cutting (`whitespace-rules.md`, `edit-checklist.md`, `character-encoding.md`, `comment-philosophy.md`). Everything else moved to the on-demand skills above.
* *[.ai/instructions.md]* Removed the ~95-line duplicate whitespace-check section (content already fully covered by `domains/whitespace-rules.md`) and replaced it with a short pointer -- 683 -> 594 lines.
* *[.ai/README.md]* Fixed the stale `.opencode/skills/dotfiles-domain/SKILL.md` reference (that file never existed) to describe the real always-on/on-demand split; added the previously-missing `custom-gitignore-maintenance` domain to both the structure tree and file-coverage table; added `REBASE-AND-REFACTORING-METHODOLOGY.md`/`FEATURE-PARITY-CHECKLIST.md` to the structure tree; added an "OpenCode-Specific Additions" section paralleling the existing "GitHub-Specific Additions" one.
* *[.github/agents/README.md]* Added a cross-reference note pointing at the new `.opencode/agents/` subagents ported from these same files.

#### Fix stale `.invalid` branch name after `git migrate-reftable`

* *[files/--XDG_CONFIG_HOME--/git/config]* `migrate-reftable` now rewrites `.git/HEAD` with the real branch name after a successful migration. Git's `refs migrate --ref-format=reftable` (which this alias wraps) leaves `.git/HEAD` reading the literal string `ref: refs/heads/.invalid` by design -- the real ref lives in the reftable database, and `git symbolic-ref`/`status`/`branch` all resolve it correctly regardless -- but shell prompts that read `.git/HEAD` directly instead of shelling out to `git` would otherwise display `.invalid` as the branch name.
* *[files/--HOME--/.shellrc]* Corrected the comment on the equivalent, pre-existing HEAD-fixup in `clone_repo_into`'s clone-via-mv path -- it previously attributed the `.invalid` placeholder to the mv trick "bypassing git's normal post-clone finalisation," but a plain `git init --ref-format=reftable` with no mv involved produces the identical placeholder; it's simply how reftable's `.git/HEAD` legacy-compat stub is always written, not a side effect of this repo's clone technique.

#### Add fail-fast parameter validation to shell functions across `.shellrc`, `.aliases`, and bootstrap scripts

* *[files/--HOME--/.shellrc]* Added fail-fast parameter guards to `is_empty_array`, `is_non_empty_array`, `_array_last`, `_array_pop_last` (array-name parameter, now captured into a validated local before use in `${(P)...}`/`eval` instead of bare `$1` throughout), `_epoch_seconds`, `_strftime`, `cache_and_source_command_output` (all had bare, unguarded positional parameters), and `print_usage` (its `script_name` parameter is now required, which also makes the unconditional `shift` immediately after it safe).
* *[files/--ZDOTDIR--/.aliases]* `_ruby_opt`/`_python_opt` (nested helpers inside the Ruby/Python build-flag block) now validate their option-string argument; `dispatch_or_fallback`/`with_cron_suspended` now validate their required arguments before their unconditional `shift`/`shift 2` -- zsh's `shift` silently no-ops past the end of `$#` instead of failing, so an unguarded `shift` was masking a missing-argument condition rather than failing fast.
* *[scripts/fresh-install-of-osx.sh]* `_build_keybase_repo_url`'s `repo-name` parameter was guarded with an optional-style `${1:-}` despite its own usage comment already documenting it as required -- now `${1:?...}`.
* *[scripts/install-ruby26-gems.sh]* `_install_gem_if_missing`'s `gem_spec` parameter (bare, unguarded) is now required; `dependencies` (also bare) is now explicitly optional, matching its actual `[[ -n "${dependencies}" ]]` handling later in the function.

#### Fix a remaining hardcoded Homebrew prefix path; disable telemetry for a VSCodium extension

* *[files/--HOME--/Brewfile]* `terminal-notifier`'s `postinstall:` hook now uses `${HOMEBREW_PREFIX}` instead of a hardcoded `/opt/homebrew`, matching every other path in this repo -- `HOMEBREW_PREFIX` is available inside Homebrew's own `postinstall:` shell commands (confirmed empirically: `Kernel.system` inherits `ENV`, and brew's bash launcher force-exports it before invoking Ruby).
* *[files/--HOME--/Library/Application Support/VSCodium - Insiders/User/settings.json]* Added `"redhat.telemetry.enabled": false` to disable telemetry for the `redhat.vscode-yaml` extension (see `Brewfile`'s `vscode 'redhat.vscode-yaml'` entry).

#### Fix fresh-install/osx-defaults.sh bugs surfaced by a real vanilla-macOS test run

* *[scripts/osx-defaults.sh]* `lsregister -kill ...` (the "Open With" menu de-duplication step) now tolerates newer macOS versions where `-kill` has been removed and the command exits non-zero even though the underlying `-r` rebuild still runs; `killall mds` (Spotlight index reload) now tolerates the same kind of non-zero exit when `mds` is root-owned and a non-root `killall` can't find/kill it -- both calls are now `|| true`-guarded. The two direct `PlistBuddy -c "Set ..."` calls for iTerm2's `'New Bookmarks':0:'Normal Font'`/`'Custom Command'` keys failed with "Does Not Exist" on a never-launched (truly fresh) iTerm2 install, since that array element doesn't exist yet -- converted both to the existing `_plist_set_or_add` Set-or-Add helper already used by the neighboring `Rows`/`Columns`/etc. calls in the same block.
* *[scripts/capture-prefs.rb]* Removed a premature `Logging.error` (which always raises) requiring `PERSONAL_CONFIGS_DIR` to already exist -- `target_dir`'s own `PathUtils.ensure_directories_exist` call two lines later already creates it, so the check was fatally aborting the entire `fresh-install-of-osx.sh` run (which calls this script to baseline preferences) on any genuinely vanilla machine that has never had that directory populated yet.

#### Harden `implode()` to reverse this repo's own Keychain/ssh-agent/symlink footprint before a re-image

* *[files/--ZDOTDIR--/.aliases]* `implode()` now also: clears the login keychain's `git-remote-gpg-encrypt` generic-password entry (plus the legacy pre-4.0.1-rename `gpg-encrypted-backup` name, still present on machines set up before that rename) and, best-effort, each `~/.ssh/id_*` key's `SSH: <path>` keychain entry created by `ssh-add --apple-use-keychain`; clears every identity currently loaded into the running ssh-agent (`ssh-add -D`); and dynamically discovers -- rather than hardcoding a per-app path list -- every symlink anywhere under `~/Library` whose target resolves into `DOTFILES_DIR`, `PERSONAL_CONFIGS_DIR`, or `PERSONAL_PROFILES_DIR`, covering VSCodium's `settings.json`/`keybindings.json` and every browser/app-profile redirect `.envrc` creates (Arc, Brave, Chrome, Chrome Beta, Ferdium, Firefox, Floorp, KeePassXC, Syncthing, Thunderbird, Tor, Zen) without needing manual upkeep as new apps are added. Every new lookup is `|| true`/nullglob-guarded so a not-yet-existing entry is a silent no-op, never a failure.

#### Adopting these changes

* Restart opencode (or any running session) to pick up the new `.opencode/opencode.json` instructions array, skills, and agents.
* If a repo's shell prompt already shows `.invalid` as the branch name (from a `git migrate-reftable` run before this fix, or any reftable repo predating it), run `git symbolic-ref HEAD` in that repo and manually write `ref: <output>` into its `.git/HEAD` once -- future clones and migrations apply this automatically.
* Quit and restart Terminal/iTerm to reload `.shellrc`/`.aliases` (the parameter-validation additions and the hardened `implode()` above) -- or run `unfunction is_shellrc_sourced; unfunction is_aliases_sourced; DEBUG=true load_file_if_exists ${ZDOTDIR}/.aliases` to pick them up in an already-open session without restarting (`.aliases` unconditionally sources `.shellrc` itself, so loading just `.aliases` reloads both once their guards are unfunctioned -- no need to separately load `.shellrc` first). Both changes are defensive/additive -- no corrective action is needed for existing setups, just the reload.
* `settings.json` is symlinked (not copied) by `install-dotfiles.rb`, so the `redhat.telemetry.enabled` addition takes effect immediately without re-running anything.

---

### 4.0.3

#### Switch default editor back from Zed to VSCodium (Insiders build)

* *[files/--HOME--/Brewfile]* Added `cask 'vscodium@insiders'` with a `postinstall:` hook that symlinks the embedded `codium-insiders` binary to `${HOMEBREW_PREFIX}/bin/codium-insiders` -> `codium` -> `code`; commented out the previously-active `cask 'zed@preview'` entry (and its own postinstall symlink) now that VSCodium is the default editor again. Uncommented the previously-dormant VSCode extensions block (30 extensions -- `shan.code-settings-sync` intentionally excluded, see below -- still guarded on `code` being in `PATH`). Set the `VSCODE_GALLERY_*` marketplace-redirect env vars directly via `ENV[...] =` in the Brewfile itself (not just relying on the equivalent `.aliases` block) -- on a vanilla-OS fresh install, the full Brewfile (including this cask and its extensions) runs as a detached background job forked before `.aliases` is ever re-sourced with `codium` now present, so the shell-level redirect alone would never be active for extensions installed this way; setting it in the Brewfile guarantees it applies regardless of which shell/background context invoked `brew bundle`.
* *[files/--ZDOTDIR--/.aliases]* Reordered `preferred_editors` to try `code --wait` before `zed --wait`.
* *[files/--HOME--/custom.gitignore]* Replaced the old blanket `/.vscod*/` directory-ignore with `/.vscod*/*` plus explicit negations for `argv.json`/`settings.json`/`tasks.json`/`launch.json`/`extensions.json`/`*.code-snippets` -- the old trailing-slash form silently defeated `~/.gitignore_global`'s own per-workspace `.vscode/*` negation pattern (git's rule: a directory matched by a trailing-slash ignore pattern is never descended into to check later negations, from any source, once matched). The new pattern also uniformly covers `.vscode`, `.vscode-insiders`, and `.vscode-oss-shared` (previously handled by its own now-redundant separate line, removed); `argv.json` is tracked since it's the only genuinely hand-editable file in a global install dir (its `crash-reporter-id` is a machine-specific, harmless-to-duplicate value).
* *[files/--HOME--/Library/Application Support/VSCodium - Insiders/User/settings.json, keybindings.json]* Adopted via `install-dotfiles.rb`'s existing generic `--VAR--` symlink mechanism -- no code changes needed, since `--HOME--` already resolves and `Pathname#mkpath` recursively creates the full missing parent directory chain even before VSCodium itself is ever installed on a vanilla OS. Deliberately excluded from tracking: `extensions/`/`cli/` (regenerated by the Brewfile's `vscode` DSL entries), `globalStorage/`/`workspaceStorage/`/`History/` (extension-managed state/cache), and `syncLocalSettings.json` (contained a live GitHub personal access token belonging to the now-removed `shan.code-settings-sync` extension).
* *[files/--HOME--/Brewfile, files/--HOME--/Library/Application Support/VSCodium - Insiders/User/settings.json]* Removed the `shan.code-settings-sync` extension and its `sync.gist`/`sync.forceDownload`/`sync.quietSync`/`sync.autoDownload`/`sync.autoUpload` settings keys -- fully redundant now that `settings.json`/`keybindings.json` are git-tracked directly and extensions are Brewfile-declared, and the referenced Gist ID was a genuine exposure risk in this public repo (GitHub "secret" gists rely on URL obscurity rather than real access control, so publishing the ID alone lets anyone construct the direct link).
* *[files/--XDG_CONFIG_HOME--/git/config-delta.inc]* Changed `hyperlinks-file-link-format` from `zed://file/{path}:{line}` to `vscodium-insiders://file/{path}:{line}` -- confirmed the correct scheme by inspecting the installed app's `Info.plist` (`CFBundleURLSchemes`), since VS Code, VSCodium, and VSCodium Insiders each register a distinct scheme name (`vscode`, `vscodium`, `vscodium-insiders` respectively) rather than sharing one.
* *[scripts/wait-editor]* Updated the `'zed --wait'` example references in comments to `'code --wait'`. Added a comment explaining why this script must remain a standalone executable file and can never be converted to a shell function: `crontab -e`/`visudo`/`fc` invoke `$EDITOR` from separate processes that either `execvp()` it directly or fork a fresh subshell, neither of which has any visibility into an interactive shell's function table.

#### Adopting these changes

* Run `ruby scripts/install-dotfiles.rb` to symlink the newly-tracked VSCodium `settings.json`/`keybindings.json` into place.
* Run `brew bundle install` to install `vscodium@insiders` and its extensions list.
* Restart Terminal/iTerm to pick up the reordered `preferred_editors` in `.aliases`.

---

### 4.0.2

:white_check_mark: Tested on a vanilla macOS machine

#### Fix a periodic-update polarity bug and consolidate the "run at most once every N seconds" throttle pattern into `Core`

* *[scripts/utilities/core.rb]* Added `Core.due_for_periodic_update(cache_file, interval_secs) { ... }` -- runs the given block if `cache_file` is missing or `interval_secs` have elapsed since its mtime, then touches `cache_file` to reset the timer; returns `true`/`false` depending on whether the block ran. Centralizes a throttle pattern that was previously duplicated (and had drifted out of sync) across two independent call sites. Added `Core.mark_updated!(cache_file)` as the underlying touch helper (also usable standalone).
* *[scripts/software-updates-cron.rb]* Both the mise-plugin-registry and ollama-model-pull throttles now use `Core.due_for_periodic_update`. The mise-plugins copy had an inverted condition (`if last_plugin_update_file.file? && Core.elapsed?(...)` skipped the update *when the interval had elapsed*, i.e. exactly backwards) -- it ran the update on every hourly cron tick until 6 hours had passed, then got permanently stuck skipping forever afterward (since it never touched the file again once in that branch). The ollama copy already had correct polarity and is now expressed via the same shared helper instead of its own inline `File.mtime`/`FileUtils.touch` bookkeeping.

#### Consolidate duplicated stale git lock-file/hooks cleanup into `GitProcessor`

* *[scripts/utilities/git_processor.rb]* Added `#delete_commit_graph_lock` and `#delete_hooks_dir`, alongside the pre-existing `#delete_index_lock` (dry-run aware, rescues missing files the same way).
* *[scripts/utilities/git_workspace.rb, scripts/utilities/profiles_repo.rb, scripts/resurrect-repositories.rb]* All three previously hand-rolled `Pathname.join('.git', ...).delete if <path>.file?` for some subset of `{index.lock, commit-graph-chain.lock, hooks/}` instead of calling the (pre-existing, for index.lock) `GitProcessor` method. Now all three delegate to the `GitProcessor` methods above.

#### Consolidate duplicated Keybase/encrypted-backup clone logic in `fresh-install-of-osx.sh`

* *[scripts/fresh-install-of-osx.sh]* `_clone_home_repo` and `_clone_profiles_repo` shared a near-identical ~70-line "try Keybase, fall back to encrypted-backup, report success/failure" block, differing only in target directory, 4 env var names, and log wording. Extracted into a new shared `_clone_backup_repo` helper (writes into `cloned_via` in the caller's scope, mirroring the existing `parse_folder_and_switches` convention); both functions now call it and just handle their own small differences (pull-on-exists behavior, extra git config, one-time post-clone SSH/gnupg/`/etc/hosts` setup).

#### Consolidate duplicated SSH/GPG folder-permission logic in `.shellrc`

* *[files/--HOME--/.shellrc]* `set_ssh_folder_permissions` and `set_gnupg_folder_permissions` shared the same "ensure dir exists -> chmod 700 -> chmod 600 all files within" skeleton (self-acknowledged via an in-repo "keep both in sync" comment). Extracted into a new shared `_secure_folder_permissions` helper (with a flag for gnupg's extra "also chmod 700 every subdirectory" step, which ssh doesn't need); both public functions now call it, with `set_ssh_folder_permissions` layering its `ssh-add` step on top.

#### Deduplicate a timestamp format string in `Logging`

* *[scripts/utilities/logging.rb]* `_format_text_log_entry` now calls `Core.current_timestamp` instead of duplicating its exact `Time.now.strftime` format string inline -- brings this one remaining holdout in line with the convention every other timestamp use in the codebase already follows.

#### Make `run-all.rb`'s per-repo command dispatch respect folder-specific override scripts

* *[scripts/run-all.rb]* Before running a command in each repo it discovers, `run-all.rb` now checks for a folder-specific override script at `${PERSONAL_BIN_DIR}/<name>-<basename>.sh` (`<name>` = the git subcommand for `git ...` commands, otherwise the command's own name; `<basename>` = the repo directory's name) and execs that instead if present -- generalizing the existing per-alias override-dispatch pattern (previously only `git cc`/`git upreb` had this baked into their alias bodies) to cover every command `run-all.rb` runs, including git builtins like `push`/`pull` that can never be intercepted via a git alias (git always resolves a builtin before consulting `[alias]`). Sets `_RUN_ALL_OVERRIDE_SKIP=1` (and `_GIT_OVERRIDE_SKIP=1` for git commands) on the override subprocess's environment as a cyclical-dispatch safety net, mirroring the existing `_GIT_OVERRIDE_SKIP` convention -- bounds any accidental recursion (e.g. a future override script mistakenly invoking `run-all.rb`/`all` again) to one level.
* *[.ai/domains/git-config.md]* Documented the new mechanism under a new "`run-all.rb`'s Own Override Dispatch" subsection, including its relationship to the pre-existing alias-level dispatch (which remains required for direct `git cc`/`git upreb` invocation outside of `run-all.rb`).
* *[Extras.md]* Corrected a stale claim that per-project override scripts (`${PERSONAL_BIN_DIR}/<cmd>-<basename>.sh`) are "sourced" into the interactive shell -- they are actually executed as their own process, so the worked example was rewritten to match the real pattern used by in-use override scripts (explicit `source .aliases`, `main()` + `main "$@"`, etc.). Added a new "Overrides through `run-all.rb` / `all`" subsection documenting the new transparent dispatch behavior for `all push`/`all pull`/etc., with a worked example.

#### Adopting these changes

* Restart Terminal/iTerm (or run `unfunction is_shellrc_sourced; load_file_if_exists ~/.shellrc`) to pick up the new `_secure_folder_permissions` function in `.shellrc`.

---

### 4.0.1

:white_check_mark: Tested on a vanilla macOS machine

#### Replace the embedded gpg+git-bundle encrypted backup with the extracted, standalone `git-remote-gpg-encrypt` tool

* *[scripts/utilities/encrypted_backup.rb, scripts/git-remote-encrypted-backup, scripts/setup-encrypted-backup.rb]* Deleted -- this repo's own implementation of the gpg+git-bundle encrypted backup has been extracted into a standalone, general-purpose tool, [`git-remote-gpg-encrypt`](https://github.com/vraravam/git-remote-gpg-encrypt), fully decoupled from this repo's `Logging`/`EnvVars`/`GitProcessor`/`CliParser` infrastructure so it can be used outside of dotfiles too. It's distributed via a personal Homebrew tap, [`homebrew-tap`](https://github.com/vraravam/homebrew-tap) (deliberately generic-named, not tied to this one tool -- intended to hold formulae for future personal tools too).
* *[files/--HOME--/Brewfile]* Removed the standalone `brew 'gnupg'` line; added `brew 'vraravam/tap/git-remote-gpg-encrypt', trusted: true` (a fully-qualified formula reference, which auto-taps `vraravam/tap` -- no separate `tap` line, matching this Brewfile's existing convention for other third-party taps, e.g. `anomalyco/tap/opencode`) gated behind a new `encrypted_backup_enabled` check -- mirrors the existing `keybase_enabled` pattern (reads `.shellrc` directly rather than `ENV`, since `brew bundle` does not inherit arbitrary shell exports) -- so the formula only installs when `ENCRYPTED_HOME_REPO_URL` or `ENCRYPTED_PROFILES_REPO_URL` is exported in `.shellrc`. The formula pulls in both `gnupg` and `git` transitively, so nothing else needs to change to keep them available during vanilla-OS bootstrap.
* *[files/--HOME--/.shellrc, scripts/utilities/env_vars.rb]* Renamed `ENCRYPTED_HOME_REPO_NAME`/`ENCRYPTED_PROFILES_REPO_NAME` to `ENCRYPTED_HOME_REPO_URL`/`ENCRYPTED_PROFILES_REPO_URL` -- the external tool's `gpg-encrypt::` remote scheme takes a full git URL (any host), not a bare repo name with an implicitly-derived GitHub owner the way this repo's own embedded implementation used to. `KEYBASE_HOME_REPO_NAME`/`KEYBASE_PROFILES_REPO_NAME` are unaffected (Keybase's own `keybase://` scheme is unchanged).
* *[scripts/fresh-install-of-osx.sh]* Renamed `ENCRYPTED_*_REPO_NAME` references to `ENCRYPTED_*_REPO_URL` throughout (env var checks, log/skip messages). The "Setup encrypted backup" step now calls `git-gpg-encrypt-setup` instead of `setup-encrypted-backup.rb`. The early Keychain-passphrase reminder (printed right after `.shellrc` is sourced) now references the new default Keychain service name, `git-remote-gpg-encrypt` (was `gpg-encrypted-backup`). See the "Route `git-gpg-encrypt-restore`..." entry below for how `_clone_home_repo`/`_clone_profiles_repo` actually perform the clone.
* *[scripts/recreate-repository.rb]* Removed `_encrypted_backup_repo_name`/the force-mode auto-detection of encrypted-backup wrapper-repo directories and the automatic `EncryptedBackup.verify_current_blob_decryptable?` safety check it triggered -- the external tool's wrapper-repo cache directory is now keyed by an opaque SHA256 hash of the remote URL (an internal implementation detail this repo has no business reaching into, unlike the old bare-name-based cache path this repo could previously reconstruct). Run `git gpg-encrypt-verify <url>` yourself before squashing/force-pushing a wrapper-repo directory if you need that safety check now.
* *[scripts/utilities/git_processor.rb, files/--HOME--/.shellrc]* Removed the comment's reference to the now-deleted `encrypted_backup.rb` module (see the "Route `git-gpg-encrypt-restore`..." entry below for how `clone_repo_into` relates to the external tool today). `SKIP_POST_CLONE_MAINTENANCE`'s doc comment no longer cites the now-deleted `EncryptedBackup._ensure_wrapper_repo` as its motivating example (no current caller passes `skip_maintenance: true`; the mechanism is kept for any future ephemeral-clone use case with the same shape).
* *[KeybaseMigration.md]* Rewritten to describe the external tool's workflow: `git gpg-encrypt-setup`/`-verify`/`-restore` instead of the old Ruby-module/script names, `gpg-encrypt::<full-url>` instead of `encrypted-backup::<name>`, and the new Keychain service name. The detailed design rationale (chunking mechanics, remote-helper protocol, KDF comparison against Keybase) now points at the external repo's own `README.md`/`docs/DESIGN.md` instead of duplicating it here.
* *[TechnicalDeepDive.md]* Section 14 trimmed to a summary of the dotfiles-side integration points (env vars, Brewfile tap/formula, fresh-install call sites) plus a pointer to the external tool's own docs -- the four-way tool comparison and git-remote-gcrypt rejection history previously duplicated here now live authoritatively in that repo (which also evaluates two additional alternatives, `git-remote-sealed` and `age`, discovered after this repo's version was written).
* *[Extras.md]* Removed the `setup-encrypted-backup.rb` entry (script no longer exists in this repo); updated `recreate-repository.rb`'s entry to describe the new manual (`git gpg-encrypt-verify`) verification step instead of the removed automatic wrapper-repo detection.
* *[Adoption.md]* Updated § 1.4 and § 2.3.C's encrypted-backup instructions to the new env var names, `gpg-encrypt::<full-url>` remote syntax, `git gpg-encrypt-setup` command, and `git-remote-gpg-encrypt` Keychain service name.
* *[AGENTS.md]* Added `git-remote-gpg-encrypt` and `homebrew-tap` as known related repos (`${PROJECTS_BASE_DIR}/oss/`) -- standalone, not managed by `install-dotfiles.rb`, with their own git history and (for the former) its own adapted copy of this repo's Ruby conventions. Documents the backport relationship: a Ruby-rule change made here may need an equivalent, adapted version applied there too.
* *[.ai/domains/ruby-scripting.md]* Removed `encrypted_backup.rb` from the example list of modules using the `extend self` pattern (file no longer exists).

#### Route `git-gpg-encrypt-restore` through `clone_repo_into`'s unified origin/branch handling instead of duplicating it in fresh-install

* *[files/--HOME--/.shellrc]* `clone_repo_into` now accepts a third, mutually-exclusive `gpg-encrypt::<clone-url>` scheme for its first argument, alongside a plain clone URL and the existing `keybase://` special-case. When given, it invokes `git-gpg-encrypt-restore <url> <target-folder>` directly (bypassing git's own subcommand dispatch, which would otherwise intercept `-h`/`--help`) instead of the caller doing so itself. Origin-remote cleanup (stripping the scratch-path `origin` that a bundle-based restore leaves behind) and branch tracking setup are now unified across both the pre-existing bundle-import path and this new path, instead of being duplicated ad hoc by each caller. Branch enforcement (`target_branch` argument) is likewise now unified across all three paths (network clone, bundle-import, `gpg-encrypt::`) -- previously it only applied to a plain network clone, so a bundle-import or `gpg-encrypt::` restore landing on a branch other than the one requested went silently unenforced; it now falls back to `git switch <target_branch>` (relying on git's normal DWIM remote-tracking-branch lookup) before erroring out. Added upfront validation of the first argument's URL scheme (`https://`, `http://`, `ssh://`, `git://`, `git+ssh://`, `file://`, `keybase://`, `gpg-encrypt::`, or scp-style `user@host:path`), erroring out immediately on anything unrecognized instead of only failing later, deep inside whichever path happened to be taken.
* *[scripts/fresh-install-of-osx.sh]* `_clone_home_repo`/`_clone_profiles_repo` now call `clone_repo_into "gpg-encrypt::${encrypted_repo_url}" ...` instead of calling `git-gpg-encrypt-restore` directly followed by manually adding an `origin`/`origin2` remote -- that remote-naming logic (claim `origin2` instead of `origin` when Keybase is also configured, so `_configure_backup_remote` can still claim `origin` for it) was duplicated across both functions and is now handled once, uniformly, inside `clone_repo_into` itself.
* *[scripts/utilities/git_processor.rb]* Updated the comment above `GitProcessor.clone_repo_into` and its `@param url` doc to describe the new `gpg-encrypt::<url>` special-case in the shell function it delegates to (no Ruby caller uses it yet -- `resurrect-repositories.rb` remains its only consumer, via the pre-existing bundle-import path).

#### Regenerate `.gitignore` from gitignore.io templates; add LSP cache directories to the global gitignore

* *[.gitignore]* Regenerated from `https://www.toptal.com/developers/gitignore/api/vim,emacs,visualstudiocode,sublimetext,jetbrains,macos,linux,windows,ruby`, replacing a handful of hand-maintained entries (`/vendor/`, `/.bundle/`, `/coverage/`) that the generated Ruby template already covers. The project-specific patterns (`*.zwc*`, `/.ruby-lsp/*`, `/.ai/session-state/`, the forced `.envrc`/`lib/` includes) remain below the generated block, unchanged.
* *[files/--HOME--/.gitignore_global]* Added LSP cache/index directories for several language servers not previously covered: `.ruby-lsp/`, `.metals/`, `.bloop/`, `project/**/metals.sbt`, `.elixir_ls/`, `.ccls-cache/` -- each named after a specific language server, so there's no realistic collision risk with an actual project source directory, unlike the generic `bin/`/`lib/` patterns already present elsewhere in this file.

#### Adopting these changes

* Run `brew bundle install` to install the new tap/formula (also removes the direct `gnupg` dependency line, though the package itself stays installed transitively) -- this is now a no-op if you already have `ENCRYPTED_HOME_REPO_URL`/`ENCRYPTED_PROFILES_REPO_URL` set (the common case), but machines with neither set will no longer install `git-remote-gpg-encrypt` automatically.
* Update `.shellrc`: rename `ENCRYPTED_HOME_REPO_NAME='home'`/`ENCRYPTED_PROFILES_REPO_NAME='browser-profiles'` to `ENCRYPTED_HOME_REPO_URL='https://github.com/<you>/home.git'`/`ENCRYPTED_PROFILES_REPO_URL='https://github.com/<you>/browser-profiles.git'` (or your own git host).
* Reconfigure any repo currently using an `encrypted-backup::<name>` remote to the new `gpg-encrypt::<full-url>` scheme: `git remote set-url <name> gpg-encrypt::<full-url>`.
* One-time-per-machine: run `git gpg-encrypt-setup` (replaces `setup-encrypted-backup.rb`). Note the Keychain service name changed (old: `gpg-encrypted-backup`, new: `git-remote-gpg-encrypt`) -- the passphrase will need to be re-entered once per machine: `security add-generic-password -A -a "${USER}" -s 'git-remote-gpg-encrypt' -w`.
* Restart Terminal/iTerm to reload `.shellrc`'s renamed env vars and updated `clone_repo_into` function.
* If you re-run `fresh-install-of-osx.sh` to pick up its `_clone_home_repo`/`_clone_profiles_repo` changes, it is idempotent and safe to run again on an already-configured machine.

---

### 3.2.51

:white_check_mark: Tested on a vanilla macOS machine

#### Expose the gpg+git-bundle encrypted backup as a real git remote via a custom helper; resurrect Keybase so both mechanisms can coexist, gated by env var presence

* *[scripts/git-remote-encrypted-backup]* New custom git remote helper (`man gitremote-helpers`) implementing `capabilities`/`list`/`list for-push`/`fetch`/`push`/`option`, so plain `git push`/`git pull`/`git fetch` work directly against a `encrypted-backup::<repo-name>` URL -- no wrapper script, no manual bundle/encrypt/decrypt steps. Handles `option verbosity <n>`/`option progress {true|false}` (any other option correctly replies `unsupported` per spec) and threads the result through as a `quiet:` flag to `EncryptedBackup.bundle_and_push`/`fetch_and_list_bundle_refs`, so `git push -q`/`--quiet` suppresses `git bundle create`/`unbundle`'s progress meter and the default (verbosity 1) forces it on explicitly rather than relying on tty auto-detection (which was empirically producing no output at all in this remote-helper's plumbing). Redirects its own stdout to stderr for the duration of every `EncryptedBackup` call (a real `IO#reopen` fd-level redirect, covering subprocess output too) so nothing but the intended wire-protocol bytes ever reaches git on the actual stdout stream.
* *[scripts/utilities/encrypted_backup.rb]* `bundle_and_push`/`fetch_and_list_bundle_refs` are now the routine push/pull path (called by the remote helper above), replacing the old `export_and_push`/`fetch_and_rebase` methods (removed, along with their private rebase helpers) and the `push-<basename>.sh`/`pull-<basename>.sh` wrapper scripts (deleted -- `push-vijay.sh`, `push-browser-profiles.sh`, `pull-vijay.sh`, `pull-browser-profiles.sh`). `git bundle create`/`unbundle` now stream live (`CommandUtils.run_interactive` instead of `Open3.capture3`) instead of buffering silently for the multi-minute duration a large repo (500MB+) can take -- `git bundle list-heads` stays captured since its output must be parsed. Fixed a real argument-order bug found while testing this: `--quiet`/`--progress` must precede `<file>` in `git bundle create`/`unbundle`'s own argument syntax -- placing it after (alongside `--all`) makes git misparse it as a rev-list argument and fail with "unrecognized argument".
* *[scripts/utilities/encrypted_backup.rb]* `CHUNK_SIZE_BYTES` reduced from 90MB to 45MB, found via real-world usage: chunks between 50MB-100MB still push successfully (under GitHub's hard 100MB per-file limit), but GitHub's pre-receive hook prints a "GH001: Large files detected... this is larger than GitHub's recommended maximum file size of 50.00 MB" warning on every such push -- non-fatal, but reads exactly like a failure. 45MB keeps every chunk comfortably under the 50MB soft threshold too, eliminating the warning entirely.
* *[scripts/utilities/git_processor.rb]* Added `pull_or_reset(remote:, allow_reset_on_diverged_history:)` -- a generic (not encryption-specific) fetch-then-rebase-or-reset primitive: rebases when there's a common ancestor, hard-resets when history has diverged with none (e.g. after a force-squash), and correctly still reports genuine rebase conflicts as failures rather than blindly resetting over them.
* *[files/--XDG_CONFIG_HOME--/zsh/pull]* `_pull()` now tries a normal `with-retry`-protected `git pull` first (unchanged); only on failure does it check the repo's own `pull.allowResetOnDivergedHistory` git config flag, and only if `true` falls back to `GitProcessor#pull_or_reset(allow_reset_on_diverged_history: true)`. Replaces the deleted `pull-browser-profiles.sh` wrapper for that one repo's routine squash-then-diverge situation.
* *[scripts/utilities/keybase.rb, spec/utilities/keybase_spec.rb]* Restored (Keybase login/repo-create/delete/recreate helpers, and their test suite) -- Keybase is not being deprecated after all; it now coexists with the encrypted backup above as a second, fully independent backup mechanism. `Keybase.username` still derives identity live from `keybase status`, so there is nothing to pre-configure beyond the two repo-name env vars below.
* *[scripts/utilities/env_vars.rb, files/--HOME--/.shellrc]* Both mechanisms are now opt-in per repo, gated purely on env var presence: `KEYBASE_HOME_REPO_NAME`/`KEYBASE_PROFILES_REPO_NAME` and `ENCRYPTED_HOME_REPO_NAME`/`ENCRYPTED_PROFILES_REPO_NAME` all default to `nil` in `EnvVars` (no fallback string) -- commenting out (or unsetting) either pair in `.shellrc` disables that mechanism entirely for that repo. Both pairs are exported (uncommented, active) by default in `.shellrc`, and can be enabled simultaneously so a repo backs up to both.
* *[files/--HOME--/Brewfile]* The `keybase` cask (with its `postinstall:` login-item + CLI-symlink setup) is now conditional on `KEYBASE_HOME_REPO_NAME`/`KEYBASE_PROFILES_REPO_NAME` being set (`keybase_enabled` local, reads `ENV` directly since `brew bundle` inherits the invoking shell's exported environment) instead of always being installed.
* *[scripts/fresh-install-of-osx.sh]* `_ensure_keybase_logged_in`/`_build_keybase_repo_url` restored, and the Keybase cask's CLI-symlink safety net back in `_install_homebrew`. `_configure_encrypted_backup_remote` generalized into `_configure_backup_remote(target_folder, remote_url)` -- a single `origin`-or-`origin2` helper shared by both mechanisms, so either (or both) can be configured on the same repo without fanning into an existing remote's push URLs. `_clone_home_repo`/`_clone_profiles_repo` rewritten to try Keybase first, then the encrypted backup as a fallback (or the only option if Keybase isn't enabled) -- whichever succeeds performs the actual clone, and the other mechanism (if also enabled) is added as an additional remote rather than cloned from again. Fixed a real bug caught by an end-to-end scratch test of this rewrite: a bundle-based encrypted-backup clone leaves **no `origin` remote at all** (confirmed empirically -- `git remote get-url origin` errors "No such remote" immediately after the import; an earlier draft of this fix incorrectly assumed a "bogus path" value and used `remote set-url`, which fails when the remote doesn't exist yet and would have silently left `origin` unconfigured, since that line's exit code wasn't checked) -- now uses `remote add` instead, verified working. Added a parallel "Setup Keybase" step (login, gated on the `KEYBASE_*_REPO_NAME` vars) alongside the existing "Setup encrypted backup" step (now also gated on its own vars instead of always running). Moved the Keychain-passphrase setup reminder from deep inside `_clone_home_repo` to right after `.shellrc` is downloaded in `main()` (only printed when the encrypted-backup vars are set), so users have the full run time to act on it in parallel instead of hitting it cold partway through.
* *[scripts/recreate-repository.rb]* Force-squash-and-push now loops over every configured remote (via `GitProcessor#each_remote`) and force-pushes each individually, instead of only ever pushing to `origin`. A `keybase://` remote is special-cased using the restored `Keybase` module: `Keybase.ensure_logged_in` is checked for every keybase:// remote *before* any destructive local operation (so a login failure is caught before history is squashed away with nowhere to push it), then `Keybase.recreate_repo` explicitly deletes and recreates the repo (rather than relying on push-time auto-creation) before the force-push. Every other remote is just force-pushed directly.
* *[scripts/fresh-install-of-osx.sh, files/--HOME--/.shellrc, scripts/utilities/env_vars.rb]* `DOTFILES_BRANCH` no longer needs to be pre-configured in a fork, mirroring `GH_USERNAME`'s existing pattern -- and confirmed to work identically regardless of which backup mechanism(s) are enabled, since it's entirely about `${DOTFILES_DIR}` (the dotfiles repo itself), unrelated to `${HOME}`/`browser-profiles`. Added `_resolve_dotfiles_branch()`: uses the explicitly-exported value if set (the bootstrap one-liner), otherwise derives it from `${DOTFILES_DIR}`'s currently checked-out branch if the repo already exists locally, otherwise falls back to `'master'` (unlike `GH_USERNAME`, which has no safe default and errors out if unresolvable -- `master` is universally correct for anyone who hasn't deliberately switched branches). Removed the now-dead `export DOTFILES_BRANCH='master'` from `.shellrc` and the unused `EnvVars::DOTFILES_BRANCH` constant (confirmed zero Ruby callers, matching `GH_USERNAME`'s equivalent absence from `env_vars.rb`). `Advanced.md` § 5.6 updated to drop the now-obsolete "edit `.shellrc`" step for testing a branch.
* *[scripts/utilities/cron.rb]* Fixed a real, pre-existing bug in `with_cron_suspended` found while reviewing the change above (which added another `return false unless ...` inside the suspended block, the same pattern that already existed in this file for the single-remote Keybase check): the method's own doc comment claimed cron was "restored via an ensure clause", but the actual implementation used a bare `begin/rescue StandardError`, which does **not** catch a non-local `return` from inside the yielded block (confirmed empirically -- `return` unwinds the stack without raising, so it never reaches `rescue`) -- meaning any early `return false` inside `recreate-repository.rb`'s force-mode block (both the pre-existing Keybase check and the new multi-remote one) left cron suspended indefinitely, with no path to ever resume it. Rewritten to use a real `ensure` clause (extracting the success-path cleanup into a separate private method specifically so no `return` statement ends up textually inside the `ensure` block itself, which would silently swallow an in-flight exception -- a classic Ruby gotcha). Verified all four cases empirically against the real module (normal completion, non-local return, exception, dry-run).
* *[scripts/utilities/core.rb]* Added `tty_available?` (checks `/dev/tty` directly), distinct from the existing `running_in_tty?` (checks `$stdout.tty?`). Used by `EncryptedBackup.prompt_and_store_passphrase` so the interactive Keychain-passphrase prompt still fires correctly when stdout is piped through `tee` (the documented `curl | zsh 2>&1 | tee ...` bootstrap one-liner) -- `/dev/tty` refers to the real controlling terminal regardless of stdout/stderr redirection. Proactively setting the passphrase beforehand (Adoption.md § 3.2) remains the recommended approach; this is a fallback for anyone who forgets that step.
* *[scripts/utilities/macos.rb, scripts/data/capture-prefs-allowed-list.txt, scripts/osx-defaults.sh, files/--ZDOTDIR--/.aliases]* Restored the remaining Keybase references removed earlier on this branch: the `Keybase` login-item entry, the `keybase.Electron` preferences-capture allow-list entry, the `Keybase` `osx-defaults.sh` preferences block, and the `kbgc` (`keybase git gc`) alias helper.
* *[scripts/migrate-repo-to-encrypted-backup.rb]* Deleted -- adding the encrypted backup to a repo is now just `git remote add` + `git push` (see `_configure_backup_remote` above and `KeybaseMigration.md`), no dedicated migration script needed.
* *[files/--HOME--/custom.gitignore]* Redesigned the `.gnupg/` section from a blocklist (only the PRNG seed was ever added this way) to a whitelist: `/.gnupg/*` ignores everything by default, with explicit `!` un-ignores for only the genuine backup-worthy content (`gpg.conf`, `pubring.kbx`, `tofu.db`, `trustdb.gpg`, `private-keys-v1.d/`, `openpgp-revocs.d/`). Matches the same ignore-all-then-whitelist pattern already used for `.local/state/` elsewhere in this file. Safer against anything new gnupg or a plugin ever creates (lock files, the CRL cache, tool-managed keyrings like `asdf-nodejs.gpg`) -- it's ignored by default instead of silently getting tracked until someone notices.
* *[KeybaseMigration.md]* Renamed from `KEYBASE_MIGRATION.md` to match this repo's own PascalCase convention for custom guide docs (`Adoption.md`, `Advanced.md`, `Extras.md`, `TechnicalDeepDive.md`) -- `README.md`/`CHANGELOG.md`/`CONTRIBUTING.md`/`AGENTS.md` are the only root docs that stay ALL-CAPS, since those are GitHub/tooling-recognized special filenames. New guide covering the whole mechanism: overview and security comparison against Keybase, one-time-per-machine setup, adding the backup to a repo, day-to-day usage (including the `origin`/`origin2` separation and its practical implications), vanilla-OS fresh install, troubleshooting, and Q&A.
* *[Adoption.md, TechnicalDeepDive.md, Extras.md, README.md, .github/copilot-instructions.md, .ai/domains/fresh-install.md, .ai/domains/logging-conventions.md, .ai/domains/ruby-scripting.md, .ai/domains/script-depth-tracking.md]* Updated every reference that previously described Keybase as removed/deprecated (from earlier work on this branch, before the resurrection above) -- restored mentions of `scripts/utilities/keybase.rb`, the `kbgc` alias, and `keybase`/`gpg` as sibling example tools, and rewrote the doc sections describing the old "encrypted-backup replaces Keybase" narrative to describe the actual "both are opt-in and can coexist" design. Removed the now-deleted `migrate-repo-to-encrypted-backup.rb`'s `Extras.md` entry and fixed `recreate-repository.rb`'s force-mode description to match its actual multi-remote/`Keybase.recreate_repo` behavior.
* *[Adoption.md]* Fixed a genuine sequencing bug found while reviewing the above: § 2.3.C told readers to run `setup-encrypted-backup.rb` to set the Keychain passphrase, but that script ships inside the dotfiles repo, which hasn't been cloned yet at that point in the guide (§ 2.3 happens entirely before Phase 3's bootstrap clone) -- replaced with the raw `security add-generic-password` command that actually works there, matching what § 3.2 already correctly showed. Added a manual `https://github.com/new` fallback for the `gh repo create` step (no `gh` CLI exists yet on a genuinely vanilla machine either). Also added the previously-missing "old machine" half of the setup: § 1.4 (Phase 1, existing-machine export) now shows the actual `git init`/`git remote add`/`git push` commands needed to create the Keybase and/or encrypted-backup remote(s) *before* Phase 3 can restore from them on the new machine -- previously it only showed a bare `git push` with no remote ever configured. Every step in both sections is now explicitly labeled by which machine (old/existing vs new/target) it runs on.

#### Adopting these changes

* Review `.shellrc`'s new `KEYBASE_HOME_REPO_NAME`/`KEYBASE_PROFILES_REPO_NAME`/`ENCRYPTED_HOME_REPO_NAME`/`ENCRYPTED_PROFILES_REPO_NAME` exports -- comment out whichever mechanism(s) you don't want; both are active by default.
* To add the encrypted backup to an existing repo, see `KeybaseMigration.md`'s "Adding Encrypted Backup to a Repo" section (just `git remote add` + `git push`, no script to run).
* One-time-per-machine: run `setup-encrypted-backup.rb` (or `security add-generic-password -A -a "${USER}" -s 'gpg-encrypted-backup' -w` directly) to store the backup passphrase in the Keychain -- see `KeybaseMigration.md` for the full explanation of why this doesn't sync via iCloud Keychain and must be repeated per machine.
* Restart Terminal/iTerm to reload the `pull`/`kbgc` autoload functions and pick up `.shellrc`'s new env vars.
* If you'd customized `DOTFILES_BRANCH` in your own `.shellrc` (e.g. for testing a branch), that export is now a no-op there -- see `Advanced.md` § 5.6 for the new way to do this (export it in the bootstrap command, or just `git checkout <branch>` locally in `${DOTFILES_DIR}`).
* Run `brew bundle install` if you want the `keybase` cask (re)installed/removed to match your `KEYBASE_*_REPO_NAME` settings.
* Run `ruby scripts/install-dotfiles.rb` to propagate the `custom.gitignore` whitelist redesign into `~/.gitignore`.
* If your own `${HOME}` repo already tracks now-ignored `.gnupg/` junk from before this whitelist redesign (e.g. `asdf-nodejs.gpg`, `crls.d/DIR.txt`), untrack it manually: `git -C ~ rm --cached .gnupg/asdf-nodejs.gpg .gnupg/crls.d/DIR.txt` (check `git -C ~ ls-files .gnupg/` first to confirm what, if anything, still needs it in your own repo).

---

### 3.2.49

#### Reduce subprocess forks in starship's git prompt segments and zsh startup; fix a latent ahead/behind detection bug

* *[files/--XDG_CONFIG_HOME--/starship.toml]* `custom.git_size` now calls `git count-objects -vH | awk ...` directly instead of going through the `git size` alias, skipping the extra fork needed to dispatch/execute the alias's own shell function body (~47ms -> ~25-30ms per `starship timings`). Replaced the `custom.git_sync_status` segment (which forked `git status --porcelain=v2` + `awk`, ~51ms) with `[git_status]`'s native `up_to_date` field -- the same "has upstream, no ahead/behind" check computed by gitoxide with zero subprocess forks. Trade-off: the green "synced" arrow is no longer mutually exclusive with dirty symbols (it now shows whenever there's an upstream with no ahead/behind, even if the tree is dirty), and the rare dirty+ahead/behind combination now renders as two separate yellow pills instead of one merged pill. Note: empirical benchmarking (30-sample interleaved comparison) showed these two custom segments already contributed ~0ms to total prompt latency before this change, since starship renders modules in parallel -- this change reduces total forked processes per render and removes duplicated logic, but does not change measured wall-clock prompt speed.
* *[files/--XDG_CONFIG_HOME--/git/config]* `size` alias: the `GIT_SIZE_QUIET=1` path (used by starship and `path_utils.rb`) no longer computes `rev-parse --show-toplevel`, which was only needed for the non-quiet label -- removes one wasted git fork from every quiet call. `sync-status` alias: replaced the `awk`-based ahead/behind sum (`$3 + $4`) with an exact string match on `# branch.ab +0 -0`, fixing a latent bug where equal ahead/behind counts (e.g. 2 ahead + 2 behind) could numerically cancel to zero and falsely report "synced". Both aliases remain available for interactive/manual use; `sync-status` is no longer called by starship (see above).
* *[files/--HOME--/.shellrc]* Removed the dead `iterm2_mark_prompt_end` function (verified zero callers across the working tree and all 6 remote branches) -- starship's `custom.iterm2_end` segment has inlined its own `printf` since a prior optimization and never actually called it. Fixed the stale comment on `iterm2_mark_prompt_start` (still has one real caller, in `.zshrc`'s initial-prompt mark injection) which incorrectly claimed it was "called by starship". Added `cache_and_source_command_output`, a shared helper (mtime-keyed regenerate -> `recompile_zsh_script` -> `load_file_if_exists`, with atomic `.tmp` + `mv` writes) extracted from 4 nearly-identical inline blocks in `.zshrc`.
* *[files/--ZDOTDIR--/.zshrc]* Refactored the `brew shellenv`, `zsh-patina activate`, and `mise activate` caches to use the new `cache_and_source_command_output` helper (pure extraction, no behavior change -- verified via direct function invocation, forced-staleness regeneration, and a from-scratch `~/.cache` deletion to confirm vanilla-OS behavior). `starship init` is deliberately **not** refactored: it carries a previously-debugged hazard where wrapping its final `source` call in any function risks losing `setopt promptsubst` and silently breaking the prompt -- not worth re-risking for uniformity. Added the same caching to `mole completion zsh`, previously an uncached `eval "$(mole completion zsh)"` fork on every shell start (now keyed on the `mole` binary's mtime, same as the other three).
* *[.ai/instructions.md]* Updated the CHANGELOG "Adopting these changes" reload snippets to include `DEBUG=true` for both the `.shellrc` and `.aliases` reload commands, for verbose confirmation of what reloaded.

#### Adopting these changes

* Restart Terminal/iTerm to reload `.shellrc`/`.zshrc`'s function definitions (removed `iterm2_mark_prompt_end`, added `cache_and_source_command_output` and refactored 4 caching sites), or run `unfunction is_shellrc_sourced; DEBUG=true load_file_if_exists ~/.shellrc` in existing sessions.
* No action needed for the `starship.toml`/`git/config` changes -- both are symlinked (not copied), so edits are read fresh on every prompt render / git invocation, and no `install-dotfiles.rb` run is required since no files were added, deleted, or renamed.

---

### 3.2.48

:white_check_mark: Tested on a vanilla macOS machine

#### Eliminate GH_USERNAME/Keybase pre-configuration, add CI and test coverage, restore basic/advanced docs, remove stale historical narrative from `.ai/`

* *[files/--HOME--/.shellrc, scripts/utilities/env_vars.rb, scripts/fresh-install-of-osx.sh]* `GH_USERNAME` no longer needs to be stored anywhere in a fork. It's typed once into the bootstrap command; `_resolve_gh_username()` derives it automatically on every later run by reading `${DOTFILES_DIR}`'s `origin` remote. Removed the now-dead `EnvVars::GH_USERNAME`/`EnvVars::UPSTREAM_GH_USERNAME` constants (never actually read anywhere). Simplified the upstream-remote setup in `fresh-install-of-osx.sh` to always call `add-upstream-git-config.rb` -- it already no-ops correctly when origin's owner matches, so the separate `GH_USERNAME != UPSTREAM_GH_USERNAME` guard was redundant.
* *[scripts/utilities/keybase.rb, files/--HOME--/.shellrc, scripts/utilities/env_vars.rb, scripts/fresh-install-of-osx.sh, files/--HOME--/Brewfile]* Keybase requires zero pre-configuration now. `Keybase.username`/`ensure_logged_in` derive identity live from `keybase status --json` instead of a stored `KEYBASE_USERNAME` (which previously defaulted to the original author's own account -- a real risk for a fresh fork that edited nothing). Removed `KEYBASE_USERNAME`/`KEYBASE_HOME_REPO_NAME`/`KEYBASE_PROFILES_REPO_NAME` from `.shellrc` and `env_vars.rb` entirely. `fresh-install-of-osx.sh` now installs the Keybase cask unconditionally (same as any other package) and gates actual use on a one-time interactive prompt -- asked only on `FIRST_INSTALL` and only if not already logged in, reading from `/dev/tty` explicitly (since the script runs via `curl | zsh`, plain `read` would read from the script's own stdin instead of the terminal). Every later run is silent: syncs automatically if logged in, skips silently otherwise. Fixed a real bug in the process: a failed/declined Keybase login previously hard-aborted the entire fresh-install (`|| return 1`); it's now a non-fatal warning.
* *[Gemfile]* Added a `ruby '2.6.10'` version pin so Bundler (and Dependabot, if configured later) can never resolve a gem requiring a newer Ruby than this repo's scripts actually support.
* *[.github/workflows/lint.yml, .github/workflows/rspec.yml, .github/workflows/system-ruby-version-check.yml, .github/scripts/check-system-ruby-version.sh, Gemfile, Gemfile.lock, .gitignore]* Added CI: `lint.yml` runs `zsh -n`, `ruby -c`, and `rubocop` on every push/PR to any branch (skipping doc-only changes); `rspec.yml` runs the new test suite the same way; `system-ruby-version-check.yml` runs weekly (plus manual dispatch) to compare the macOS system Ruby against the `Gemfile` pin and files a GitHub issue if Apple/GitHub's runner image ever drifts, since that drift would otherwise only surface the next time someone happens to push. `rubocop` (0.93.1) and `rspec` (3.13.2) are pinned in `Gemfile`/`Gemfile.lock` to versions that install cleanly under Ruby 2.6 (newer releases of both depend on the `prism` parser gem, which requires Ruby >= 2.7).
* *[spec/]* Added an RSpec suite (`spec_helper.rb`, `.rspec`, 7 spec files, 116 examples) covering `Core`, `String`/`Hash`/`Enumerable` extensions, `EnvVars`'s runtime-flag methods, `GitProcessor::GitUrlParser`, and the newly-redesigned `Keybase` module (all external commands mocked -- no real `keybase`/`git` dependency to run the suite).
* *[.github/dependabot.yml, Gemfile, .github/workflows/dependabot-audit.yml, .github/instructions/dependabot-security-review.instructions.md, .github/agents/README.md]* Added automated dependency-update review: `dependabot.yml` enables weekly `bundler` version updates with an explicit 3-day cooldown (matches Dependabot's own default, made explicit here for visibility). `bundler-audit` (pinned to `0.9.3`, verified installable under Ruby 2.6) is added to `Gemfile` and run against every Dependabot PR's updated `Gemfile.lock` by a new `dependabot-audit.yml` workflow, which fails the check on any known CVE and requests a GitHub Copilot code review (`gh pr edit --add-reviewer @copilot`) on every such PR. `dependabot-security-review.instructions.md` is a path-specific Copilot instructions file (`applyTo: Gemfile,Gemfile.lock`) that narrows `.github/agents/security-reviewer.agent.md`'s general script-security checklist down to what's actually relevant for a dependency bump (known CVEs, the Ruby 2.6 ceiling, unexpected transitive dependencies, gem source/provenance, pin-vs-range changes) -- Copilot reads it natively for any PR touching those two files, no manual prompting required. `.github/agents/README.md` documents this as the one automated exception to the "these agents are manual-invocation-only" rule that governs the other three agent files.
* *[README.md, Adoption.md, Advanced.md]* Restored the basic/advanced documentation split: `README.md` trimmed from 141 to ~50 lines; `Adoption.md` now covers only the basic path (Phases 1-3: prepare, fork/customize, first-time setup), with Phase 2's required-customization step reduced to the one unavoidable value (`GH_USERNAME`, typed into the bootstrap command -- no file edit, no GitHub-UI squash dance required for a plain fork); Phases 4-5 (ongoing maintenance, staying up-to-date) moved to a new `Advanced.md`. Phase 3.1's pre-flight checklist now explicitly separates hard requirements (FileVault, Full Disk Access -- the script aborts without them) from conditional (`mas` login) and soft-recommended (Accessibility permission) items, instead of labeling all of them "recommended."
* *[Extras.md]* Rewrote the "Git hook customizations" section -- it previously documented a `post-push-<repo>.sh` hook as if it worked, directly contradicting `Advanced.md`/`.ai/domains/git-config.md` ("git has no `post-push` hook, this is intentional upstream design"). Now points to `Advanced.md`'s wrapper-function pattern instead of duplicating (and contradicting) it.
* *[CONTRIBUTING.md]* Fixed every link in the Table of Contents (9 of 9 were broken) -- every heading is emoji-prefixed, so the real GitHub anchor needs a leading hyphen (`#-getting-started`, not `#getting-started`) that the TOC omitted.
* *[README.md, TechnicalDeepDive.md, AGENTS.md, .ai/context.md]* Corrected a stale shell-startup performance claim. Verified empirically (20-run average, `time zsh -i -c exit`, Apple M3 Pro): actual current startup is ~30ms, matching the original README claim -- `.ai/context.md`'s "78-87ms average" figure (which several other docs had started citing as "current") was itself a stale June 2026 snapshot, superseded by later optimization work and never updated.
* *[Adoption.md, Extras.md, TechnicalDeepDive.md]* Fixed several broken cross-file links: `Adoption.md`'s link to a README section deleted during the restructuring above; two double-hyphen anchor mismatches in `Extras.md` pointing at `TechnicalDeepDive.md`; `TechnicalDeepDive.md`'s own Table of Contents self-reference for its `.shellrc`/`.aliases` architecture section.
* *[Adoption.md, Extras.md]* Reduced incidental references to the maintainer's personal GitHub/Keybase usernames in illustrative examples (replaced with generic placeholders), while keeping the handful of references that are functionally required (e.g. the actual upstream repo URL to fork from, and the bootstrap command that must show a real, working default for copy-paste use).
* *[.ai/context.md, .ai/domains/ruby-scripting.md, .ai/README.md, .github/agents/README.md]* Removed stale historical narrative that no longer serves future work: `.ai/context.md` shrank from a 505-line "session journal" (dated bug-fix write-ups, optimization milestones, a duplicated copy of rules that already live in `.ai/domains/`) to 173 lines of durable navigation/reference material, since every rule it restated is already the authoritative version in the relevant `domains/` file. Removed a 76-line dead "Legacy Single-Mode" Ruby script template from `ruby-scripting.md` (superseded by the mandatory dual-mode pattern, kept "for reference" only). Updated stale "historical insights" framing of `.ai/context.md` in `.ai/README.md` and `.github/agents/README.md` to match its new purpose. Kept the handful of historical notes that inform genuinely future-relevant work (e.g. the Antidote `.zwc` compilation constraint, the Ruby-migration rebase/refactoring methodology).
* *[.ai/REBASE-AND-REFACTORING-METHODOLOGY.md, .ai/instructions.md]* Added two new generalized workflow sections: "Forward Rebase: Catching Up a Branch Chain from Its Parent" (bringing a WIP conversion branch up to date with its own parent branch, not necessarily `master`, including reusing new parent-branch utilities and stripping file-extension-conversion noise from docs/comments) and "Backporting: Bringing Branch Improvements Back to Master" (landing generally-useful improvements from WIP branches onto `master` without merging their incomplete conversion work). Both codify rules from previously-external prompt files so they no longer need to be kept outside the repo.
* *[scripts/software-updates-cron.rb]* Added an hourly `zsh-patina restart` cron step -- the daemon can die after OS sleep/wake or a crash, and the existing `.zshrc` startup check only ever notices on the *next new* shell; this covers the gap for already-open terminal sessions.
* *[files/--ZDOTDIR--/.zshrc]* Simplified the `_check_patina_restart` function from a ~65-line `pgrep`/`ps`/`zstat` mtime-comparison dance down to an unconditional, idempotent `zsh-patina restart` call -- `zsh-patina restart` already handles both "not running" and "config changed" cases internally, so the extra bookkeeping added no value.
* *[CHANGELOG.md]* Fixed the intro line's link to the README (anchor changed when README was restructured above).

#### Adopting these changes

* Restart Terminal/iTerm to pick up the `.shellrc`/`.zshrc` changes (removed env vars, simplified `zsh-patina` check).
* If you're re-running the bootstrap command on a machine that already has this repo cloned, you no longer need `GH_USERNAME` in the command at all -- it's derived automatically. It's still required for a genuinely new/vanilla machine.
* If you use Keybase, nothing to do -- your existing login is picked up automatically. If you don't, nothing changes either; you'll just see a new one-time prompt on your next `FIRST_INSTALL` run (never on ordinary re-runs).
* Run `bundle install` once (see the new `Gemfile`) if you want to run `rubocop`/`rspec`/`bundler-audit` locally -- CI does this automatically.
* If you enable Dependabot for your fork, its `bundler` PRs will now be audited and Copilot-reviewed automatically; no setup needed beyond having Dependabot enabled and (optionally) Copilot code review enabled for the repository.

---

### 3.2.47

#### Backport general fixes discovered while working on the encrypted-backup feature

* *[scripts/utilities/git_processor.rb]* Added a `read_only:` parameter to `_execute`/`run_alias` -- dry-run mode was incorrectly mocking pure query commands (`config_value`, `current_branch`, `shallow?`, `ref_format`, `each_remote`, `tag_exists?`, `status`, `ls_tree`, `commit_count`), silently returning empty/nil instead of real data even though no mutation was involved. Added `remove_remote`, `fetch`, `rebase`, `common_ancestor?`, and `reset_hard` as new reusable query/mutation methods. Fixed a stale "safe to delete remote" message in `_verify_file_lists_match` to "safe to force-push" (the message is generic and applies to any repo, not just ones with special remote-recreation behavior).
* *[files/--HOME--/Brewfile]* Restored the `antidote` formula's `postinstall:` hook (`update_antidote_and_regenerate_plugin_bundle`) -- accidentally dropped in an unrelated earlier commit (moving `.aliases` from `${HOME}` to `${ZDOTDIR}`), which silently disabled automatic antidote plugin updates on `brew install`/`brew upgrade`. Also added a `postinstall:` hook for `zsh-patina` (`zsh-patina restart`) so the daemon picks up binary upgrades immediately instead of only reacting to config-file changes.
* *[files/--HOME--/.shellrc]* Added `set_gnupg_folder_permissions` (mirrors `set_ssh_folder_permissions`): sets `700`/`600` permissions on `${HOME}/.gnupg` and its contents, since gpg treats a world/group-readable homedir as unsafe and private key material under `private-keys-v1.d/*.key` can otherwise end up world-readable.
* *[scripts/fresh-install-of-osx.sh]* Calls `set_gnupg_folder_permissions` alongside `set_ssh_folder_permissions` at both existing call sites (early in `main()`, and after a successful home-repo clone).
* *[.ai/domains/fresh-install.md, .ai/domains/shell-scripting.md, .ai/instructions.md, .github/agents/ruby-script-reviewer.agent.md, .github/agents/shell-script-reviewer.agent.md, Adoption.md, Extras.md, README.md]* Removed stale references to `scripts/post-brew-install.rb`, deleted in an earlier, unrelated commit ("Move all post-install logic to Brewfile postinstall hooks") but never fully scrubbed from the docs. Rewrote the "Antidote in Fresh Install" section and the `bupc` example in `shell-scripting.md` to describe the actual current mechanism (Brewfile `postinstall:` hook + `software-updates-cron.rb`, not a separate script). Renumbered the fresh-install step lists in `Adoption.md`/`README.md` accordingly, and dropped a false "mise language versions" claim (no such step exists anywhere in the codebase).
* *[Extras.md]* Fixed a broken `recreate-repo.rb` table-of-contents anchor (should be `recreate-repository.rb`) and removed a dangling `setup-git-remote-gcrypt.rb` TOC entry pointing at a section/file that never existed -- both pre-existing bugs unrelated to this change.
* *[.ai/domains/fresh-install.md]* Removed a stale "See copilot-instructions.md -- Keybase / SSH section" cross-reference; no such section exists in that file.
* *[.ai/domains/ruby-scripting.md, docs/ruby-static-analysis.md]* Fixed script-invocation examples to use bare invocation (`add-upstream-git-config.rb`, not `ruby scripts/add-upstream-git-config.rb`) -- `${DOTFILES_DIR}/scripts` is already in `PATH` on any bootstrapped machine. Added a comment to the CI example in `ruby-static-analysis.md` explaining why that context still needs the explicit `ruby` invocation.

#### Adopting these changes

* Restart Terminal/iTerm (or run `unfunction is_shellrc_sourced; load_file_if_exists ~/.shellrc`) to pick up the new `set_gnupg_folder_permissions` function.

---

### 3.2.46

#### Fix keybase login-status check and switch opencode to custom tap

* *[scripts/utilities/keybase.rb]* `ensure_logged_in`'s already-logged-in check was comparing against a JSON key/value shape that never matched the CLI's actual output (wrong key casing, missing quotes around the value), so it always fell through to a redundant `keybase login`. Replaced the substring match with `JSON.parse(status_json)` and compares `status['Username']`/`status['LoggedIn']` directly -- verified against live `keybase status --json` output.
* *[files/--HOME--/Brewfile]* Replaced `brew 'opencode'` with `brew 'anomalyco/tap/opencode', trusted: true`.

---

### 3.2.45

#### Genericize browser profile chrome handling

* *[files/--PERSONAL_PROFILES_DIR--/.envrc, files/--PERSONAL_PROFILES_DIR--/custom.gitignore, scripts/utilities/profiles_repo.rb]* Generalized the chrome-folder glob pattern from `*Profile/Profiles/DefaultProfile/chrome` to `*Profile/Profiles/*Profile/chrome`, so adopters who haven't followed the `DefaultProfile` naming convention still get their chrome folders discovered, upstream-configured, and gitignored. Applied consistently to the `.envrc` chrome-folder-upstream setup (including the disabled natsumi-browser example), the `.gitignore` pattern, and `ProfilesRepo.find_chrome_folders`.

#### Adopting these changes

* Run `install-dotfiles.rb` which should update the `${PERSONAL_PROFILES_DIR}/.gitignore`.
* Run `allow_all_direnv_configs` so that the `${PERSONAL_PROFILES_DIR}/.envrc` changes are picked up and executed.

---

### 3.2.44

#### Fix vanilla-OS bootstrap: clone_repo_into depended on git aliases before they exist

`clone_repo_into`'s very first bootstrap-time call (cloning the dotfiles repo itself, before `install-dotfiles.rb` has symlinked `${XDG_CONFIG_HOME}/git/config` into place) unconditionally used the `with-retry`, `migrate-reftable`, `unshallow`, `maintain`, and `siu` git aliases -- all defined in that same not-yet-present config file. On a genuinely vanilla OS this broke bootstrap entirely: `git with-retry ...` fails at alias resolution itself ("not a git command"), so the wrapped `git clone` never ran at all. The other two bootstrap-time callers (Keybase home/profiles repo clones) are unaffected -- they run after `install-dotfiles.rb`, once the config exists.

* *[files/--HOME--/.shellrc]* `clone_repo_into`'s network-clone path now checks `git config --get alias.with-retry` first: falls back to a plain, unwrapped clone (no retry/hang protection) only when the alias is unavailable, instead of silently never cloning at all.
* *[files/--HOME--/.shellrc]* The post-clone `migrate_git_repo_to_reftable`/`unshallow`/`maintain`/`siu` block is now guarded behind a single `git config --get alias.maintain` check (a reliable proxy for all four, since they share the same config file) -- skipped entirely when unavailable, rather than aborting the whole function/script under `set -e`. Every subsequent `clone_repo_into` call (this repo once `install-dotfiles.rb` has run, or any other repo) runs the full path normally.
* *[files/--HOME--/.shellrc, scripts/fresh-install-of-osx.sh, Adoption.md, .ai/domains/fresh-install.md, .ai/domains/git-config.md]* Corrected stale `~/.gitconfig`/`${HOME}/.gitconfig` comments and prose to reference the actual location, `${XDG_CONFIG_HOME}/git/config` (this repo has never used `~/.gitconfig`).

Verified via a simulated vanilla-OS environment (stripped `HOME`/`XDG_CONFIG_HOME`, no reachable git config): confirmed `with-retry` fails at alias resolution as described, confirmed the fallback clone now succeeds where it previously wouldn't have run at all, and confirmed the post-clone alias block is skipped cleanly instead of aborting under `set -euo pipefail`.

---

### 3.2.43

#### Document and apply additional Ruby/shell performance optimization patterns

* *[.ai/domains/ruby-scripting.md]* Added four new optimization patterns: Loop-Invariant Hoisting (compute once before a loop, not per-iteration), Set vs Array for `.include?` membership checks (O(1) vs O(n)), Enumerable Chains (`.select{}.any?`/`.sort.first` -> `.any?{}`/`.min`, avoiding intermediate collection allocation), and Early-Exit Before Expensive Computation (cheap guard before expensive work).
* *[scripts/utilities/git_workspace.rb]* Hoisted `search_roots` out of a nested loop in `find_git_repos` and converted it to a `Set`; `.sub` -> `.delete_prefix` in `regenerate_repo_aliases`.
* *[scripts/resurrect-repositories.rb]* Hoisted Regexp compilation out of `_apply_filter`'s per-repo loop; extracted the env-var reverse-lookup order to a frozen constant.
* *[scripts/utilities/git_processor.rb]* Regex-based suffix strip -> `.delete_suffix` in `remote_repo_name`.
* *[scripts/utilities/colorizable.rb]* `.gsub` -> `.sub` in `replace_home_path_with_tilde` (runs on nearly every logged path).
* *[scripts/install-dotfiles.rb]* `.gsub` -> `.sub` for the `custom.git*` filename transform (runs once per file in the `files/` tree walk).
* *[scripts/cleanup-browser-profiles.rb]* Hoisted the two cleanup-pattern file reads out of the per-browser-profile loop.
* *[scripts/utilities/logging.rb]* `emit` now checks `LOG_FILE` presence before its log-level regex detection and ANSI-stripping, which were previously computed unconditionally on every log call.
* *[files/--HOME--/.shellrc]* `_resolve_absolute_path`'s bash-fallback branch: 3 `dirname`/`basename` forks replaced with `${p%/*}`/`${p##*/}`; `_call_ruby_cron`'s loop variable `arg` declared `local`.
* *[files/--ZDOTDIR--/.aliases]* Declared `local` for 3 previously-leaking for-loop variables: `arg` in `parse_folder_and_switches` and `_call_ruby_git_workspace`, `f` in `implode`.

Found via a full audit of all Ruby/shell scripts across `${DOTFILES_DIR}`, `${PERSONAL_BIN_DIR}`, and `${PERSONAL_CONFIGS_DIR}`; all fixes are behavior-preserving (verified with rubocop/reek, `bash -n`/`zsh -n`, and functional smoke-tests).

#### Add safer force-push alias and reflog-based push safety check

* *[files/--XDG_CONFIG_HOME--/git/config]* Added `pushf` alias (`push --force-with-lease`) as a safer, easy-to-reach-for alternative to `push --force`. Added `push.useForceIfIncludes = true`, which strengthens `--force-with-lease` pushes by also verifying via reflog that the remote-tracking tip is an ancestor of what's being pushed, not just that the remote currently matches it -- has no effect on plain `--force`. Note: relies on local reflog history, which `gc.reflogexpire`/`gc.reflogexpireunreachable` (already set to `2.weeks.ago` in this repo) can age out, occasionally requiring `--no-force-if-includes` as a fallback for an otherwise-legitimate force-push.

#### Adopting these changes

* Restart terminal (or run `unfunction is_shellrc_sourced; load_file_if_exists ~/.shellrc` and `unfunction is_aliases_sourced; load_file_if_exists ${ZDOTDIR}/.aliases`) to pick up the `.shellrc`/`.aliases` fixes in existing sessions.

---

### 3.2.42

#### Add git bundle export/import support to resurrect-repositories.rb

New "nuclear option" backup/restore mechanism for repos where a normal clone from the remote is unreliable (e.g. intermittently corrupting large clones), integrated directly into the existing YAML-driven resurrect workflow via a new `bundle` key -- no separate script or manual timing to worry about. Bundle import shares the exact same clone-plumbing and post-clone pipeline as a network clone (temp-then-move technique, reftable migration, maintenance, submodule updates) via the shell `clone_repo_into` function, with zero duplication between the two clone sources.

* *[scripts/resurrect-repositories.rb]* Added a `bundle` (optional) key to the YAML repo-entry schema -- a path to a local git bundle file, expanded the same way as `folder` (supports `${VAR}` env-var substitution).
* *[scripts/resurrect-repositories.rb]* Added a new `-b`/`--bundle-export CONFIG_FILE` mode: exports a bundle for every entry that has a `bundle` key, using the repo at `folder` as the source.
* *[scripts/resurrect-repositories.rb]* `-r` (resurrect) mode: `_resurrect_each` makes a single `GitProcessor.clone_repo_into(remote_url, dir, bundle: repo.bundle)` call -- the shell function internally decides the source: if `folder` is not yet a git repo *and* the configured `bundle` file exists on disk, it imports from the bundle instead of cloning `remote` over the network -- much faster/more reliable for huge repos. If `folder` is already a git repo, the bundle is bypassed entirely (normal `remote`-based path used), so this never triggers a surprise reimport on routine re-runs.
* *[scripts/resurrect-repositories.rb]* Fixed `_resurrect_each` to handle a pre-existing repo with a missing `origin` remote gracefully -- previously this was treated as a fatal "could not verify origin remote URL after cloning" error even though the repo folder existed and was otherwise usable. Now adds the remote from config instead of failing, mirroring the existing `other_remotes` handling just below it. This is exactly the state a bundle import leaves a repo in (see below), so both happen automatically in the same `-r` run with no separate step needed.
* *[files/--HOME--/.shellrc]* `clone_repo_into` takes a new optional 4th argument, a local bundle file path: `clone_repo_into <repo-url> <target-folder> [branch] [bundle-file]`. When the target isn't yet a git repo and the bundle file exists, it's used instead of `<repo-url>` -- skipping the shallow/blob-filter/single-branch clone args and `with-retry` wrapping (neither applies to a local file with no network flakiness), but sharing everything after the initial clone: the temp-then-move technique, working-tree population, `.git/HEAD` `.invalid` fixup, reftable migration, `unshallow`+`maintain`, and submodule update. Also strips the bogus `origin` that `git clone <bundle-file>` sets to the literal bundle path -- reconfigured immediately afterward by the `resurrect-repositories.rb` fix above.
* *[scripts/utilities/git_processor.rb]* `GitProcessor.clone_repo_into` gained a `bundle:` keyword arg, passed through as the shell function's 4th positional arg (with an empty `branch` placeholder inserted when needed to preserve positional alignment). Added `#bundle_create(file:)` for exporting.
* *[scripts/utilities/git_processor.rb]* Two bugs found and fixed via real-world testing with a 6GB bundle (not caught by static analysis or synthetic tests), both inside `clone_repo_into`'s shared post-clone logic:
  - `checkout-index -a` intentionally returns a non-zero exit status when it skips existing files ("already exists, no checkout") -- handled via `checkout-index -a 2>/dev/null || true`, confirmed correct for the bundle path too.
  - `.git/HEAD` retained a `ref: refs/heads/.invalid` placeholder after the raw `.git` swap (the `mv` bypasses git's normal post-clone finalisation for reftable repos) -- git resolves this internally (`status`/`read-tree`/`checkout-index` all work fine regardless), but tools that read `.git/HEAD` directly (e.g. shell prompts) do not. `clone_repo_into` writes the real `symbolic-ref HEAD` value back to the file; confirmed this fixup applies correctly to the bundle path too.
* *[Extras.md]* Documented the `bundle` YAML key and the `-b` export mode under `resurrect-repositories.rb`'s existing section.
* *[Adoption.md]* Documented the `bundle` key as an optional shortcut for huge/slow repos in the old-machine-to-new-machine adoption flow: add `bundle` + export via `-b` + manual transfer (AirDrop, etc.) in Phase 1.3; the existing resurrect step (Phase 3.2 step 9) automatically picks it up on the new machine -- no separate command, no timing window, no failure mode (falls back to a normal clone if the file isn't there yet).
* *[README.md]* Added a brief mention of the optional bundle-export shortcut to the "How to Adopt This System" phase summary, for readers who haven't yet clicked through to Adoption.md.

Verified end-to-end with a real 6GB bundle: `-b` export, `-r` import (repo didn't exist yet -> bundle path taken automatically via `clone_repo_into`, which also ran reftable migration/maintenance/submodule update inline), `origin` stripped then re-added, `upstream` added from `other_remotes`, and `git fo` successfully fetching from both `origin` and `upstream` afterward -- all via a single `resurrect-repositories.rb -r` invocation. Also verified the export/import round-trip is faithful: re-exporting an imported repo (via `-b`) produces a bundle with an identical ref list (204 refs, confirmed via `git bundle list-heads` diff) to the original -- the two bundle files are not byte-identical (git's pack compression is not guaranteed reproducible across separate `bundle create` invocations), but this is expected and not a functional issue. Also verified the network-clone path (bootstrap-critical, used by `fresh-install-of-osx.sh` for the dotfiles/home/profiles repos) is unaffected by the bundle-support changes to `clone_repo_into` -- confirmed via a direct call against a real public repo.

#### Adopting these changes

* Restart terminal (or run `unfunction is_shellrc_sourced; load_file_if_exists ~/.shellrc`) to pick up the `clone_repo_into` changes in existing sessions.

---

### 3.2.41

#### Fix PATH ordering so Homebrew appears before system binaries

* *[files/--HOME--/.shellrc]* Added a zero-fork `export PATH="${HOMEBREW_PREFIX}/bin:${HOMEBREW_PREFIX}/sbin:${PATH}"` immediately after `HOMEBREW_PREFIX` is determined. Previously `.shellrc` only exported `HOMEBREW_PREFIX` without ever prepending it to `PATH` -- the richer `brew shellenv` caching that actually reordered `PATH` lived only in `.zshrc`, which only runs for interactive shells. Any non-interactive context that sources `.shellrc` directly (cron jobs, scripts, direnv's bash subshell) inherited whatever base PATH it started with, `/usr/bin` first, exactly matching `brew doctor`'s "`/usr/bin occurs before /opt/homebrew/bin in your PATH`" warning. Interactive shells were unaffected by this gap and already ordered correctly via `.zshrc`'s existing `brew-shellenv-cache.zsh` mechanism; this addition is harmless there too since the final `typeset -gU ... PATH path ...` in `.zshrc` dedupes the result.
* *[files/--HOME--/.shellrc]* `load_file_if_exists` now calls `recompile_zsh_script` on the target file before sourcing it, keeping the `.zwc` bytecode cache in sync in every context that sources a file this way -- not just the interactive shells covered by `.zlogin`'s bulk recompile pass. Measured overhead is negligible (~0.05ms per call, no fork; only actually recompiles when stale).
* *[files/--HOME--/.shellrc]* Fixed a latent bug in `recompile_zsh_script` this change exposed: `zrecompile` was only ever `autoload`ed by `.zshrc` (interactive shells), so any caller reaching `recompile_zsh_script` without `.zshrc` having run first (cron jobs, scripts, the `load_file_if_exists` safeguard above from a non-interactive context) called an undefined function that was silently swallowed by the existing `|| true`, appearing to succeed while never actually writing a fresh `.zwc`. Now guards `autoload -Uz zrecompile` behind `is_zsh` (idempotent, no fork) right before the recompile attempt.
* *[files/--HOME--/.shellrc]* Fixed a stale comment on `load_file_if_exists`'s `source` call describing a `|| true` pattern that hasn't existed since the line was changed to `|| warn "..."` in an earlier commit.

#### Fix widespread bash-compatibility bugs found via a full `.shellrc` POSIX/bash audit

Prompted by the `load_file_if_exists` work above, did a systematic audit of every zsh-specific construct in `.shellrc` for correctness under bash (direnv's `.envrc` sources this file in a bash subshell, and any script may `source ~/.shellrc` directly from bash). Found and fixed several bugs where bash silently produced wrong results with no error at all, plus a few where bash failed to even parse the file. See `.ai/domains/shell-scripting.md`'s new "Bash Compatibility Gotchas Discovered in `.shellrc`" section for the full catalog with confirmed repro commands for each.

* *[files/--HOME--/.shellrc]* `_log_indent`: `[[ -v "arr[key]" ]]` broke bash's own `[[ ]]` parser at *definition time* -- confirmed this is not fixable with an `is_zsh` guard (bash must tokenize a function's body to find its closing brace when defining it, even if never called), so the entire file failed to source under bash. Replaced with `[[ -z "${arr[key]:-}" ]]` (emptiness check instead of existence check).
* *[files/--HOME--/.shellrc]* `section_header`: `${+_SECTION_STYLES[...]}` (zsh "is-set" flag) parses under bash but fails at runtime with `bad substitution`. Guarded the whole associative-array-based styling behind `is_zsh`; bash now falls back to a plain unstyled header.
* *[files/--HOME--/.shellrc]* `is_empty_array`/`is_non_empty_array`/`join_array`: `${(P)1}`/`${(@P)...}` (zsh indirect-parameter expansion for pass-array-by-name) parses under bash but fails at runtime. Added an `eval`-based indirect-reference fallback portable to bash 3.2 (macOS's default `/bin/bash`, no namerefs, no associative arrays).
* *[files/--HOME--/.shellrc]* Added `_array_last`/`_array_pop_last` helpers (portable stack peek/pop) to replace `arr[-1]` (negative indexing needs bash 4.3+) and `${(@)arr[1,-2]}` (zsh-only slice syntax) in `step_end`.
* *[files/--HOME--/.shellrc]* Added `_epoch_seconds`/`_strftime` helpers (zsh: `${EPOCHSECONDS}`/`strftime`, zero-fork; bash: `date +%s`/BSD `date -j -f '%s'`, forking) to replace direct `${EPOCHSECONDS}`/`strftime` references in `current_timestamp`, `current_timestamp_for_filename`, `print_script_duration`, `step_timing_init`, `step_start`, `step_end`, and `clone_repo_into`. Both are simply undefined under bash -- `${EPOCHSECONDS}` silently expands to an empty string (no error), which was previously producing `0s` durations in every timing output under bash instead of the correct elapsed time.
* *[files/--HOME--/.shellrc]* Added `_resolve_absolute_path` helper to replace `${var:A}` in `is_file_older_than` and `recompile_zsh_script` -- the most dangerous bug found: bash does not error on `${var:A}`, it silently interprets `:A` as substring-offset arithmetic (undefined identifier defaults to `0`), so `${var:A}` == `${var:0}` == the original string, completely unresolved. The bash fallback is a `readlink`-loop + `cd ... && pwd -P`, with no dependency on GNU `readlink -f`/`realpath` (neither of which macOS ships by default).
* *[files/--HOME--/.shellrc]* `append_to_path_if_dir_exists`: zsh's `path+=...` (tied to `${PATH}`) silently created an unrelated ordinary scalar variable under bash, never touching `${PATH}` at all. Bash now manipulates `${PATH}` directly with an idempotent dedup check. `append_to_fpath_if_dir_exists` is now a documented **intentional no-op** under bash -- bash has no `${FPATH}`/function-autoloading concept at all, so there is nothing meaningful to fall back to.
* *[files/--HOME--/.shellrc]* Added a "BASH COMPATIBILITY" note to the file's top-level header comment summarizing the three failure classes (silently-wrong / parses-but-fails-at-runtime / breaks-the-parser) for future editors.
* *[.ai/domains/shell-scripting.md]* Corrected the existing "`is_zsh` guards are for parse-time zsh-only syntax only" section, which had factually inaccurate examples: `${(j.:.)array}` and `(( $+functions[...] ))` are NOT parse-time failures (confirmed via `bash -n`, both parse fine) -- they are runtime-only issues that a plain `is_zsh` guard correctly handles. Replaced with the genuine parse-time-breaking example found in this audit (`-v "arr[key]"`).
* *[.ai/domains/shell-scripting.md]* Added the new "Bash Compatibility Gotchas Discovered in `.shellrc`" section: three-class catalog (silently-wrong-no-error / parses-but-runtime-only / breaks-bash's-parser) with confirmed repro commands and the fix used for each, plus a general auditing principle (`bash -n` first for Class 3, then actually *execute* and diff output against zsh for Class 1, since a clean parse and a clean run with no visible errors do not mean the output is correct).

Verification: `zsh -n`/`bash -n` clean, clean `source` under both shells (exit 0), and a full functional regression (8 affected functions) producing identical output in both shells.

#### Adopting these changes

* **Recommended:** Quit and restart Terminal/iTerm2 entirely (not just open a new window/tab). A new window is sufficient on its own -- it's a completely fresh shell process, so `is_shellrc_sourced` isn't defined yet and `.shellrc` runs from scratch -- but leaving old windows open risks switching back to one and assuming the fix is live when that session already sourced the old `.shellrc` before this change existed.
* To fix an already-open session in place instead of restarting: run `unfunction is_shellrc_sourced; load_file_if_exists ~/.shellrc`. Removing `is_shellrc_sourced` clears the guard that would otherwise make a plain re-source a no-op; `load_file_if_exists` then recompiles the `.zwc` (via the `recompile_zsh_script` fix above) and re-sources `.shellrc` in one step.

---

### 3.2.40

#### Convert git reftable migration to git alias for run-all.rb compatibility

Converted `GitProcessor.migrate_refs_to_reftable` from Ruby implementation to a standalone git alias, enabling multi-repo migrations via `run-all.rb` and simplifying the codebase.

**Changes:**

* *[files/--XDG_CONFIG_HOME--/git/config]* Added `migrate-reftable` alias that checks current ref format, runs `git refs migrate --ref-format=reftable` if needed, and cleans up legacy loose refs after successful migration
* *[files/--HOME--/.shellrc]* Updated `migrate_git_repo_to_reftable` function to delegate to `git migrate-reftable` instead of calling Ruby via `call_ruby_utility`
* *[scripts/utilities/git_processor.rb]* Removed Ruby implementation (64 lines deleted):
  - Removed `GitProcessor.migrate_to_reftable(folder:)` class method
  - Removed `migrate_refs_to_reftable` instance method
  - Removed `_cleanup_legacy_refs` private helper method

**Benefits:**

* ✅ Callable from `run-all.rb`: `all migrate-reftable` now works across all repos
* ✅ Simpler implementation: Pure shell, no Ruby dependency
* ✅ Smaller codebase: Net -40 lines removed
* ✅ Consistent with other git operations: Follows standard `<dir>` argument pattern

**Usage:**

```bash
# Single repo
git migrate-reftable /path/to/repo

# Multi-repo via run-all.rb (NEW!)
all migrate-reftable

# Current directory
git migrate-reftable
```

#### Add hang/stall protection across all git fetch/pull/push/clone paths, remove dead aliases

Replaced the original "corrupted objects" framing of `git unshallow` failures with a proper diagnosis based on real-world debugging: most fetch/clone failures observed in this environment were either (a) indefinite network stalls (VPN/MTU black-holes -- the process hangs at 0% CPU and never exits) or (b) a partial/blobless clone fetching from a non-promisor remote before its blobs were fully backfilled (a documented git protocol limitation, not local corruption). Rebuilt the retry/repair infrastructure around these actual root causes, then extended it to every other fetch/pull/push/submodule code path in this codebase that had the same unprotected pattern.

**New reusable primitives:**

* *[files/--XDG_CONFIG_HOME--/git/config]* Added `kill-process-tree <pid>` -- recursively kills a process and all descendants (a stalled `git fetch` may have already spawned an `ssh`/`git-remote-https` helper subprocess that a plain `kill -9` would orphan)
* *[files/--XDG_CONFIG_HOME--/git/config]* Added `with-retry <timeout-secs> <max-attempts> <stderr-file> <progress-path|-> <command...>` -- runs any command with an **inactivity** timeout rather than a fixed wall-clock timeout: polls `<progress-path>`'s on-disk size (via `du -sk`) every 5s and resets the timeout clock on growth, so a transfer that is merely slow is never killed, only one that is genuinely stalled. Bounded overall by a 10x hard cap. Kills via `kill-process-tree`, disowning the backgrounded job only in the timeout/kill branch (not immediately after backgrounding) -- this avoids a leaked shell "Killed: 9" job-control message on the kill path while still preserving `wait`'s real exit status on the normal completion path (disowning immediately after backgrounding silently breaks `wait`'s exit status, converting every command failure into a false "success" -- confirmed empirically: `false & disown $!; wait $!` reports exit 0, not 1)

**Restructured fetch mechanism:**

* *[files/--XDG_CONFIG_HOME--/git/config]* `fo` is now the one robust fetch mechanism in this config -- `unshallow`, `pull-safe`, `upreb`, `antidote.rb` (via `GitProcessor`), and `pullsub` all delegate to it instead of calling `git fetch`/`git fetch --all` directly:
  - Sweeps stale `tmp_pack_*`/`tmp_obj_*` files from `.git/objects` left by a previously-killed fetch (`with-retry`'s `SIGKILL` bypasses git's own cleanup-on-signal handling, so these otherwise accumulate indefinitely -- observed multiple gigabytes of orphaned pack files on one affected repo). Gated to files older than 15 minutes so a genuinely-concurrent fetch is never touched.
  - Widens shallow single-branch tracking (`remote set-branches '*'`) for all remotes
  - Always fetches the **promisor remote first** if the repo is a partial/blobless clone: fetching a non-promisor remote (e.g. `upstream` in a fork) before the promisor's blobs are fully backfilled can fail with `did not receive expected object <sha>` / `invalid index-pack output`, since the non-promisor remote may build thin-pack deltas against base objects the client doesn't actually have
  - Each fetch wrapped in `with-retry`; on persistent failure, falls back to a single `prune` + `gc` (no `--prune=now`, preserving git's default unreachable-object grace period) and one more retry pass before logging and skipping
* *[files/--XDG_CONFIG_HOME--/git/config]* Added `backfill-blobs` alias -- the blob-backfill step (`git backfill`, requires git 2.44+) extracted out of `unshallow` into its own alias, run after `fo` has fetched full history
* *[files/--XDG_CONFIG_HOME--/git/config]* `unshallow` is now a thin wrapper (`fo` + `backfill-blobs`) kept under the same name so no call site needed to change
* *[files/--XDG_CONFIG_HOME--/git/config]* `pull-safe` and `upreb` now fetch via `fo` instead of a bare `git fetch`/`git fetch --all`. `upreb`'s post-rebase `fetch upstream --tags` (checking for new tags pushed between the initial fetch and the push) is separately wrapped in `with-retry`; its trailing `dlb` call was removed since `fo` already runs it
* *[files/--XDG_CONFIG_HOME--/git/config]* `siu` (submodule update) converted from a bare one-line alias into a function wrapped in `with-retry` (120s x 3, progress-path is `.git/modules` so growth in *any* submodule's fetch counts as progress) -- a stalled fetch inside a submodule previously hung indefinitely with zero protection
* *[files/--HOME--/.shellrc]* `clone_repo_into`'s final submodule sync now calls the `siu` alias instead of a raw, unprotected `git submodule update` command

**Removed dead `pull`/`push` git aliases, fixed the real interception points:**

* *[files/--XDG_CONFIG_HOME--/git/config]* Removed the `pull` and `push` git aliases entirely -- confirmed empirically that git's built-in `pull`/`push` commands always take precedence over a same-named alias (setting `alias.pull` to a body that unconditionally echoes and exits still silently runs the real built-in, with zero trace of the alias ever executing), so these alias bodies were dead code that could never run via `git pull`/`git push`. This is also why `pull-safe` uses a different name.
* *[files/--XDG_CONFIG_HOME--/zsh/pull]* `_pull` (the actual, reachable interception point for the bare `pull` command -- zsh resolves shell functions before git's alias/builtin dispatch) now wraps its `git pull` call in `with-retry`
* *[files/--XDG_CONFIG_HOME--/zsh/push]* `_push` likewise now wraps its `git push` call in `with-retry` (using the plain wall-clock fallback mode, since push doesn't write growing local state the way fetch/pull/backfill do, so there's no on-disk progress signal to poll)
* *[files/--XDG_CONFIG_HOME--/git/config]* `pullsub`'s embedded `git pull` (run per-submodule via `submodule foreach`) is now explicitly wrapped in `with-retry` too, for the same builtin-precedence reason

**`GitProcessor` (Ruby) now delegates to the protected aliases instead of raw git commands:**

* *[scripts/utilities/git_processor.rb]* `fetch_all` now calls `run_alias('fo')` instead of a bare `git fetch --all -t -p`; dropped the now-meaningless `quiet:` parameter (`fo` always prints its own diagnostics). Updated call sites in `add-upstream-git-config.rb` and the internal `verify_and_recreate_local_repo`
* *[scripts/utilities/git_processor.rb]* `pull` now calls `run_alias('pull-safe')` instead of a bare `git pull`; dropped the `rebase:`/`quiet:` parameters since the only real caller (`ProfilesRepo.update_chrome_folders`, which runs **hourly via cron**) always passed `rebase: true` and never used `quiet:`. Updated that call site.

**`clone_repo_into` (`files/--HOME--/.shellrc`):**

* Initial clone now wrapped in `with-retry` (25s x 5 attempts, progress-path is the temp clone folder)
* Post-clone `unshallow` + `maintain` now run **synchronously**, always (no longer backgrounded on `FIRST_INSTALL`): backgrounding during vanilla-OS bootstrap was reconsidered and dropped after finding a concrete conflict -- `fresh-install-of-osx.sh` re-runs `migrate_git_repo_to_reftable` on `DOTFILES_DIR` later in its sequence (once Homebrew's git is on `PATH`), which does a destructive `rm -rf .git/refs/*`; if the earlier background job were still fetching/gc'ing the same repo, that would race against this later step. The one-time wall-clock cost during bootstrap is an acceptable trade for eliminating the race entirely.
* `maintain` is sequenced strictly after `unshallow` completes, not concurrently: `maintain` unconditionally removes `index.lock`/`commit-graph-chain.lock`, which could previously steal a lock `unshallow` legitimately held mid-write
* Removed the redundant foreground `commit-graph write` call (duplicated what `maintain` already does internally)

**`scripts/fresh-install-of-osx.sh`:**

* Home repo pull (on pre-configured machines where the repo already exists) now uses `pull-safe` instead of a bare `git pull --rebase`, for the same hang protection and clean-tree guard as every other repo-sync path in this script

#### Add step-count progress indicators to fresh-install and cron update scripts

* *[scripts/fresh-install-of-osx.sh]* Added `_step_header` helper (wraps `section_header` with a `[Step N of 14]` prefix); replaced all `section_header` calls in `main`'s step sequence with `_step_header`
* *[scripts/software-updates-cron.rb]* Added `_step` helper (wraps `Logging.with_step` with a `[Step N of 20]` prefix); replaced all `Logging.with_step` calls in `_run_all_updates` with `_step`

#### Adopting these changes

* Run `install-dotfiles.rb` to symlink the updated `.shellrc` and git config
* Quit and restart Terminal/iTerm to reload the shell configuration
* Optional: Run `all migrate-reftable` to migrate all repos to reftable format (no-op if already migrated)
* If a repo previously had `unshallow`/`upstream` fetch failures, run `git fo` (or `all fo`) again -- the promisor-first ordering and stale-file cleanup may resolve issues that persisted under the old logic
* If a repo has accumulated stray `tmp_pack_*`/`tmp_obj_*` files from earlier failed fetches, the next `git fo` run on that repo cleans them up automatically (gated to files older than 15 minutes so an in-progress fetch is never touched)

---

### 3.2.39

#### Fixing some ignore rules for ${PERSONAL_PROFILES_DIR}

#### Adopting these changes

* Run `install-dotfiles.rb` after rebasing and resolving any conflicts.

---

### 3.2.38

#### Fix "undefined method exitstatus for nil class" error in command execution

Fixed crashes when commands fail or are not found, caused by calling `.exitstatus` on nil status objects without safe navigation.

**Root cause:**

`CommandUtils.capture_output` yields `nil` as the status object when a command is not found (`Errno::ENOENT` exception), but three scripts called `.exitstatus` directly without checking for nil:
1. `scripts/setup-login-item.rb:140` - Swift compilation error logging
2. `scripts/resurrect-repositories.rb:477` - Post-clone command error logging
3. `scripts/run-all.rb:92` - Generic command failure logging (used `$CHILD_STATUS.exitstatus`)

**Changes:**

* *[scripts/setup-login-item.rb]* Changed `st.exitstatus` → `st&.exitstatus || 'unknown'` in Swift compilation error handler
* *[scripts/resurrect-repositories.rb]* Changed `status.exitstatus` → `status&.exitstatus || 'unknown'` in post-clone command error handler
* *[scripts/run-all.rb]* Changed `$CHILD_STATUS.exitstatus` → `$CHILD_STATUS&.exitstatus || 'unknown'` in command failure handler

**Pattern:**

All three now use Ruby's safe navigation operator (`&.`) with fallback to `'unknown'`, matching the pattern already used correctly in `git_workspace.rb:212`.

**When this occurs:**

- Command binary not installed (e.g., `swift` not in PATH on vanilla OS)
- Command path incorrect or binary removed after installation
- System command execution fails before process creation

#### Adopting these changes

No action required. Scripts will now handle missing commands gracefully instead of crashing with `NoMethodError`.

---

### 3.2.37

#### Fix zsh-patina daemon not auto-starting after OS reboot or manual stop

Fixed bug where zsh-patina syntax highlighting daemon failed to start automatically after OS reboot, system sleep, or manual `zsh-patina stop`, requiring users to manually run `zsh-patina restart` to restore highlighting.

**Root causes:**

1. **Wrong process detection**: `pgrep -f "zsh-patina daemon"` never matched (process name is `zsh-patina` with subcommand like `activate`, `restart`)
2. **Missing startup logic**: When daemon not running, code updated cache and returned without starting daemon
3. **Broken cache logic**: Fast path assumed "recent check + unchanged configs = OK" but ignored independent daemon stops (user action, OS kill, etc.)

**Changes:**

* *[files/--ZDOTDIR--/.zshrc]* Fixed `_check_patina_restart` function:
  - Fixed grep pattern: `"zsh-patina daemon"` → `"zsh-patina"` (matches actual process name)
  - Added automatic restart: `(zsh-patina restart >/dev/null 2>&1 &)` when daemon not running
  - Removed flawed cache logic (40 lines): Cache tracked check timestamp and config mtimes but NOT daemon state, causing fast path to skip daemon existence check
  - Simplified to always verify daemon running then check config-based restart (77 lines → 55 lines)
  - Added `unfunction _check_patina_restart` to all exit paths (function runs once per shell)

**Performance impact:**

✅ **Zero impact on startup time** - function already deferred via `zsh-defer` (runs after first prompt, not in hot path)
- Before: 0.66ms fast path (80% of shells) or 10-18ms slow path (20%)
- After: 10-18ms every shell (deferred work, invisible to users)
- Verified: Startup benchmark shows 31ms average (within <80ms target for Apple Silicon)

**Benefits:**

* ✅ Daemon auto-starts after OS reboot (first new terminal automatically starts it)
* ✅ Daemon auto-starts after manual stop (next shell detects missing daemon and restarts)
* ✅ Daemon auto-starts after system sleep/wake (if daemon died)
* ✅ Simpler code (removed 22 lines of complex cache validation)
* ✅ More reliable (no cache state bugs, direct daemon check every time)

#### Adopting these changes

* Run `delete_caches` to remove stale `zsh-patina-restart-check` cache file (no longer used)
* Start a new terminal window/session
* Syntax highlighting will now auto-recover after daemon stops for any reason

---

### 3.2.36

#### Upgrade notification system to use terminal-notifier

Replaced osascript-only notifications with terminal-notifier (preferred) with osascript fallback for better user experience with audible alerts.

* *[scripts/utilities/macos.rb]* Updated `MacOS.notify` to prefer terminal-notifier with `-sound default` flag; falls back to osascript for vanilla OS compatibility; strips ANSI codes from messages; maintains rate-limiting (60s window) to prevent notification spam
* *[files/--HOME--/.shellrc]* Updated `_dotfiles_notify` to delegate to Ruby `MacOS.notify` when available (post-bootstrap); falls back to terminal-notifier then osascript for vanilla OS phase; properly escapes single quotes for Ruby string safety
* *[.envrc]* Fixed bug: changed `notify` (non-existent function) to `_dotfiles_notify` in ERR trap
* *[files/--PERSONAL_PROFILES_DIR--/.envrc]* Updated documentation comment to reflect terminal-notifier usage
* *[.ai/domains/shell-scripting.md]* Updated documentation references from "osascript" to "terminal-notifier or osascript"

**Architecture:**

Shell `_dotfiles_notify` delegates to Ruby `MacOS.notify` (single source of truth with rate-limiting), with shell fallbacks for vanilla OS/bootstrap phase before Ruby utilities exist.

**Benefits:**

* ✅ Audible notifications (terminal-notifier plays system sound, osascript is silent)
* ✅ Rate-limiting prevents duplicate notifications within 60 seconds (Ruby only)
* ✅ Single source of truth in Ruby with advanced features
* ✅ Bootstrap compatible (shell fallback for vanilla OS)
* ✅ Works in cron/non-TTY contexts

#### Adopting these changes

No action required. Notifications from scripts and cron jobs will now play a sound. terminal-notifier is already installed via Homebrew.

---

### 3.2.35

:white_check_mark: Tested on a vanilla macOS machine

#### Replace OMZ libraries with minimal custom implementations

Replaced 5 Oh My Zsh library files (555 lines) with 5 custom minimal implementations (223 lines) to improve startup performance while preserving all used functionality.

**Files replaced:**

* *[files/--ZDOTDIR--/lib/omz-functions.zsh]* 55 lines, replaces ohmyzsh/lib/functions.zsh (284 lines) - kept env_default, mkcd/takedir, open_command, omz_urlencode (used by termsupport plugin); removed 20+ unused utility functions
* *[files/--ZDOTDIR--/lib/omz-misc.zsh]* 15 lines, replaces ohmyzsh/lib/misc.zsh (38 lines) - kept essential setopts (multios, interactivecomments), PAGER config, sudo alias; removed url-quote-magic ZLE hook, SSH agent checks
* *[files/--ZDOTDIR--/lib/omz-correction.zsh]* 1 line, replaces ohmyzsh/lib/correction.zsh (10 lines) - kept setopt correct_all only
* *[files/--ZDOTDIR--/lib/omz-completion.zsh]* 52 lines, replaces ohmyzsh/lib/completion.zsh (78 lines) - kept essential completion config (menu select, case insensitive, caching); removed Solaris workarounds, defensive user filtering
* *[files/--ZDOTDIR--/lib/omz-key-bindings.zsh]* 100 lines, replaces ohmyzsh/lib/key-bindings.zsh (145 lines) - kept emacs mode bindings, fuzzy history search, essential navigation; removed vi mode bindings, redundant terminal workarounds

**Documentation:**

Each custom file includes:
- Link to original OMZ file on GitHub for reference
- Detailed comments on kept functionality and why
- Detailed comments on removed functionality and how to restore if needed
- Clear 1:1 mapping to original OMZ structure for future maintainability

**Performance:**

* antidote-setup: 3.62ms → 3.21ms (-0.41ms / -11% reduction)
* first_prompt_lag: 99ms → 97ms (-2ms / -2% improvement)
* Startup time: 30ms (unchanged - bottleneck is elsewhere)

**Functionality preserved:**

* ✅ All 4 functions used by termsupport plugin (env_default, mkcd, open_command, omz_urlencode)
* ✅ Essential shell options (multios, interactivecomments, correct_all)
* ✅ Completion system configuration (menu select, case insensitive, caching)
* ✅ All emacs mode key bindings (navigation, history search, line editing)
* ✅ PAGER configuration and sudo alias

**Updated:**

* *[files/--XDG_CONFIG_HOME--/zsh/plugins.txt]* Updated to reference new omz-*.zsh files instead of loading full OMZ libraries

#### Adopting these changes

* Run `install-dotfiles.rb` to create symlinks for the new library files
* Restart Terminal/iTerm to reload zsh configuration and compile .zwc bytecode

Shell behavior is identical with faster startup. If you need any removed functionality, each custom file documents how to restore it from the original OMZ source.

---

### 3.2.34

#### Refactor starship prompt configuration for clarity and performance

Comprehensive cleanup of starship.toml eliminating 140+ lines of disabled dead code while preserving all functionality. Optimized iTerm2 shell integration marks for reduced subprocess overhead.

**Configuration cleanup:**

* *[files/--XDG_CONFIG_HOME--/starship.toml]* Removed 156 lines of disabled custom segments (custom.git_info_clean, custom.git_info_dirty) - these were obsolete artifacts kept "for reference" after migrating to built-in Rust modules
* *[files/--XDG_CONFIG_HOME--/starship.toml]* Net reduction: 89 lines (35% smaller file, 447 lines → 358 lines)
* *[files/--XDG_CONFIG_HOME--/starship.toml]* Updated comments to document design philosophy following GitHub starship/starship#7556: keep git_branch always green (visual anchor), let git_status provide dirty indicator (yellow symbols)
* *[files/--XDG_CONFIG_HOME--/starship.toml]* Removed obsolete comments about "lost conditional backgrounds" and "trade-offs" - no longer relevant with current design

**Performance optimizations:**

* *[files/--XDG_CONFIG_HOME--/starship.toml]* Optimized custom.iterm2_start and custom.iterm2_end segments - replaced zsh function calls (`iterm2_mark_prompt_start`) with inline printf escape sequences (`printf "\033]133;A\007"`)
* *[files/--XDG_CONFIG_HOME--/starship.toml]* Changed iTerm2 mark shell from `["zsh", "-c"]` to `["sh", "--noprofile", "--norc"]` - eliminates zsh fork + function lookup overhead
* *[files/--XDG_CONFIG_HOME--/starship.toml]* Performance improvement: ~3-4ms per prompt in git repos (5-7% faster), ~3-4ms in non-git directories (25-30% faster - marks are 50%+ of render time without git segments)

**Functionality preserved (zero loss):**

* ✅ Branch name with icon (git_branch, always green background)
* ✅ Repository size via custom.git_size (~10-20ms, git count-objects)
* ✅ Dirty status symbols (!2 ?1 +3 *1 with counts via git_status, yellow background)
* ✅ Ahead/behind indicators (⇡2 ⇣3 via git_status ahead_behind)
* ✅ Clean+synced indicator via custom.git_sync_status (green arrow when clean AND synced with remote, ~30-50ms)
* ✅ Git operation state (REBASING, MERGING via git_state, red when active)
* ✅ iTerm2 shell integration marks A/B/C/D (all 4 marks for command selection, navigation, output capture)

**Visual behavior unchanged:**

* Clean & synced repo: green branch → size → green arrow → terminal bg
* Clean but ahead/behind: green branch → size → yellow symbols (⇡/⇣) → yellow arrow
* Dirty repo: green branch → size → yellow symbols (!?+*) → yellow arrow

**Performance analysis:**

* iTerm2 marks: 4-6ms → 1-2ms (function call → inline printf, -4ms total)
* Git segments: 46-82ms (unchanged - custom.git_size + custom.git_sync_status + built-in modules)
* Total prompt render: 55-95ms → 52-92ms in git repos, 10-15ms → 7-11ms in non-git directories

#### Adopting these changes

No action required - all changes are internal optimizations. Prompt appearance and functionality are identical.

To verify performance improvement on your system:
```bash
brew install hyperfine

# Benchmark in git repo
cd ~/.config/dotfiles
hyperfine --warmup 3 --runs 20 'starship prompt'

# Benchmark in non-git directory (where improvement is most visible)
cd /tmp
hyperfine --warmup 3 --runs 20 'starship prompt'
```

Expected results: 50-90ms in git repos, 7-12ms in non-git directories (25-30% faster than before).

---
### 3.2.33

:white_check_mark: Tested on a vanilla macOS machine

#### Refactor Ruby codebase for maintainability and eliminate all static analysis warnings

Comprehensive refactoring addressing code quality issues identified by static analysis tools. All RuboCop, Reek, and Flay warnings eliminated through systematic improvements to code structure, duplication removal, and consistent API design.

**Color system refactoring:**

* *[scripts/utilities/colorizable.rb]* Renamed from `string.rb` - extracted color methods into standalone module (68% similarity, major refactor). All color methods now support both String and Pathname without explicit `.to_s` conversion
* *[scripts/utilities/pathname_ext.rb]* New file extends Pathname with Colorizable module - enables `pathname.cyan` instead of `pathname.to_s.cyan` throughout codebase (eliminates 50+ verbose conversions)
* *[scripts/utilities/string_ext.rb]* New file extends String with Core utilities and Colorizable - centralizes String class extensions
* *[all Ruby scripts]* Removed explicit `.to_s` before color methods on Pathname objects - color methods now handle conversion automatically (pattern: `path.to_s.cyan` → `path.cyan`)

**Logging module improvements:**

* *[scripts/utilities/logging.rb]* Extracted `_print_collected_messages` helper - DRY'd warning/error summary printing (eliminated Flay mass-50 duplication between warning and error blocks)
* *[scripts/utilities/logging.rb]* Extracted `_record_message` helper - DRY'd message collection with script/section prefix (eliminated Flay mass-38 duplication between `record_warning` and `record_error`)
* *[scripts/utilities/logging.rb]* Auto-detect script name from caller - `run_script` now uses `caller_locations(1,1)` to extract filename, eliminating need for `File.basename(__FILE__, '.rb')` in every dual-mode script (10 scripts simplified)
* *[scripts/utilities/logging.rb]* Replaced Unicode `μ` (mu) with "microsecond" in performance comments - ensures ASCII-only for RuboCop compliance
* *[scripts/utilities/logging.rb]* Added `frozen_string_literal: true` directive for performance (prevents String allocation churn)

**GitProcessor enhancements:**

* *[scripts/utilities/git_processor.rb]* Extracted nested `GitUrlParser` class - encapsulates URL parsing logic for HTTPS, SSH, git+ssh formats (310 lines added, 61 removed). Adds `construct_upstream_url` method for building upstream remotes from parsed components
* *[scripts/utilities/git_processor.rb]* Added `verify_pre_recreation` method - validates git directory exists and confirms user intent before destructive operations
* *[scripts/utilities/git_processor.rb]* Added `verify_and_recreate_local_repo` method - combines verification + recreation in single call (pattern used by resurrect-repositories.rb)
* *[scripts/utilities/git_processor.rb]* Documented intentional Flay duplication in URL parsing - git+ssh and ssh:// formats require identical field extraction (mass-48, accepted with inline comment)

**Dual-mode script standardization:**

* *[scripts/recreate-repository.rb]* Removed manual `File.basename(__FILE__, '.rb')` - leverages `Logging.run_script` auto-detection (155 lines removed, 38 added - 76% reduction)
* *[scripts/recreate-repository.rb]* Documented intentional Flay pattern - dual-mode CLI wrapper structure shared across all dual-mode scripts (mass-50, accepted with inline comment)
* *[scripts/resurrect-repositories.rb]* Refactored to use named parameters - `run(generate:, resurrect:, check:)` instead of positional arguments (improves call-site clarity)
* *[scripts/resurrect-repositories.rb]* Extracted `RepositoryConfig.from_hash` class method - centralizes YAML deserialization and validation (44.9 flog score, complex but necessary)
* *[scripts/resurrect-repositories.rb]* Documented intentional Flay patterns - validation blocks and error handling have context-specific messages that cannot be extracted (3 locations, mass-32/44, accepted)
* *[scripts/add-upstream-git-config.rb]* Refactored to use named parameters - `run(dir:, upstream_owner:)` instead of positional arguments
* *[scripts/add-upstream-git-config.rb]* Documented intentional Flay pattern - `add_remote` and `fetch_all` error handling have different contexts (mass-44, accepted)
* *[all dual-mode Ruby scripts]* Replaced `File.basename(__FILE__, '.rb')` with auto-detection via `Logging.run_script` - 10 scripts simplified

**Static analysis configuration:**

* *[.reek.yml]* New configuration file (141 lines) - documents all 34 suppressed warnings with rationales. Strategy: inline `:reek:` comments for specific smells, file-level config only for detectors we disable entirely (TooManyStatements, IrresponsibleModule, etc.)
* *[.rubocop.yml]* Added ASCII-only enforcement - `Style/AsciiComments` enabled to catch Unicode in comments (μ, §, emoji)
* *[scripts/ruby-lint.rb]* Added Flay mass threshold `--mass 51` - filters intentional duplication patterns (dual-mode wrappers, URL parsing, validation blocks). Remaining duplications documented with inline comments explaining why extraction would harm readability
* *[scripts/ruby-lint.rb]* Removed manual script name passing - leverages auto-detection

**Named parameters adoption:**

* *[.ai/domains/ruby-scripting.md]* Added comprehensive § Method Parameters section (150+ lines) - documents when to use named vs positional parameters: use named for 2+ parameters OR when meaning is not obvious. Includes migration strategy, benefits, examples, and refactoring checklist
* *[scripts/add-upstream-git-config.rb]* Converted to named parameters - `run(dir:, upstream_owner:)`
* *[scripts/resurrect-repositories.rb]* Converted to named parameters - `run(generate:, resurrect:, check:)`
* *[scripts/capture-prefs.rb]* Converted helper methods to named parameters
* *[scripts/install-dotfiles.rb]* Converted helper methods to named parameters
* *[scripts/cleanup-browser-profiles.rb]* Converted helper methods to named parameters

**Code organization improvements:**

* *[scripts/utilities/core.rb]* Extracted `read_lines_utf8` and `each_line_utf8` helpers - UTF-8 file reading with explicit encoding (eliminates "invalid byte sequence in US-ASCII" errors in cron)
* *[scripts/utilities/command_utils.rb]* Extracted `run_silent` helper - DRY pattern for suppressing stdout/stderr on background operations (killall, defaults write, brew update)
* *[scripts/utilities/path_utils.rb]* Improved Core module inclusion - added both `include Core` and `extend Core` for dual-mode access
* *[all utility modules]* Standardized Core module pattern - `include Core` for instance methods (in blocks), `extend Core` for module methods

**Documentation updates:**

* *[.ai/domains/ruby-scripting.md]* Added § Method Parameters (named vs positional guidelines)
* *[.ai/domains/ruby-scripting.md]* Updated § String Colors to document Pathname color support
* *[.ai/domains/ruby-scripting.md]* Added § Core Module Usage Pattern
* *[.ai/domains/ruby-scripting.md]* Added § UTF-8 File Reading
* *[.ai/domains/path-constants.md]* Updated to document Pathname color methods
* *[.ai/domains/logging-conventions.md]* Fixed Unicode character in comment

**Static analysis results:**

Before: RuboCop 2 offenses, Reek 0 warnings, Flay score 306 (7 duplications)
After: RuboCop 0 offenses, Reek 0 warnings, Flay score 0 (all duplications eliminated or documented)

**Other improvements:**

* *[files/--HOME--/.irbrc]* Added require for colorizable and pathname extensions - enables colored paths in REPL
* *[files/--HOME--/.shellrc]* Minor formatting improvements
* *[files/--HOME--/Brewfile]* Updated gh extensions
* *[files/--HOME--/custom.gitignore]* Added patterns for Ruby gem artifacts
* *[files/--XDG_CONFIG_HOME--/git/config]* Minor whitespace fixes
* *[files/--XDG_CONFIG_HOME--/rubocop/config.yml]* Enabled AsciiComments cop
* *[files/--XDG_CONFIG_HOME--/starship.toml]* Updated configuration
* *[files/--ZDOTDIR--/.aliases]* Minor improvements
* *[files/--ZDOTDIR--/.zshrc]* Minor improvements

#### Adopting these changes

No action required - all changes are internal code quality improvements. Scripts work identically to before.

If you want to verify static analysis passes:

```zsh
cd ~/.config/dotfiles
scripts/ruby-lint.rb  # Should show all checks passing
```

---
### 3.2.32

#### Add comprehensive Ruby static analysis infrastructure with direnv integration

Implemented multi-tool static analysis for Ruby code quality and early error detection, with automatic gem installation via direnv when editing dotfiles.

**Static analysis tools:**

* *[files/--XDG_CONFIG_HOME--/mise/default-gems]* New file configures `mise` to auto-install analysis tools (`rubocop`, `reek`, `flay`, `flog`, `rufo`) when installing any Ruby version via mise
* *[files/--XDG_CONFIG_HOME--/rubocop/config.yml]* Global `RuboCop` config (applies to all Ruby projects)
* *[.rubocop.yml]* Project-specific `RuboCop` config for dotfiles - inherits global config and adds Ruby 2.6 target (system Ruby compatibility)
* *[files/--XDG_CONFIG_HOME--/reek/config.yml]* New `Reek` configuration tuned for utility scripts: detects duplicate method calls (memoization opportunities), nested iterators, uncommunicative variable names, unused private methods
* *[scripts/ruby-lint.rb]* New unified tool (116 lines) that runs all four analyzers (`RuboCop`, `Reek`, `Flay`, `Flog`) on a directory or file, reports summary of which checks passed/failed

**Automated gem installation for dotfiles development:**

* *[scripts/install-ruby26-gems.sh]* New script installs Ruby 2.6 compatible static analysis gems for system Ruby. Uses data-driven design with associative array mapping gem specs to dependencies. Idempotent (silent when gems exist, ~2 min first run). Only installs gems for Ruby 2.6.x (system Ruby).
* *[.envrc]* New `direnv` config automatically runs `install-ruby26-gems.sh` and adds gem bin directory to `PATH` when entering dotfiles directory.
* *[.gitignore]* Added `!/.envrc` force-include (direnv files are ignored by default in global gitignore)
* *[files/--HOME--/.shellrc]* Made bash-compatible for direnv: guard `typeset -A _INDENT_CACHE` with `ZSH_VERSION` check, added sed fallback in `_strip_ansi()` for bash (zsh uses parameter expansion for performance)

**Pre-commit validation:**

* *[files/--XDG_CONFIG_HOME--/git/hooks/pre-commit]* New global pre-commit hook with three-stage validation:
  1. Syntax check (`ruby -c / zsh -n`) on all staged files - always runs, blocks commits with parse errors
  2. RuboCop static analysis on staged Ruby files - runs if RuboCop installed, shows actionable errors with auto-fix suggestion
  3. Repo-specific hooks - allows per-repo customization via `.git/hooks.local/pre-commit` or `${PERSONAL_BIN_DIR}/pre-commit-<basename>.sh`
  Skip all checks with `git commit --no-verify`

**What each tool catches:**

* **RuboCop** - Style consistency, unused variables, unreachable code, potential bugs
* **Reek** - Code smells (excessive duplication, deep nesting, poor naming)
* **Flay** - Structural duplication across files
* **Flog** - Complexity metrics (high scores indicate refactoring candidates)

**Design philosophy:**

Tools are configured for utility scripts (not Rails apps): metrics cops disabled (method length, cyclomatic complexity don't apply to small scripts), style focused on Ruby 2.6 compatibility, lint rules aggressive (catch real bugs).

**Documentation:**

* *[docs/ruby-static-analysis.md]* New comprehensive guide (113 lines) covering tool purposes, installation methods, usage patterns, configuration details, and troubleshooting
* *[.ai/domains/ruby-scripting.md]* Updated edit workflow to remove `cd HOME && rufo` pattern (rufo works from any directory with `~/.rufo` config)
* *[.ai/domains/edit-checklist.md]* Updated Ruby formatting section to remove `cd HOME` requirement (2 occurrences)
* *[.ai/REBASE-AND-REFACTORING-METHODOLOGY.md]* Updated edit workflow to remove `cd HOME` requirement
* *[CONTRIBUTING.md]* Updated to remove `cd HOME` requirement

#### Adopting these changes

Run `install-dotfiles.rb` to install new configs and pre-commit hook.

**Static analysis gems are automatically installed via direnv:**

When you enter the dotfiles directory, direnv detects `.envrc` and prompts you to allow it (one-time):

```zsh
cd ~/.config/dotfiles
# Output: direnv: error /Users/you/.config/dotfiles/.envrc is blocked. Run `direnv allow` to approve its content
direnv allow
```

After allowing, direnv automatically:
1. Runs `install-ruby26-gems.sh` (installs gems if missing, silent if already present)
2. Adds gem bin directory to PATH (tools available: rubocop, reek, flay, flog, rufo)

First run takes ~2 minutes (installs 5 tools + dependencies). Subsequent runs are instant (gems already installed).

**Outside the dotfiles directory**, your project's Ruby and gems remain active (direnv is directory-scoped).

**Why specific versions for Ruby 2.6?**

RubyGems has updated dependencies for old gems to require Ruby 2.7+ or 3.2+. Even old versions (rubocop 0.93.1, reek 6.1.4, flay 2.11.0, flog 4.6.2) need specific transitive dependency versions. The installation script uses a data-driven associative array to map each tool to its pinned dependencies, ensuring compatibility with system Ruby 2.6.10.

**Note**: Pre-commit hook works without gems installed (syntax check always runs, RuboCop only runs if available). Gems are optional but recommended for full static analysis when developing dotfiles.

Run static analysis on all scripts:

```zsh
cd ~/.config/dotfiles       # direnv auto-installs gems and adds to PATH
scripts/ruby-lint.rb        # Runs all tools (RuboCop, Reek, Flay, Flog)
rubocop scripts/            # Individual tools
reek scripts/
rufo scripts/my-script.rb   # Auto-format specific file
```

Pre-commit hook activates immediately after `install-dotfiles.rb`. Test with:

```zsh
# Make a syntax error, try to commit
echo "def foo" >> test.rb
git add test.rb
git commit -m "test"  # Should block with syntax error and show RuboCop output
```

* Restart terminal to reload `.shellrc`.

---

### 3.2.31

#### Simplify fresh-install workflow and improve performance

Eight refactorings that reduce complexity, improve runtime performance, and fix edge-case bugs across fresh-install and cron execution.

**Performance optimizations:**

* *[scripts/software-updates-cron.rb]* Removed 10-second sleep delay between `_update_home_repos` and `_upreb_oss_repos` - saves ~1 hour/week in cron execution (modern GitHub API rate limits are generous, delay was unnecessary)
* *[scripts/fresh-install-of-osx.sh]* Consolidated biometric hardware detection into single `ioreg` call using `-c AppleBiometricSensor -c AppleBiometricServices` - 50-100ms faster, cleaner boolean logic (5 lines reduced to 2)

**Git maintenance:**

* *[files/--XDG_CONFIG_HOME--/git/config]* Enhanced `git maintain` to run comprehensive repository repair (like `brew doctor`): removes stale lock files (index.lock, commit-graph-chain.lock), runs fsck/prune/gc, rebuilds commit graph, restores mtimes. Fixes "Unable to create commit-graph-chain.lock" errors and corrupted objects automatically. Idempotent and safe to run on all repos via `all maintain`.

**Correctness improvements:**

* *[scripts/fresh-install-of-osx.sh]* Made `.shellrc` download universal - now validates and refreshes on pre-configured machines if repo version is newer than symlink (previously only downloaded on `FIRST_INSTALL`)
* *[scripts/capture-prefs.rb]* Made auto-commit unconditional on export - always commits staged preferences after successful export using `smart_commit` (amends if ahead of remote, creates new commit otherwise)
* *[scripts/fresh-install-of-osx.sh]* Eliminated 20+ lines of manual git commit logic - now handled automatically by `capture-prefs.rb` export
* *[scripts/software-updates-cron.rb]* Replaced `update_all_repos` with `ProfilesRepo.capture_and_commit` - HOME repo now committed by `capture-prefs.rb`, only profiles repo needs explicit update

**Bug fixes:**

* *[scripts/utilities/git_processor.rb]* Added `--prune` flag to `fetch_all` method - removes stale remote-tracking references that cause "cannot lock ref" errors when remotes have been force-pushed
* *[scripts/fresh-install-of-osx.sh]* Fixed `_download_and_source_shellrc` to use plain `echo` before sourcing `.shellrc` - prevents "command not found: cyan" errors on vanilla OS where color functions don't exist yet

**Code quality:**

* *[scripts/utilities/profiles_repo.rb]* Added `capture_and_commit` method - stages and commits profiles repo changes with timestamp (extracted from `GitWorkspace.update_repo` logic)
* *[scripts/utilities/git_workspace.rb]* Updated `update_all_repos` documentation - clarified it's a catch-all for uncommitted changes (preferences now auto-committed by `capture-prefs.rb`)
* *[scripts/fresh-install-of-osx.sh]* Reduced preferences restore section from 39 lines to 12 lines - commit logic now centralized in Ruby
* *[scripts/fresh-install-of-osx.sh]* Improved biometric detection clarity - single conditional check instead of tracking two separate boolean flags

#### Adopting these changes

No manual steps required. Next cron run will execute 10s faster. Next fresh-install run will validate `.shellrc` freshness on pre-configured machines. Preferences backup now always commits on export (both manual and automated runs). `resurrect-repositories.rb` will automatically prune stale refs during fetch. Enhanced `git maintain` is immediately available (run `all maintain` to repair all repos).

---

### 3.2.30

#### Optimize git clone and unshallow operations for speed and maintainability

Eliminated redundant network operations and simplified control flow in `clone_repo_into()` while improving performance for both fresh installs and existing repository updates.

**Universal shallow clones:**

* *[files/--HOME--/.shellrc]* Removed `FIRST_INSTALL` restriction from shallow clone optimization - all clones now use `--depth=1 --filter=blob:none --single-branch` (not just first install)
* *[files/--HOME--/.shellrc]* Moved `migrate_git_repo_to_reftable()` and post-clone operations (`git maintain`, commit-graph generation) outside if/else blocks to run for both new clones AND existing repos

**Background unshallow for all repos:**

* *[files/--HOME--/.shellrc]* Changed background unshallow to run for all repos (new clones and existing) - converts shallow clones to full clones asynchronously without blocking caller
* *[files/--HOME--/.shellrc]* Moved reftable migration before background unshallow to prevent race conditions (migrating refs while fetching could cause lock contention)

**Eliminate redundant fetch operations:**

* *[files/--XDG_CONFIG_HOME--/git/config]* Modified `git unshallow` alias to always run `fetch` after configuring all branches (fetches complete history for shallow repos, updates all branches for full repos)
* *[files/--HOME--/.shellrc]* Removed explicit `git fetch` for existing repos - now handled by background `unshallow` which includes fetch
* *[scripts/utilities/antidote.rb]* Removed `git pull` call after `unshallow` - antidote manages plugin versions via bundle regeneration, working tree updates unnecessary
* *[files/--XDG_CONFIG_HOME--/git/config]* Added `|| true` to `unshallow` alias to prevent transient network failures from triggering ERR traps in background jobs

**Updated documentation:**

* *[scripts/fresh-install-of-osx.sh]* Updated user_action message to explain two-step workflow: `all unshallow` (fetches history), then `git rebase @{u}` or `git merge @{u}` (updates working trees)
* *[scripts/utilities/git_processor.rb]* Updated `shallow?` docstring to clarify `git unshallow` includes fetch operation
* *[files/--XDG_CONFIG_HOME--/git/config]* Updated `unshallow` alias comments to reflect that fetch is now included
* *[scripts/utilities/antidote.rb]* Updated comments to clarify unshallow fetches history without modifying working tree

**Benefits:**

* 🚀 **10-30 seconds faster fresh installs** - all fetches run in background (3-5 repos × 3-10s blocked time eliminated)
* 🚀 **5-15 seconds faster per existing repo update** - background unshallow returns immediately (fetch continues asynchronously)
* ✅ **Simpler control flow** - unified post-processing path for new and existing repos (less duplication)
* ✅ **No FIRST_INSTALL coupling** - shallow clones always used (speed benefit universal, not just first install)
* ✅ **Race condition eliminated** - reftable migration always completes before background ref writes begin
* ✅ **Safer antidote updates** - won't fail on detached HEAD plugin repos (no working tree modifications)

#### Adopting these changes

* Restart terminal to reload `.shellrc`. Next `clone_repo_into()` call (e.g., during `resurrect-repositories.rb` or fresh-install) will use optimized background unshallow. Existing repos will automatically get full history fetched in background on next access.

---

### 3.2.29

#### Comprehensive AI instruction documentation improvements

Enhanced all 13 domain instruction files in `.ai/domains/` with improved navigation, cross-references, and completeness.

**Structural improvements:**

* *[all domain files]* Added comprehensive Scope sections (files covered, related files, exclusions)
* *[all domain files]* Converted prose `applyTo` patterns to explicit glob patterns for precise matching
* *[shell-scripting.md, ruby-scripting.md, character-encoding.md, comment-philosophy.md, edit-checklist.md]* Added Quick Reference tables for instant pattern lookup

**Content improvements:**

* *[script-depth-tracking.md]* Added explicit `print_script_summary` argument passing rules (resolves contradiction)
* *[shell-scripting.md]* Added "Why set -e triggers on && false" explanation with examples
* *[ruby-scripting.md]* Added Ruby's nil-on-no-change design rationale for mutating methods
* *[ruby-scripting.md, shell-scripting.md]* Added Common Mistakes sections (10 items each from code reviews)
* *[ruby-scripting.md, shell-scripting.md]* Clarified autoload function naming as deliberate convention
* *[zsh-startup.md]* Added performance benchmarks and measurement commands

**Consolidation:**

* *[ruby-scripting.md]* Consolidated logging section to reference logging-conventions.md (eliminates duplication)
* *[all files]* Added cross-references to related sections across files

**Benefits:**

* Faster navigation via Quick Reference tables
* Eliminated contradictory instructions
* Added missing "why" explanations for critical rules
* Common mistakes prevent repeated errors
* Clear scope boundaries for each file

#### Adopting these changes

No action required - documentation improvements only.

---

### 3.2.28

#### Fix nested script name leakage and direnv log suppression

**Script name restoration in nested calls:**

Fixed bug where nested `Logging.run_script` calls leaked inner script names to outer script summaries (e.g., `software-updates-cron.rb` showing `install_mise_versions` in final output).

* *[scripts/utilities/logging.rb]* Save and restore `@script_name` in `run_script` ensure blocks

**Complete direnv log suppression:**

Script banners (`print_script_start`, `print_script_duration`) now respect `DIRENV_IN_ENVRC` suppression like `info`/`success` already did.

* *[files/--HOME--/.shellrc]* Added `_should_suppress_log && return 0` to `print_script_start` and `print_script_duration`
* *[scripts/utilities/logging.rb]* Added `return if EnvVars.suppress_log?` to `print_script_start` and `print_script_duration`
* *[.ai/domains/shell-scripting.md]* Documented all suppressed functions
* *[TechnicalDeepDive.md]* Added script banner functions to suppression table

**Benefits:**

* Clean direnv output (only "direnv: loading..." message, no script banners)
* Correct script names in nested execution summaries
* Consistent suppression behavior across all logging functions

#### Adopting these changes

No action required - fixes apply automatically on next shell/script execution.

---

### 3.2.27

#### Migrate from scheduled to automatic git maintenance

Replaced scheduled background maintenance (launchd-based) with foreground auto-maintenance for simpler, more intelligent repository cleanup.

**Configuration changes:**

* *[global git config]* Set aggressive auto-maintenance thresholds:
  - `maintenance.loose-objects.auto = 50` (was: 100, now 2x more aggressive)
  - `maintenance.incremental-repack.auto = 5` (was: 10, now 2x more aggressive)
  - `maintenance.commit-graph.auto = 100` (unchanged, explicit for clarity)

* *[${XDG_CONFIG_HOME}/git/includes/oss.inc]* Removed 40 lines of obsolete `[maintenance]` repo registrations (39 repos) - these were used by scheduled maintenance but are not needed by foreground auto-maintenance

* *[${XDG_CONFIG_HOME}/git/config]* Simplified `git maintain` alias from 14 lines to 3 lines:
  - Removed: `maintenance register` and `maintenance start` calls (scheduled maintenance setup)
  - Kept: `restore-mtime` wrapper (still useful for preserving file timestamps after clone)
  - Updated comment to clarify auto-maintenance is now handled globally via `maintenance.auto=true`

* *[${DOTFILES_DIR}/.git/config]* Removed local `maintenance.auto=false` override that was blocking foreground auto-maintenance

**How auto-maintenance works:**

After `git fetch`, `git pull`, and other write commands, git automatically runs `git maintenance run --auto` which:
1. Checks heuristics (loose objects count, pack count, commit-graph freshness)
2. Only runs tasks when thresholds are met (intelligent, not wasteful)
3. Executes in background via `maintenance.autoDetach=true` (non-blocking)
4. Uses incremental strategy: `commit-graph`, `loose-objects`, `incremental-repack` tasks (not full `gc`)

**Benefits:**

* **Zero manual intervention** - maintenance runs automatically when needed
* **No external dependencies** - no system scheduler (launchd/cron) required
* **Portable** - works on any machine with Git 2.30+
* **Intelligent triggering** - only runs when heuristics indicate need (50 loose objects, 5 packs, 100 commits)
* **Simpler configuration** - no repo registrations to maintain

**What still works:**

* `git maintain` - now just restores mtimes (useful after clone, no registration)
* `git cc` - unchanged, still provides manual aggressive cleanup with `--prune=now` semantics
* Existing automation - `.shellrc` `clone_repo_into()` and `GitProcessor.clone_repo_into()` calls work unchanged

**Old workflow (scheduled maintenance):**
```bash
git clone <url> && cd repo && git maintain  # Registered in oss.inc, started launchd
# Maintenance ran hourly/daily/weekly via launchd scheduler
```

**New workflow (auto-maintenance):**
```bash
git clone <url> && cd repo && git maintain  # Just restores mtimes (no registration)
# Maintenance runs automatically after git fetch/pull when thresholds met
```

**Manual aggressive cleanup still available:**
```bash
git cc [--expire=now]  # Explicit aggressive pruning (prune=now, expire reflogs immediately)
```

#### Adopting these changes

**Action required: Clean up obsolete maintenance registrations in your fork**

The changes to global git config and dotfiles repo are already applied, but you need to clean up your personal `oss.inc` file:

```bash
# Edit your personal oss.inc to remove [maintenance] section
vi ~/.config/git/includes/oss.inc

# Delete the entire [maintenance] section with all repo registrations
# (should be 40 lines starting with [maintenance] and ending with repo = ...)
# Keep only: [user], [url], and [includeIf] sections
```

**Verify auto-maintenance is active:**
```bash
git config --get maintenance.auto              # Should output: true
git config --get maintenance.strategy          # Should output: incremental
git config --get maintenance.loose-objects.auto    # Should output: 50
git config --get maintenance.incremental-repack.auto  # Should output: 5
```

**Test auto-maintenance:**
```bash
cd any-repo
git fetch origin  # Triggers auto-maintenance if thresholds met
git count-objects -vH  # Check loose objects and pack count
```

Auto-maintenance will run automatically in the background when needed - no cron jobs, no manual `git maintain` calls required.

---

### 3.2.26

#### Proactive UTF-8 encoding directives for Ruby scripts

Added `# encoding: utf-8` magic comment to all Ruby scripts that perform file I/O operations, preventing "invalid byte sequence in US-ASCII" errors when handling UTF-8 content in filenames, paths, or file data.

**Files updated:**
* *[scripts/capture-prefs.rb]* Reads/writes plist files with UTF-8 content
* *[scripts/install-dotfiles.rb]* Filesystem operations with UTF-8 paths
* *[scripts/utilities/cron.rb]* Writes crontab files
* *[scripts/utilities/logging.rb]* Writes log files with UTF-8 messages
* *[scripts/utilities/antidote.rb]* Reads/writes plugins.txt bundle files
* *[scripts/utilities/plist.rb]* Already had encoding directive (no change needed)
* *[scripts/resurrect-repositories.rb]* Reads YAML with UTF-8 paths
* *[scripts/cleanup-browser-profiles.rb]* Filesystem operations

**Ruby script template updated:**
* *[.ai/domains/ruby-scripting.md]* Added `# encoding: utf-8` to all three script templates (dual-mode, legacy PERSONAL_BIN_DIR, legacy DOTFILES_DIR)

**Standard Ruby file header:**
```ruby
#!/usr/bin/env ruby
# frozen_string_literal: true
# encoding: utf-8
```

**Benefits:**
* Prevents encoding errors in file I/O operations
* Handles UTF-8 in filenames, paths, and file content
* Future-proof for non-ASCII characters
* Explicit encoding declaration (no surprises)
* Works with system Ruby 2.6 in cron contexts

**Also fixed:**
* *[files/--ZDOTDIR--/.zlogin]* Made shell function definitions callable from nested shells by defensively sourcing `.shellrc` before using `is_file_older_than` predicate (mirrors pattern in `.zshenv` where guard protects against stale function definitions in interactive vs login shell contexts)

#### Adopting these changes

No action required - encoding directives are backward compatible and have no runtime impact on existing functionality. The changes only prevent future encoding errors when scripts encounter UTF-8 content.

---

### 3.2.25

#### Complete git config migration to XDG location

**File relocations:**
* *[~/.python_history]* Moved to `${XDG_STATE_HOME}/python/history`. Python 3.13+ respects `${PYTHONHISTORY}` environment variable.
* *[~/.gitconfig]* Moved to `${XDG_CONFIG_HOME}/git/config`. Git reads XDG location before `~/.gitconfig`.
* *[~/.gitconfig-{delta,pandoc,plist,sqlite3}.inc]* Moved to `${XDG_CONFIG_HOME}/git/config-{delta,pandoc,plist,sqlite3}.inc`. Tool-specific git config includes now in XDG location.
* *[~/.gitconfig-{delta,pandoc,plist,sqlite3}-enabled.inc]* Symlinks now point to `${XDG_CONFIG_HOME}/git/config-*.inc` instead of `${HOME}/.gitconfig-*.inc`.
* *[~/.gitconfig-{jd,oss,work}.inc]* Moved to `${XDG_CONFIG_HOME}/git/includes/{jd,oss,work}.inc`. Personal git config includes consolidated in dedicated `includes/` subdirectory.

**Code changes:**
* *[files/--HOME--/.shellrc]* Added `export PYTHONHISTORY="${XDG_STATE_HOME}/python/history"`. Added directory creation at end of file: `ensure_dir_exists "${PYTHONHISTORY%/*}"` (self-healing on every shell start, mirrors `${HISTFILE:h}` pattern in .zshrc).
* *[files/--HOME--/.gitconfig → files/--XDG_CONFIG_HOME--/git/config]* Moved main git config to XDG location. Updated all include paths: `~/.gitconfig-*-enabled.inc` → `~/.config/git/config-*-enabled.inc`. Updated personal includes path: `~/.gitconfig-oss.inc` → `~/.config/git/includes/oss.inc`.
* *[files/--HOME--/.gitconfig-*.inc → files/--XDG_CONFIG_HOME--/git/config-*.inc]* Moved all tool-specific git config includes to XDG location.
* *[files/--ZDOTDIR--/.aliases]* Updated `edit-gist` alias: Changed `"${HOME}"/.gitconfig-*` to `"${XDG_CONFIG_HOME}/git"`. Added `"${XDG_CONFIG_HOME}/mise"` to include both mise configs (HOME and XDG).
* *[scripts/install-dotfiles.rb]* Updated `_ensure_gitconfig_tool_symlink` to reference new XDG paths: `~/.config/git/config-#{tool_name}.inc` and `~/.config/git/config-#{tool_name}-enabled.inc`. Vanilla OS support: existing `PathUtils.ensure_directories_exist` creates `~/.config/git/` when processing main config symlink (which runs before tool symlinks), so no additional directory creation needed.
* *[.gitignore]* Added `/files/--XDG_CONFIG_HOME--/git/includes/` to prevent personal git config includes from being tracked in dotfiles repo (they belong in home repo).
* *[files/--HOME--/custom.gitignore]* Updated all git config patterns to XDG locations: `/.gitconfig` → `/.config/git/config`, `/.gitconfig-delta.inc` (and similar) → `/.config/git/config-delta.inc` (explicit list of 4 tool-specific includes in FILES SYMLINKED section), `/.gitconfig-*-enabled.inc` → `/.config/git/config-*-enabled.inc` (glob pattern in GENERATED/DERIVED section for conditional symlinks created by install-dotfiles.rb). Added `!/.local/state/python/` to un-ignore Python history directory for tracking in home repo (this file is symlinked to `~/.gitignore` for home repo).
* *[templates/gitconfig-inc.template]* Updated all references: `${HOME}/.gitconfig-<context>.inc` → `${XDG_CONFIG_HOME}/git/includes/<context>.inc`, `~/.gitconfig` → `~/.config/git/config`, `~/.gitconfig-oss.inc` → `~/.config/git/includes/oss.inc`.

**Benefits:**
* **6 fewer visible dotfiles/symlinks in ${HOME}**: `.python_history`, `.gitconfig`, `.gitconfig-delta.inc`, `.gitconfig-pandoc.inc`, `.gitconfig-plist.inc`, `.gitconfig-sqlite3.inc` moved to XDG locations
* **8 fewer conditional symlinks in ${HOME}**: `.gitconfig-{delta,pandoc,plist,sqlite3}-enabled.inc` now in `~/.config/git/`
* **Complete XDG compliance**: All git configuration in `${XDG_CONFIG_HOME}/git/` following XDG Base Directory specification
* **Better organization**:
  - Main config: `~/.config/git/config`
  - Tool-specific includes: `~/.config/git/config-*.inc`
  - Personal includes: `~/.config/git/includes/*.inc`
  - All git config grouped together in one directory tree
* **Python history**: Follows same pattern as zsh/sqlite/postgresql histories in `${XDG_STATE_HOME}`
* **Portability**: All paths use `~/` tilde notation (Git's native expansion mechanism)
* **Self-healing**: Python history directory created automatically on every shell start

#### File renaming convention

All git config files follow consistent naming based on their location:

| Old Location | New Location | Naming Pattern |
|--------------|--------------|----------------|
| `~/.gitconfig` | `~/.config/git/config` | Main config: `config` (no suffix) |
| `~/.gitconfig-{tool}.inc` | `~/.config/git/config-{tool}.inc` | Tool includes: `config-{tool}.inc` prefix |
| `~/.gitconfig-{tool}-enabled.inc` | `~/.config/git/config-{tool}-enabled.inc` | Conditional symlinks: `config-{tool}-enabled.inc` |
| `~/.gitconfig-{context}.inc` | `~/.config/git/includes/{context}.inc` | Personal includes: no `config-` prefix, in `includes/` subdirectory |

**Naming rules:**
* **Main config**: Simple `config` filename (Git's XDG standard)
* **Tool-specific includes** (managed by install-dotfiles.rb): Prefix with `config-` to clearly identify as config fragments
* **Conditional symlinks** (auto-created): Follow `config-{tool}-enabled.inc` pattern for consistency with source files
* **Personal includes** (user-created contexts): No `config-` prefix, stored in dedicated `includes/` subdirectory to separate user content from dotfiles-managed content

**Why this convention:**
* `config-*.inc` pattern groups all dotfiles-managed tool includes together
* `includes/*.inc` subdirectory clearly separates personal/context-specific includes
* Consistent with Git's native XDG support (reads `~/.config/git/config` automatically)
* Follows XDG Base Directory specification
* All git configuration logically grouped in `~/.config/git/` directory tree

#### Adopting these changes

**Step 1: Run install-dotfiles.rb**
```bash
~/.config/dotfiles/scripts/install-dotfiles.rb
```

This creates/updates symlinks:
- `~/.config/git/config` → dotfiles/files/--XDG_CONFIG_HOME--/git/config (was `~/.gitconfig`)
- `~/.config/git/config-delta.inc` → dotfiles version (was `~/.gitconfig-delta.inc`)
- `~/.config/git/config-pandoc.inc` → dotfiles version (was `~/.gitconfig-pandoc.inc`)
- `~/.config/git/config-plist.inc` → dotfiles version (was `~/.gitconfig-plist.inc`)
- `~/.config/git/config-sqlite3.inc` → dotfiles version (was `~/.gitconfig-sqlite3.inc`)
- `~/.config/git/config-*-enabled.inc` → conditional symlinks (was in HOME)

**Step 2: Remove old symlinks from HOME**
```bash
# Remove old git config symlink
rm -f ~/.gitconfig

# Remove old tool-specific include symlinks
rm -f ~/.gitconfig-delta.inc ~/.gitconfig-pandoc.inc ~/.gitconfig-plist.inc ~/.gitconfig-sqlite3.inc

# Remove old conditional symlinks
rm -f ~/.gitconfig-delta-enabled.inc ~/.gitconfig-pandoc-enabled.inc
rm -f ~/.gitconfig-plist-enabled.inc ~/.gitconfig-sqlite3-enabled.inc

# Verify removal
ls -la ~ | grep gitconfig  # Should show nothing
```

**Step 3: Migrate Python history**
```bash
# Create directory and move history file
mkdir -p ~/.local/state/python
mv ~/.python_history ~/.local/state/python/history 2>/dev/null || true
```

**Step 4: Migrate personal git config includes**
```bash
# Create directory structure
mkdir -p ~/.config/git/includes

# Identify personal git config includes (excludes tool-specific ones managed by dotfiles)
# These are typically context-specific: work, personal projects, open source, etc.
personal_includes=(~/.gitconfig-*.inc(N))
tool_includes=(delta pandoc plist sqlite3)

# Move personal includes to new location
for include in "${personal_includes[@]}"; do
  # Skip if it's a tool-specific include (managed by install-dotfiles.rb)
  basename="${include:t:r}"  # Extract name without path and .inc extension
  is_tool=false
  for tool in "${tool_includes[@]}"; do
    if [[ "${basename}" == "gitconfig-${tool}" || "${basename}" == "gitconfig-${tool}-enabled" ]]; then
      is_tool=true
      break
    fi
  done

  if [[ "${is_tool}" == "false" ]]; then
    # This is a personal include - move it
    new_name="${basename#gitconfig-}"  # Remove 'gitconfig-' prefix
    mv "${include}" ~/.config/git/includes/"${new_name}.inc"
    echo "Moved: ${include:t} → ~/.config/git/includes/${new_name}.inc"
  fi
done

# Update any includeIf references in your includes files
# This updates cross-references between your personal include files
for include in ~/.config/git/includes/*.inc(N); do
  # Update old paths to new paths in includeIf directives
  sed -i '' 's|~/.gitconfig-\([^-]*\)\.inc|~/.config/git/includes/\1.inc|g' "${include}"
done

echo "Personal git config includes migrated to ~/.config/git/includes/"
```

**Step 5: Verify git config works**
```bash
# Test that git config loads correctly
git config --get user.name
git config --get user.email

# Test conditional includes work
cd ~/dev/your-project-dir
git config --get user.email  # Should show context-specific email

# Verify config file location
git config --list --show-origin | head -5
# Should show: file:/Users/yourname/.config/git/config
```

**Step 6: Restart shell**
```bash
# Restart terminal to reload .shellrc with PYTHONHISTORY
exec zsh
```

**Step 7: Test Python history**
```bash
# Verify PYTHONHISTORY is set
echo ${PYTHONHISTORY}
# Should show: /Users/yourname/.local/state/python/history

# Start Python and verify history works
python3
>>> import readline
>>> print(readline.get_history_length())
>>> exit()
```

**Step 8: Commit changes**
```bash
# Commit git config changes to home repo (if tracking .config/git/)
cd ~
git add .config/git/
git status  # Verify no gitconfig files remain in HOME
git sci "Move git config to XDG_CONFIG_HOME"
```
# To:     path = ~/.config/git/includes/jd.inc
```

**Step 4: Update your main git config**
```bash
# Edit ~/.gitconfig to point to the new location
# Change: path = ~/.gitconfig-oss.inc
# To:     path = ~/.config/git/includes/oss.inc
```

**Step 5: Verify git config works**
```bash
# Test that git config loads correctly
git config --get user.name
git config --get user.email

# Test conditional includes work
cd ~/dev/your-project-dir
git config --get user.email  # Should show context-specific email
```

**Step 6: Restart shell**
```bash
# Restart terminal to reload .shellrc with PYTHONHISTORY
exec zsh
```

**Step 7: Test Python history**
```bash
# Start Python and verify history location
python3
>>> import os
>>> print(os.getenv('PYTHONHISTORY'))
# Should show: /Users/yourname/.local/state/python/history
>>> exit()
```

**Step 8: Commit changes to home repo**
```bash
# The moved git config includes should be tracked in your home git repo
cd ~
git add .config/git/includes/
git status  # Verify .gitconfig changes are staged
git sci "Move git config includes to XDG_CONFIG_HOME"
```

---

### 3.2.24

:white_check_mark: Tested on a vanilla macOS machine

#### Move configuration files to ${XDG_CONFIG_HOME} for better organization and to declutter ${HOME}


**File relocations:**
* *[files/--HOME--/.zshenv]* Created new file in ${HOME} that sets `ZDOTDIR="${XDG_CONFIG_HOME}/zsh"`. This file must stay in ${HOME} (zsh design requirement - zsh always reads .zshenv from ${HOME} first, before looking at ZDOTDIR).
* *[files/--ZDOTDIR--/.zshenv]* Deleted (moved to files/--HOME--/.zshenv)
* *[files/--ZDOTDIR--/.zshrc, .zlogin]* Remain in files/--ZDOTDIR--, which now resolves to `~/.config/zsh/` instead of `~/.zshrc`, `~/.zlogin` in ${HOME}
* *[files/--ZDOTDIR--/.aliases]* Moved from files/--HOME--/.aliases. Shell utility functions now live in ZDOTDIR alongside zsh config files.
* *[files/--XDG_CONFIG_HOME--/zsh/plugins.txt]* Moved from files/--ZDOTDIR--/.zsh_plugins.txt. Renamed (unhidden), decoupled from ZDOTDIR.
* *[~/.config/zsh/plugins.zsh]* Generated file moved from `~/.zsh_plugins.zsh` (antidote generates this from plugins.txt)
* *[~/.local/state/zsh/history]* New location for zsh history (was `~/.zsh_history`). History is mutable state per XDG Base Directory spec, belongs in ${XDG_STATE_HOME}.
* *[~/.local/state/postgresql/history-*]* New location for PostgreSQL psql per-database history files (was `~/.psql_history-*`). Configured via `HISTFILE` setting in psqlrc.
* *[~/.local/state/sqlite/history]* New location for SQLite history (was `~/.sqlite_history`). Configured via `${SQLITE_HISTORY}` environment variable set in .shellrc.
* *[files/--XDG_CONFIG_HOME--/vim/vimrc]* Moved from files/--HOME--/.vimrc. Vim 9.0+ supports `${XDG_CONFIG_HOME}/vim/vimrc` natively (3rd priority after `~/.vimrc` and `~/.vim/vimrc`).
* *[files/--XDG_CONFIG_HOME--/vim/autoload/plug.vim]* Moved from files/--HOME--/.vim/autoload/plug.vim. Follows vimrc to maintain relative plugin structure.
* *[~/.local/state/vim/undo/]* New location for vim persistent undo files (was `/tmp`). Configured in vimrc with automatic directory creation.
* *[files/--XDG_CONFIG_HOME--/shellcheck/shellcheckrc]* Moved from files/--HOME--/.shellcheckrc. Shellcheck supports XDG natively (searches `${XDG_CONFIG_HOME}/shellcheck/shellcheckrc` as 2nd priority after `./.shellcheckrc` and before `~/.shellcheckrc`).
* *[files/--XDG_CONFIG_HOME--/ripgrep/config]* Moved from files/--HOME--/.ripgreprc. Ripgrep supports XDG natively (searches `${XDG_CONFIG_HOME}/ripgrep/config` as 1st priority).
* *[files/--XDG_CONFIG_HOME--/readline/inputrc]* Moved from files/--HOME--/.inputrc. Readline supports XDG via `${INPUTRC}` environment variable.
* *[files/--XDG_CONFIG_HOME--/pry/pryrc]* Moved from files/--HOME--/.pryrc. Pry (Ruby debugger) has supported XDG since 2014, works with Ruby 2.6+.
* *[files/--XDG_CONFIG_HOME--/pg/psqlrc]* Moved from files/--HOME--/.psqlrc. PostgreSQL psql supports XDG via `${PSQLRC}` environment variable. Updated `HISTFILE` setting to use `~/.local/state/postgresql/history-` prefix (was `~/.psql_history-`).
* *[files/--XDG_CONFIG_HOME--/curlrc]* Moved from files/--HOME--/.curlrc. Curl 7.73.0+ (2020) supports XDG natively (searches `${XDG_CONFIG_HOME}/curlrc` as 2nd priority after `~/.curlrc`).
* *[files/--HOME--/.notify-osd]* Deleted (Ubuntu-only notification config file, not needed on macOS).

**Code changes:**
* *[files/--HOME--/.shellrc]* Updated ZDOTDIR default to `${XDG_CONFIG_HOME}/zsh`. Added `export HISTFILE="${XDG_STATE_HOME}/zsh/history"`. Added `export SQLITE_HISTORY="${XDG_STATE_HOME}/sqlite/history"`. Updated ANTIDOTE_PLUGIN_TXT to `${XDG_CONFIG_HOME}/zsh/plugins.txt`. Updated ANTIDOTE_PLUGIN_ZSH to `${XDG_CONFIG_HOME}/zsh/plugins.zsh`. Added `export INPUTRC="${XDG_CONFIG_HOME}/readline/inputrc"` and `export PSQLRC="${XDG_CONFIG_HOME}/pg/psqlrc"`. Fixed `load_zsh_configs()` to use explicit paths: `.zshenv` from `${HOME}`, `.zshrc`/`.zlogin` from `${ZDOTDIR}`. Performance optimization: Standardized numeric comparisons to use `(( ))` arithmetic syntax with `local -i` integer declarations instead of `[[ -lt/-gt/-eq/-ne ]]` test operators (~20% faster per comparison, bash-compatible). Affected functions: `_log_indent`, `section_header`, `is_epoch_older_than`, `is_outermost_script`, `_decrement_script_depth`, `clone_repo_into`, `_cron_method_delegator`, `print_usage`.
* *[files/--HOME--/.aliases]* Optimized WORDCHARS definition: replaced two separate `:s` substitutions with single pattern replacement `${WORDCHARS//[\/.]}`). Eliminates one parameter expansion. Performance optimization: Converted numeric comparisons to `(( ))` arithmetic syntax in `_call_ruby_git_workspace`, `pdf_to_png`, `recron`.
* *[files/--ZDOTDIR--/.zshrc]* Updated plugin file references. Added early directory creation for `${HISTFILE:h}` (zsh history directory) to prevent silent write failures. Optimized zsh-patina daemon restart check: replaced external `stat` commands with `zsh/stat` builtin module (eliminates subprocess fork overhead). Changed cache TTL from 5 minutes to 60 minutes. Replaced string comparisons with integer arithmetic for epoch/mtime checks. Performance: ~0.1ms (cached) vs ~20ms (full check) = ~20ms savings on 99% of startups.
* *[files/--ZDOTDIR--/.zlogin]* Fixed `.zshenv` compilation path to `${HOME}/.zshenv`. Updated antidote bundle compilation comment.
* *[scripts/utilities/env_vars.rb]* Updated ZDOTDIR constant to use `XDG_CONFIG_HOME.join('zsh')`. Updated ANTIDOTE_PLUGIN_TXT to `XDG_CONFIG_HOME.join('zsh', 'plugins.txt')`. Updated ANTIDOTE_PLUGIN_ZSH to `XDG_CONFIG_HOME.join('zsh', 'plugins.zsh')`. Added HISTFILE constant using `XDG_STATE_HOME.join('zsh', 'history')`. Added DOWNLOADS constant (`HOME.join('Downloads')`) for transient log files. All use cross-platform `Pathname#join`.
* *[scripts/fresh-install-of-osx.sh]* Updated ZDOTDIR initialization to `${XDG_CONFIG_HOME}/zsh`. Optimized `_ensure_directories_exist()` to only create XDG base directories (`XDG_CACHE_HOME`, `XDG_CONFIG_HOME`) - removed creation of subdirectories that are automatically created by tools (ANTIDOTE_HOME via git clone, DOTFILES_DIR via clone_repo_into), install-dotfiles.rb (pg, pry, readline, ripgrep, postgresql, vim/undo, zsh subdirs), or never used before install-dotfiles (PERSONAL_BIN_DIR, PROJECTS_BASE_DIR, XDG_DATA_HOME, XDG_STATE_HOME). Moved brew bundle full install log to `~/Downloads/brew-bundle-full-install.log`. Moved fresh-install log to `~/Downloads/fresh-install-of-osx.log`.
* *[scripts/utilities/cron.rb]* Moved cron log files to `~/Downloads/`: `software-updates-cron-last-run.log`, `software-updates-run-log`, `software-updates-cron.log`. Uses `EnvVars::DOWNLOADS` constant.
* *[scripts/software-updates-cron.rb]* Moved run log to `~/Downloads/software-updates-run-log`. Uses `EnvVars::DOWNLOADS` constant.
* *[files/--XDG_CONFIG_HOME--/vim/vimrc]* Added XDG Base Directory support: configures `undodir` to use `${XDG_STATE_HOME}/vim/undo` with automatic directory creation. Removed hardcoded `/tmp` undodir (was non-persistent across reboots).
* *[files/--XDG_CONFIG_HOME--/iex/iex.exs]* Migrated from `~/.iex.exs` to XDG location. Elixir IEx supports `XDG_CONFIG_HOME/iex/iex.exs` natively.
* *[files/--XDG_CONFIG_HOME--/kdiff3/kdiff3rc]* Migrated from `~/.kdiff3rc` to XDG location. KDiff3 supports `XDG_CONFIG_HOME/kdiff3/kdiff3rc` natively.
* *[files/--HOME--/custom.gitignore]* Updated: removed root-level entries for all moved dotfiles. Added XDG entries: `/.config/curlrc`, `/.config/iex/iex.exs`, `/.config/kdiff3/kdiff3rc`, `/.config/pg/psqlrc`, `/.config/pry/pryrc`, `/.config/readline/inputrc`, `/.config/ripgrep/config`, `/.config/shellcheck/shellcheckrc`, `/.config/vim/`, `/.config/zsh/`. Replaced wildcard `/.config/zsh/*` with explicit list of symlinked files and pattern for generated files (`*.zwc`, `plugins.zsh`). Changed `/.local/` → `/.local/*` and added un-ignore patterns for tracking history in XDG location: `!/.local/state/`, `/.local/state/*`, `!/.local/state/postgresql/`, `!/.local/state/sqlite/`. Zsh history (`.local/state/zsh/history`) remains ignored. Added `/.sqlite_history` to ignored files (old location).
* *[Adoption.md]* Updated bootstrap command to write log to `~/Downloads/fresh-install-of-osx.log` instead of `~/fresh-install-of-osx.log`.
* *[.ai/domains/edit-checklist.md]* Added Step 7: Delete stale `.zwc` bytecode files after editing zsh scripts. Prevents loading old compiled code when source has changed.

**Benefits:**
* **16 fewer visible dotfiles in ${HOME}**: `.aliases`, `.zshrc`, `.zlogin`, `.zsh_plugins.txt`, `.zsh_plugins.zsh`, `.zsh_history`, `.vimrc`, `.vim/`, `.shellcheckrc`, `.ripgreprc`, `.inputrc`, `.pryrc`, `.psqlrc`, `.curlrc`, `.iex.exs`, `.kdiff3rc` moved to subdirectories
* **31 fewer psql history files in ${HOME}**: All `.psql_history-*` files moved to `~/.local/state/postgresql/`
* **5 fewer log files in ${HOME}**: Fresh-install log, brew log, and cron logs moved to `~/Downloads/`
* **Better organization**: All tool configs grouped in `~/.config/` subdirectories, state files (history, undo) in `~/.local/state/`, transient logs in `~/Downloads/`
* **XDG compliance**: Config in ${XDG_CONFIG_HOME}, state in ${XDG_STATE_HOME} per XDG Base Directory spec
* **Location independence**: Plugin files decoupled from ZDOTDIR - even if ZDOTDIR reverts to ${HOME}, plugins stay in `~/.config/zsh/`
* **Unhidden plugin files**: `plugins.txt` easier to find and edit than `.zsh_plugins.txt`
* **Vim undo persistence**: Undo files now survive reboots (was `/tmp`, cleared on restart) with proper security (0700 permissions)
* **Log file visibility**: Logs in `~/Downloads/` easier to find than hidden files in `~/`
* **Ruby 2.6 compatibility**: Pry XDG support verified to work with system Ruby 2.6 (macOS default)
* **Cross-platform**: Uses `Pathname#join` for path construction

**Not migrated (intentionally left in ${HOME}):**
* `.irbrc` - Requires Ruby 3.1+ for XDG support (system Ruby is 2.6)
* `.gemrc` - Requires Ruby 3.0+ for XDG support (system Ruby is 2.6)
* `.sqliterc` - No XDG support, hardcoded to `~/.sqliterc`


#### Adopting these changes

**Step 1: Run install-dotfiles.rb**
```bash
~/.config/dotfiles/scripts/install-dotfiles.rb
```

This creates/updates symlinks:
- `~/.zshenv` → dotfiles/files/--HOME--/.zshenv (new)
- `~/.config/zsh/.aliases` → dotfiles/files/--ZDOTDIR--/.aliases (moved from ~/.aliases)
- `~/.config/zsh/.zshrc` → dotfiles/files/--ZDOTDIR--/.zshrc (moved from ~/)
- `~/.config/zsh/.zlogin` → dotfiles/files/--ZDOTDIR--/.zlogin (moved from ~/)
- `~/.config/zsh/plugins.txt` → dotfiles/files/--XDG_CONFIG_HOME--/zsh/plugins.txt (moved + renamed)
- `~/.config/curlrc` → dotfiles/files/--XDG_CONFIG_HOME--/curlrc (moved from ~/.curlrc)
- `~/.config/iex/iex.exs` → dotfiles/files/--XDG_CONFIG_HOME--/iex/iex.exs (moved from ~/.iex.exs)
- `~/.config/kdiff3/kdiff3rc` → dotfiles/files/--XDG_CONFIG_HOME--/kdiff3/kdiff3rc (moved from ~/.kdiff3rc)
- `~/.config/pg/psqlrc` → dotfiles/files/--XDG_CONFIG_HOME--/pg/psqlrc (moved from ~/.psqlrc)
- `~/.config/pry/pryrc` → dotfiles/files/--XDG_CONFIG_HOME--/pry/pryrc (moved from ~/.pryrc)
- `~/.config/readline/inputrc` → dotfiles/files/--XDG_CONFIG_HOME--/readline/inputrc (moved from ~/.inputrc)
- `~/.config/ripgrep/config` → dotfiles/files/--XDG_CONFIG_HOME--/ripgrep/config (moved from ~/.ripgreprc)
- `~/.config/shellcheck/shellcheckrc` → dotfiles/files/--XDG_CONFIG_HOME--/shellcheck/shellcheckrc (moved from ~/.shellcheckrc)
- `~/.config/vim/vimrc` → dotfiles/files/--XDG_CONFIG_HOME--/vim/vimrc (moved from ~/.vimrc)
- `~/.config/vim/autoload/plug.vim` → dotfiles/files/--XDG_CONFIG_HOME--/vim/autoload/plug.vim (moved from ~/.vim/autoload/)

**Step 2: Remove broken symlinks from ${HOME}**
```bash
# Remove old symlinks that now point to non-existent files in dotfiles repo
rm -f ~/.aliases ~/.curlrc ~/.inputrc ~/.pryrc ~/.psqlrc ~/.ripgreprc ~/.iex.exs ~/.kdiff3rc

# Verify removal
ls -la ~ | grep -E '\.(aliases|curlrc|inputrc|pryrc|psqlrc|ripgreprc|iex\.exs|kdiff3rc)'  # Should show nothing
```

**Step 3: Migrate history files (one-time manual steps)**
```bash
# Migrate zsh history
mkdir -p ~/.local/state/zsh
cp ~/.zsh_history ~/.local/state/zsh/history

# Migrate PostgreSQL psql history files
mkdir -p ~/.local/state/postgresql
for file in ~/.psql_history-*; do
  [ -f "${file}" ] && mv "${file}" ~/.local/state/postgresql/history-${file##*/.psql_history-}
done

# Migrate SQLite history (if it exists)
if [ -f ~/.sqlite_history ]; then
  mkdir -p ~/.local/state/sqlite
  mv ~/.sqlite_history ~/.local/state/sqlite/history
fi

# Verify migrations
ls -la ~/.local/state/zsh/history
ls -la ~/.local/state/postgresql/
ls -la ~/.local/state/sqlite/history 2>/dev/null || echo "No SQLite history to migrate"

# Vim undo directory will be auto-created on first vim startup
# (vimrc includes automatic directory creation with proper permissions)
```

**Step 4: Restart terminal and test tools**
```bash
# Restart shell
exec zsh

# Test vim
vim /tmp/test.txt
# Make some changes, save, quit, reopen to test undo persistence

# Verify tool configs are loaded from new locations
rg --version  # Should load from ~/.config/ripgrep/config
pry -e "exit" 2>/dev/null  # Should load from ~/.config/pry/pryrc (if pry installed)
curl --version  # Should load from ~/.config/curlrc

# Verify environment variables
echo ${ZDOTDIR}  # Expected: ~/.config/zsh
echo ${HISTFILE}  # Expected: ~/.local/state/zsh/history
echo ${INPUTRC}  # Expected: ~/.config/readline/inputrc
echo ${PSQLRC}  # Expected: ~/.config/pg/psqlrc
echo ${SQLITE_HISTORY}  # Expected: ~/.local/state/sqlite/history
```

Antidote bundle will automatically regenerate in new location (`~/.config/zsh/plugins.zsh`) on first shell startup.
Vim will automatically create `~/.local/state/vim/undo/` on first edit.

**Step 5: Regenerate crontab (moves log files to Downloads)**
```bash
# This updates the crontab with new log file paths
recron

# Verify the crontab was updated
crontab -l | grep "Downloads"
# Should show: tmplog=~/Downloads/software-updates-cron-last-run.log
```

**Step 6: Clean up old files (optional, after verifying everything works)**
```bash
# Only after verifying the new locations work correctly:
rm ~/.zsh_history           # History now in ~/.local/state/zsh/history
rm ~/.zsh_plugins.zsh       # Bundle now in ~/.config/zsh/plugins.zsh
rm ~/.vimrc                 # Vimrc now in ~/.config/vim/vimrc (if symlink, will be auto-removed by install-dotfiles.rb)
rm -rf ~/.vim/              # Vim autoload now in ~/.config/vim/autoload/ (if symlink, will be auto-removed by install-dotfiles.rb)
rm ~/.shellcheckrc          # Shellcheckrc now in ~/.config/shellcheck/shellcheckrc (if symlink, will be auto-removed by install-dotfiles.rb)

# Clean up old log files after crontab regeneration
rm ~/.software-updates-cron-last-run.log 2>/dev/null   # Now in ~/Downloads/
rm ~/.software-updates-run-log 2>/dev/null             # Now in ~/Downloads/
rm ~/software-updates-cron.log 2>/dev/null             # Now in ~/Downloads/
rm ~/brew-bundle-full-install.log 2>/dev/null          # Now in ~/Downloads/
```

**Technical notes:**

*Why .zshenv stays in ${HOME}:* Zsh always reads `.zshenv` from `${HOME}` first, before looking at any other configuration. This is by design and cannot be changed. `.zshenv` sets `ZDOTDIR` to tell zsh where to find the other files.

*Why plugins are in XDG_CONFIG_HOME, not ZDOTDIR:* Plugin files are intentionally decoupled from ZDOTDIR. If ZDOTDIR is reverted to ${HOME}, plugins stay in `~/.config/zsh/`. This achieves the goal of keeping ${HOME} uncluttered regardless of ZDOTDIR setting.

*Why history is in XDG_STATE_HOME:* Per XDG Base Directory spec: Config → ${XDG_CONFIG_HOME} (.zshrc, settings), Data → ${XDG_DATA_HOME} (application resources), Cache → ${XDG_CACHE_HOME} (ephemeral, can be deleted), State → ${XDG_STATE_HOME} (persistent mutable data like history, logs). History is mutable state that persists between sessions.

---

### 3.2.23

#### Fix git upreb for read-only repos, add non-interactive Homebrew upgrades, fix profiles repo squashing

* *[scripts/recreate-repository.rb]* Fixed force-squash detection for profiles repo. Was comparing basename `'browser-profiles'` against `KEYBASE_PROFILES_REPO_NAME` `'profiles'`, which never matched. Now directly compares full path against `PERSONAL_PROFILES_DIR`. Result: profiles repo always force-squashed, HOME repo respects `-f` flag.

---

### 3.2.22

#### Optimize starship prompt, git size measurements, and migrate to zsh-patina instead of fast-syntax-highlighting

* *[files/--XDG_CONFIG_HOME--/starship.toml]* Renamed `[custom.git_clean_arrow]` to `[custom.git_sync_status]` for better semantic clarity (matches `git sync-status` alias). Module shows green arrow when repo is clean AND synced with tracking branch. Optimized to use single `git sync-status` alias (replaces 3 separate git commands). Performance cost: ~30-50ms per prompt (was ~100-180ms), savings of ~70-130ms. Updated `[custom.git_size]` documentation to note parallel execution behavior - runs concurrently with `git_status`, making actual overhead only ~2.5ms despite 35ms execution time. Visual flow: clean+synced repos show green arrow after size, dirty/ahead/behind repos show yellow arrow + status symbols.

* *[files/--HOME--/.gitconfig]* Simplified `git size` alias to always use `git count-objects -vH` (2-3x faster than `du -sh`). Removed conditional `GIT_SIZE_FAST` env var logic. Now uses `grep size-pack | awk '{print $2, $3}'` to extract pack size only. Uses `GIT_SIZE_QUIET` env var to suppress header output when called from starship.

* *[scripts/utilities/path_utils.rb]* Added `git_repo_size_kb(repo_dir)` method - returns pack size in KB via `git count-objects -vH`. Parses size-pack line, converts units (KiB/MiB/GiB) to KB. Handles both repo root and `.git` directory paths. Added `git_repo_size_human(repo_dir)` method - returns formatted pack size string via `git size` alias with `GIT_SIZE_QUIET=1`. Both methods 2-3x faster than `du`-based equivalents (~10-20ms vs ~50ms).

* *[scripts/utilities/profiles_repo.rb]* Updated `check_size_limit()` to use `git_repo_size_kb()` and `git_repo_size_human()` instead of `dir_size_kb()` and `dir_size_human()`. Updated error/debug messages to reference "pack size" instead of ".git directory size". Method documentation updated to note pack-size-only measurement and performance improvement (60-80% faster).

* *[files/--ZDOTDIR--/.zsh_plugins.txt]* Replaced `zdharma-continuum/fast-syntax-highlighting` with zsh-patina (Rust-based syntax highlighter). fast-syntax-highlighting removed from antidote bundle and commented out as fallback. Added detailed comments explaining zsh-patina benefits: 62% faster input lag (1.4ms vs 3.6ms), dynamic highlighting (invalid commands shown in red, existing files underlined), high-quality Sublime Text syntax definitions via syntect, and Rust daemon architecture for sub-millisecond highlighting shared between sessions.

* *[files/--ZDOTDIR--/.zshrc]* Added zsh-patina activation after antidote bundle loads. Uses cached activation pattern (same as mise/starship) to avoid forking binary on every shell start: cache stored at `~/.cache/zsh-patina-activate-cache.zsh`, regenerated when zsh-patina binary is updated (mtime check via `is_file_older_than`), compiled to `.zwc` bytecode for faster loading. Guard `(($+commands[zsh-patina]))` ensures graceful degradation on vanilla OS before brew installs it. Activation must happen after antidote bundle loads (which sets up ZLE hooks).

* *[files/--HOME--/Brewfile]* Added `brew 'zsh-patina'` with inline comment noting it's a Rust-based syntax highlighter that's 62% faster for input lag than fast-syntax-highlighting.

* *[files/--XDG_CONFIG_HOME--/zsh-patina/config.toml]* Created zsh-patina configuration file to match fast-syntax-highlighting's default color scheme. Uses custom theme `fsh-default` (stored in themes/ subdirectory). Configuration enables dynamic highlighting (invalid commands in red, existing paths in magenta + underline), sets reasonable performance limits (max_line_length=20000, timeout_ms=500).

* *[files/--XDG_CONFIG_HOME--/zsh-patina/themes/fsh-default.toml]* Created custom theme matching fast-syntax-highlighting's default colors exactly: commands (cd, ls, git) = green, keywords (if, then, while) = yellow, paths (existing files/dirs) = magenta + underline, strings = yellow, variables = cyan, comments = gray. Dynamic features: valid commands = green, invalid commands = red, existing paths = magenta + underline.

**Performance impact (zsh-bench measurements)**:
- Starship prompt: 156.9ms → ~130-200ms (git_clean_arrow re-enabled for sync visibility, ~100-180ms cost)
- Ruby size checks: ~100ms → ~20-40ms (60-80% faster)
- Manual `git size`: ~50ms → ~10-20ms (2-3x faster)
- **Input lag: 3.873ms → 1.502ms (61% faster)** ⭐ Most noticeable while typing!
- First prompt lag: 156.518ms → 115.393ms (26% faster)
- Command lag: 156.909ms → 109.178ms (30% faster)
- First command lag: 354.000ms → 268.069ms (24% faster)
- Exit time: 53.435ms → 48.387ms (9% faster)

**Key learning**: Starship executes git modules in parallel. git_size (35ms) runs concurrently with git_status (27ms), so prompt time is dominated by slowest operation. Actual overhead of git_size is only ~2.5ms, not 35ms. git_clean_arrow (~100-180ms) provides essential sync visibility (ahead/behind status) - acceptable trade-off for knowing when commits need push/pull. zsh-patina's Rust daemon provides sub-millisecond syntax highlighting without blocking the main shell process, delivering 61% faster input lag that matches published benchmarks (62% claimed).

#### Fix git upreb to support read-only repos and remove redundant push

* *[files/--HOME--/.gitconfig]* upreb alias: Only push when upstream remote exists (fork workflow)
  - WITH upstream: fetch all → rebase upstream → push to origin
  - WITHOUT upstream: fetch all → rebase origin → NO push
  - Fixes permission denied errors on read-only repos like zsh-bench

* *[files/--XDG_CONFIG_HOME--/zsh/upreb]* Remove redundant push after git upreb call
  - git upreb alias already handles push correctly based on upstream
  - Extra push was causing duplicate push attempts and errors
  - Now cleanly delegates all push logic to the alias

#### Adopting these changes

* Run `brew bundle` to install zsh-patina (and update any other packages)
* Run `install-dotfiles.rb` to symlink zsh-patina config files (config.toml and themes/fsh-default.toml)
* Restart terminal to reload zsh configuration and activate zsh-patina
* Verify color scheme matches FSH: commands should be GREEN, paths should be MAGENTA + underlined, invalid commands should be RED
* Verify prompt still shows git branch, status symbols, and repo size
* Check zsh-patina daemon status: `zsh-patina status` (should show PID)
* Performance improvement is automatic, most noticeable when typing commands (61% faster input lag)
* **Note**: The daemon auto-restarts when config/theme files are modified (checked on each new shell). Manual `zsh-patina restart` only needed if editing config while keeping same shell session open.

---

### 3.2.21

#### Conditionally suppress section_header in autoload scripts when called from wrapper scripts

* *[files/--XDG_CONFIG_HOME--/zsh/cc, files/--XDG_CONFIG_HOME--/zsh/push]* Added conditional `section_header` display based on `_DOTFILES_SCRIPT_DEPTH`. Headers are only shown when `_DOTFILES_SCRIPT_DEPTH <= 0` (direct invocation). When called from wrapper scripts that already printed their own header via `print_script_start`, the autoload scripts skip their `section_header` to avoid duplicate headers.

* *[.ai/domains/script-depth-tracking.md]* Documented the conditional output pattern for autoload functions. Added "Conditional Output Based on Depth" section with complete examples of suppressing section_header when called from wrapper scripts, including wrapper script template and output comparison.

**Why this matters**:
- Eliminates duplicate headers when wrapper scripts call autoload functions
- Wrapper scripts (e.g., `push-browser-profiles.sh`) use `print_script_start` for lifecycle management
- Autoload scripts retain headers for direct invocation (`git push`, `git cc`, or direct function calls)
- DRY principle: Wrapper provides overall context, autoload provides operation details only when not nested

**Usage patterns**:
```bash
# Direct invocation - shows section_header
git push                     # "Pushing '/path/to/repo'"
git cc                       # "Compressing '/path/to/repo'"

# Via wrapper script - no duplicate header
push-browser-profiles.sh     # "Starting..." (from wrapper), then git output (no section_header)
cc-browser-profiles.sh       # "Starting..." (from wrapper), then git output (no section_header)
```

#### Adopting these changes

* Restart terminal to reload zsh autoload functions.

---

### 3.2.20

#### Enhanced logging and monitoring utilities

* *[scripts/utilities/logging.rb]* Added structured logging with file output and log level filtering. Set `LOG_FILE=/path/to/file` to write logs to file with automatic rotation (keeps last 5 files, max 10MB each). Set `LOG_FORMAT=json` for JSON-formatted logs or `LOG_FORMAT=text` for human-readable logs. Set `LOG_LEVEL=debug|info|success|warn|error|user_action` to filter messages by severity (default: info). Console output unchanged (human-readable with colors). Required modules: `json`, `fileutils`.

* *[scripts/utilities/cron.rb]* Added crontab validation to `restore_cron()` via `_valid_crontab?` helper. Validates syntax before installation: checks file is readable/non-empty, validates line format (comments, env vars, cron entries with 6+ fields). Prevents installing malformed crontab files. Added `_cleanup_old_backups` helper to `suspend_cron()` - keeps only the 5 most recent backup files in `${TMPDIR}`, sorted by mtime, deletes oldest.

* *[scripts/utilities/macos.rb]* Enhanced `kill_login_item_apps()` with process verification and graceful termination. Uses `_process_running?` helper (via `pgrep -x`) to check if process exists before kill. Sends SIGTERM, waits 2 seconds, verifies termination, falls back to SIGKILL (-9) if needed. Logs warnings for failed terminations. Added notification rate limiting to `notify()` - deduplicates notifications within 60-second window, tracks history in `@_notification_history`, auto-cleans entries older than 5 minutes. Prevents spam from repeated errors.

**Usage examples**:
```bash
# Log level filtering
LOG_LEVEL=warn ruby script.rb              # Show only warnings and errors
LOG_LEVEL=debug DEBUG=true ruby script.rb  # Show all messages including debug

# Structured logging with rotation
LOG_FILE=~/logs/script.log LOG_FORMAT=json ruby script.rb  # JSON logs
LOG_FILE=~/logs/script.log LOG_FORMAT=text ruby script.rb  # Human-readable logs
```

* *[scripts/add-upstream-git-config.rb]* Added `extend Core` after `extend self` to enable unqualified `nil_or_empty?` calls in module methods. Maintains consistency with other utility modules.

**Enhancements impact**:
- Logging methods now check `_should_log?(level)` before printing (filters based on LOG_LEVEL)
- File output writes to `LOG_FILE` if set, with format determined by `LOG_FORMAT` env var
- Log rotation prevents unbounded growth (10MB limit per file, 5 files max)
- Cron operations validate syntax before modifying system crontab
- Cron backups no longer accumulate indefinitely in `${TMPDIR}`
- Process termination is safer (verifies process exists, retries with SIGKILL if needed)
- Notification spam prevented via 60-second deduplication window

#### Adopting these changes

* Restart terminal to reload zsh functions if using any autoload scripts that depend on updated utilities.
* No action required for existing scripts - all enhancements are opt-in via environment variables.
* To enable structured logging: set `LOG_FILE`, `LOG_FORMAT`, and/or `LOG_LEVEL` env vars.

---

### 3.2.19

#### Global git hooks + wrapper functions for lifecycle management

* *[files/--XDG_CONFIG_HOME--/git/hooks/pre-push]* Added global git hook for pre-push validation. Uses optimized shell patterns: inline `${PWD:t}` for basename (no subshell), utility functions (`is_directory`, `is_executable`) instead of raw tests, local array for hook paths. Execution order: repo-specific `.git/hooks.local/pre-push` (e.g., Husky/lint-staged), then per-repo customization `${PERSONAL_BIN_DIR}/pre-<command>-<basename>.sh`.

* *[files/--HOME--/.gitconfig]* Added `core.hooksPath = ~/.config/git/hooks` to enable global hooks for all repositories. Hooks are automatically active for all repositories (existing and newly cloned) without per-repo installation.

* *[files/--HOME--/custom.gitignore]* Added `/.config/git/hooks/*` to symlinked files section (hooks are symlinked by `install-dotfiles.rb` from dotfiles repo to `~/.config/git/hooks/`).

* *[Extras.md, .ai/domains/git-config.md, Adoption.md]* Updated documentation to reflect that **git has NO `post-push` hook** (only `pre-push` exists - this is intentional design, not a bug). For operations requiring cleanup after push completes (e.g., cron resume), use wrapper functions instead of hooks. EXIT traps in pre-push hooks do NOT work because the trap fires when the hook script exits (before git starts the push).

* *[${PERSONAL_BIN_DIR}/push-browser-profiles.sh]* Created wrapper script for browser-profiles push with cron suspension. Uses `with_cron_suspended _push` pattern: suspends cron before push, restores it after push completes (regardless of whether data was pushed or "Everything up-to-date"), cleans up backup file. Handles errors via EXIT trap - cron always restored.

**Benefits of hybrid approach**:
- ✅ Works for all git operations with native hooks (pre-push, pre-commit, post-commit, post-merge, etc.)
- ✅ Automatic installation on clone (no per-repo setup)
- ✅ Simple pre-validation scripts (no autoload loading, no depth tracking)
- ✅ Chains with repo-specific hooks (Husky, lint-staged, etc.)
- ✅ Wrapper functions handle lifecycle management (before + after) without hook limitations

**When to use each approach**:
- **Pre-validation hooks:** Need validation BEFORE operation starts (tests, linting)
- **Wrapper functions:** Need cleanup AFTER operation completes (cron resume, mtime restore)

#### Root directory write protection

* *[files/--HOME--/.shellrc]* Added `is_root_dir()` utility function to check if a path is root `/`. Mirrors shell pattern `[[ "${path}" == "/" ]]` with semantic name. Used inline with `${path:h}` parameter expansion to validate parent directories before write operations: `is_root_dir "${target_path:h}"`.

* *[files/--HOME--/.shellrc]* Added root directory protection to `ensure_dir_exists()`, `recompile_zsh_script()`, and `clone_repo_into()`. Each function checks parent directory with `is_root_dir "${path:h}"` before performing write operations (mkdir, rm, zrecompile). Prevents catastrophic operations like creating `/mydir` or deleting `/.cache` when environment variables are unset or misconfigured.

* *[files/--HOME--/.aliases]* Added root directory protection to `delete_caches()` and `with_cron_suspended()`. Uses same `is_root_dir "${path:h}"` pattern to prevent deleting cache directories or cron backup files in root.

* *[scripts/utilities/path_utils.rb]* Added `PathUtils.root_dir?(path)` to check if path is root `/`. Mirrors shell `is_root_dir()` function. Added `PathUtils.safe_for_write?(path)` to check if parent directory is not root (safe for write operations). Both methods handle Pathname and String inputs, with automatic type conversion.

* *[scripts/utilities/cron.rb]* Added root directory protection to `resume_cron()` and `with_cron_suspended()` using `PathUtils.safe_for_write?(backup_file)`. Prevents deleting cron backup files in root directory.

* *[.ai/domains/shell-scripting.md]* Added `is_root_dir` to Common Substitutions table with usage pattern `is_root_dir "${path:h}"`. Added example demonstrating root directory protection before write operations. Cross-referenced Ruby equivalent `PathUtils.root_dir?`.

* *[files/--HOME--/.shellrc]* Refactored `is_directory()` to use `! is_root_dir "${1}"` instead of hardcoded `[[ "${1}" != "/" ]]` for DRY principle. Single source of truth for root directory check.

* *[files/--HOME--/.aliases]* Refactored `home` alias to use dynamic basename `${DOTFILES_DIR:t}` instead of hardcoded `.dotfiles` for portability across systems with different dotfiles directory names.

All error/warn messages follow unified color conventions (paths use cyan + single quotes).

#### Cross-platform path handling improvements

* *[scripts/utilities/path_utils.rb]* Replaced hardcoded `'/'` with `File::SEPARATOR` in `root_dir?` method for cross-platform compatibility (Windows uses `\`). Refactored `valid_directory?` to use `root_dir?` method instead of inline check for DRY principle.

* *[scripts/utilities/git_processor.rb]* Replaced hardcoded `'/'` with `File::SEPARATOR` in `basename_from_url` method's regex pattern and split operation for cross-platform compatibility.

* *[scripts/recreate-repository.rb]* Replaced hardcoded `'/'` with `File::SEPARATOR` in directory path chomp operation for cross-platform compatibility.

* *[scripts/utilities/antidote.rb]* Combined zsh flags from `'zsh', '-f', '-c'` to `'zsh', '-fc'` for consistency with shell flag combining conventions.

#### Git GC optimization and rerere cache preservation

* *[files/--HOME--/.gitconfig]* **CRITICAL FIX**: Changed `gc.pruneExpire = now` → `2.weeks.ago` to preserve amended commits and deleted branches for 2 weeks instead of deleting immediately. This was causing loss of recent history when running `git cc`.

* *[files/--HOME--/.gitconfig]* Added git gc optimization settings:
  - `autoDetach = true` - Runs gc in background (non-blocking) when auto-gc triggers
  - `autoPackLimit = 50` - Consolidates packs when 50+ exist (prevents pack file proliferation)
  - `bigPackThreshold = 512m` - Keeps packs >512MB separate to avoid expensive repacking of large unchanged packs
  - `cruftPacks = true` - Stores unreachable objects in cruft packs instead of loose objects (better compression, faster gc)

* *[files/--HOME--/.gitconfig]* Updated rerere cache retention from 1 week to 3 weeks (`gc.rerereResolved = 3.weeks.ago`) to prevent losing recent conflict resolutions. Unresolved conflicts kept for 1 week (`gc.rerereUnresolved = 1.week.ago`).

* *[files/--HOME--/.gitconfig]* Removed redundant `git rerere gc` call from `cc` alias - `git maintenance run --task=gc` already includes `git gc`, which automatically runs rerere gc internally. Updated comment to document this behavior.

**Disk space impact**:
- Slightly more disk space for 2-week unreachable object window (vs immediate pruning)
- Cruft packs compress better than loose objects, offsetting this
- Large packs no longer repacked unnecessarily (saves CPU/disk I/O)

**Recovery window**:
- Amended commits: **2 weeks** (was immediate deletion)
- Deleted branches: **2 weeks** (was immediate deletion)
- Reflog entries: **2 weeks** (unchanged)
- Rerere resolutions: **3 weeks** (was 1 week)

#### Multi-repo command alias

* *[files/--HOME--/.aliases]* Added `my-repos` alias as shorthand for running commands in home, dotfiles, and browser-profiles repos. Uses dynamic basename expansion: `FILTER='(/${HOME:t}/\.git|/${DOTFILES_DIR:t}/\.git|/${PERSONAL_PROFILES_DIR:t}/\.git)$' all <command>`. The FILTER regex matches `.git` directory paths using zsh parameter expansion (`:t` gets tail/basename), making it portable across systems regardless of username.

**Usage examples**:
```zsh
my-repos st         # Runs 'git st' in home + dotfiles + browser-profiles
my-repos push       # Runs 'git push' in all three repos
my-repos upreb      # Runs 'git upreb' in all three repos

# Or use FILTER directly for ad-hoc filtering:
FILTER='dotfiles' all st                     # Only dotfiles repo
FILTER='(vijay|profiles)$' all st            # Home + browser-profiles
```

**Comparison with existing autoload functions**:
- `my-repos st` - Quick interactive status check (home + dotfiles + browser-profiles)
- `status_all_repos` - Comprehensive check via Ruby (includes Chrome profile subdirs if they're git repos)
- `update_all_repos` - Cron job automation (stages/commits auto-generated content in home + browser-profiles)

**Why an alias instead of a function**:
- 3 lines instead of 28 lines
- No hardcoded usernames - uses `${HOME:t}`, `${DOTFILES_DIR:t}`, `${PERSONAL_PROFILES_DIR:t}`
- No need for git command detection logic (handled by `all` alias)
- Transparent - just sets FILTER env var before calling `all`
- Easy to customize - users can set FILTER to any regex pattern

#### Adopting these changes

* Global git hooks are installed automatically by `install-dotfiles.rb` - no action required
* **For repositories requiring lifecycle management** (e.g., cron suspension during push), create wrapper script in `${PERSONAL_BIN_DIR}`:
  ```zsh
  # push-browser-profiles.sh (see Adoption.md § 4.5.1 for complete example)
  with_cron_suspended _push "$@"
  ```
  Make executable: `chmod +x ${PERSONAL_BIN_DIR}/push-browser-profiles.sh`
  Invoke: `cd ~/personal/vijay/browser-profiles && ./push-browser-profiles.sh`
* Root directory protection is defensive - no action required
* Restart terminal to reload `${ZDOTDIR}/.aliases` with new `my-repos` alias and `.shellrc` with root protection utilities
* New utility functions available for use in custom scripts:
  * Shell: `is_root_dir "${path}"` - returns true if path is root `/`
  * Shell: `my-repos <command>` - runs command in home + dotfiles + browser-profiles repos
  * Ruby: `PathUtils.root_dir?(path)` - returns true if path is root
  * Ruby: `PathUtils.safe_for_write?(path)` - returns true if parent directory is not root

---

### 3.2.18

* *[Brewfile]* Replaced Sol, Stats, Thaw with Vorssaint (menu bar tools). Vorssaint provides Metrics (replaces Stats), window preview (replaces Dockdoor), extension of menubar (handled by macos 27 as overflow replacing thaw) and window tiling and clipboard history (replaces sol) in a single app. Issue #115 (Zoom hanging) was fixed in Vorssaint v3.1.8 (July 7, 2026); current version v3.2.0 includes the fix.
* Switched back to using Spotlight for launching apps since Sol is no longer used/installed.
* Use utility methods from `CommandUtils` instead of direct `system` calls in ruby classes.

---

### 3.2.17

#### Ruby code quality improvements and pattern documentation

* *[scripts/utilities/command_utils.rb, git_processor.rb, macos.rb]* Standardized `nil_or_empty?` guard pattern: check nil/empty BEFORE calling `.strip`, cache stripped result AFTER check (only if used multiple times). Eliminates redundant checks and prevents potential nil crashes.

* *[scripts/utilities/git_processor.rb]* Hot path optimization: extracted static arrays (`STREAMING_COMMANDS`, `QUIET_FLAGS`) to frozen constants at class level. Eliminates repeated allocations (2 arrays per git command = 100s per cron run).

* *[scripts/utilities/command_utils.rb]* Enhanced `CommandUtils.run_silent(*command, out:, err:)` to accept optional `out` and `err` parameters (both defaulting to `File::NULL`). Supports selective output suppression (`err: :err` shows stderr), output redirection (`out: '/path/to/file'`), and full suppression (default). Returns boolean (true if exit 0).

* *[11 Ruby files]* Migrated 26 call sites from verbose `system(..., out: File::NULL)` and `system(..., out: File::NULL, err: File::NULL)` patterns to `CommandUtils.run_silent(...)`: software-updates-cron.rb (5), cron.rb (1), macos.rb (6), plist.rb (4), path_utils.rb (1), capture-prefs.rb (1), cleanup-browser-profiles.rb (2), setup-login-item.rb (1), plus 5 call sites updated to use optional parameters (selective suppression/redirection instead of both).

---

### 3.2.16

#### Git alias consolidation and cleanup

* *[files/--HOME--/.gitconfig]* Added new `list-old` alias to list all remote branches with no commits in a specified timeframe (defaults to 10 days). Accepts optional `--since` flag for custom timeframes (e.g., `--since 30.days`, `--since 2.weeks`). Output format shows `<last commit relative date> | <branch name>`, sorted oldest first. Supports optional directory argument. Complements existing `git old` alias which checks a single branch.

* *[files/--HOME--/.gitconfig]* Consolidated incoming change aliases (`in`, `inc`, `inp`) into single `git in` with optional flags: default (commit summary with stats), `-d` (combined diff), `-p` (full patches). Removed redundant `inc` and `inp` aliases.

* *[files/--HOME--/.gitconfig]* Consolidated outgoing change aliases (`out`, `outp`) into single `git out` with optional `-p` flag: default (commit summary), `-p` (full patches). Removed redundant `outp` alias.

* *[files/--HOME--/.gitconfig]* Consolidated status aliases (`st`, `sts`, `stsub`) into single `git st` with optional flags and directory support: default (full status), `-s` (short status), `-m` (status with submodules). All modes accept optional `[<dir>]` argument. Removed redundant `sts` and `stsub` aliases.

* *[files/--HOME--/.gitconfig]* Removed duplicate `co = checkout` alias definition (was defined in both "BASIC SHORTCUTS" and "LOCAL CHANGES & STAGING" sections). Kept single definition in "BASIC SHORTCUTS" section.

* *[files/--HOME--/.gitconfig]* Removed `lt` alias marked as `[WIP/DUPLICATE]` - was incomplete and duplicative of existing `lc` alias.

* *[files/--HOME--/.gitconfig]* Enhanced `git cc` (cleanup/compress) to delete stale `refs/prefetch/*` references before running garbage collection. These refs are created by `git maintenance` and can keep old commits reachable after rebasing, preventing cleanup. The prefetch refs are now deleted early in the cleanup process and recreated fresh by the `maintenance run --task=gc` step at the end. This ensures `git cc --expire=now` after a rebase fully removes all unreachable commits without requiring manual intervention.

* *[files/--HOME--/.gitconfig]* Added `git maintain` alias to consolidate post-clone maintenance operations (restore-mtime, maintenance register/start). Idempotent and safe to run multiple times. Gracefully handles missing dependencies (restore-mtime not installed, .gitconfig-oss.inc not present on FIRST_INSTALL). Accepts optional `[<dir>]` argument. Useful for manually cloned repos or migrating old repos to background maintenance.

* *[files/--HOME--/.shellrc]* Updated `clone_repo_into()` to use `git maintain` alias instead of inline post-clone logic (8 lines → 1 line).

* *[scripts/software-updates-cron.rb]* Updated comment to reference `git maintain` alias instead of individual commands.

#### Adopting these changes

* New git alias available immediately: `git list-old [--since <timeframe>]` to find stale remote branches
* New git alias available immediately: `git maintain [<dir>]` to run post-clone maintenance (restore-mtime, maintenance register/start)
* Consolidated git aliases maintain backward compatibility via flags:
  * `git inc` → `git in -d` (combined diff of incoming changes)
  * `git inp` → `git in -p` (incoming commits with full patches)
  * `git outp` → `git out -p` (outgoing commits with full patches)
  * `git sts` → `git st -s` (short status)
  * `git stsub` → `git st -m` (status with submodules)
  * `git stsub /path` → `git st /path -m` (status with submodules in different repo)
* No breaking changes - all previous functionality preserved with cleaner interface

---

### 3.2.15

#### Ruby filter_map polyfill optimization

* *[scripts/utilities/enumerable_ext.rb]* Optimized `filter_map` polyfill implementation from two-pass to single-pass with `each_with_object` loop. Reduces intermediate array allocations on Ruby 2.6 (macOS default system Ruby). Guard ensures native Ruby 2.7+ `filter_map` is used when available. Added TODO comment documenting this file can be removed once macOS ships Ruby 2.7+ as default.

---

### 3.2.14

#### Incorporate starship-ftl for instant-prompt and Terminal.app time_shell_startup fixes

* Incorporate [starship-ftl](https://github.com/mattmc3/starship-ftl) for the instant-prompt
* Fix issue with noise output from Terminal app when running `time_shell_startup` to behave exactly like how iTerm does.

#### Adopting these changes

* Restart terminal to reload `${ZDOTDIR}/.aliases` with fixed `time_shell_startup`

### 3.2.13

#### Revamping documentation

### 3.2.12

#### GitProcessor robustness, duration utilities, and custom.gitignore maintenance

* *[scripts/utilities/git_processor.rb]* Added `repo?` guards to 15 mutation methods (`config_set`, `add_remote`, `set_remote_url`, `fetch_all`, `stage_all`, `add`, `delete_tag`, `pull`, `rm_cached`, `restore`, `commit`, `smart_commit`, `push`, `compress`, `build_commit_group`) to prevent operations on non-repos. Removed instance `repo?` memoization (`@_is_repo ||=`) to prevent stale cache after `init`/`recreate` operations - now directly checks `@dir.join('.git').exist?` each time. Kept class-level `GitProcessor.repo?(path)` memoization with `@repo_cache` hash (appropriate for validation checks across different paths during tree traversal). Added documentation explaining cache difference. Guard placement preserves original behavior: dry-run checks first (return true), then repo checks (for actual execution).

* *[scripts/utilities/core.rb]* Added `duration_since(start_time)` method to calculate elapsed seconds from Unix epoch timestamp - single source of truth for duration calculations across Ruby codebase. Added `elapsed?(start_time, threshold)` method to check if enough time has passed since reference timestamp - returns true when duration meets or exceeds threshold. Used for time-interval checks in rate-limiting scenarios (mise plugin updates, ollama model updates).

* *[scripts/software-updates-cron.rb]* Replaced all manual `Time.now.to_i - start_time` calculations with `Core.duration_since(start_time)` (4 call sites). Replaced time comparison logic (`duration < threshold`) with semantic `Core.elapsed?(timestamp, threshold)` checks (2 call sites: mise plugin updates, ollama model updates). Eliminated duplicate `duration_since` calls in ollama check (was called twice per iteration - once for comparison, once for hours calculation). Removed redundant `repo?` check for zen-browser-desktop repo - internal GitProcessor guards provide same protection.

* *[scripts/utilities/logging.rb]* Updated `print_script_duration()` to use `Core.duration_since(start_time)` instead of manual `Time.now.to_i - start_time` calculation.

* *[scripts/utilities/*.rb]* Fixed Pathname color method usage in 8 utility modules (`antidote.rb`, `command_utils.rb`, `keybase.rb`, `macos.rb`, `path_utils.rb`, `plist.rb`, `profiles_repo.rb`, `git_workspace.rb`). Color methods (`.cyan`, `.yellow`, etc.) are defined on String, not Pathname - added `.to_s` calls before color methods. Removed redundant `.to_s` on variables already documented as String type. Kept informative `repo?` checks in `git_workspace.rb:status_repo` and `profiles_repo.rb` chrome folder loop where custom logging prevents misleading "attempting..." messages before failure.

* *[files/--HOME--/.envrc]* Deleted file (no longer needed).

* *[files/--HOME--/custom.gitignore]* Removed `/.envrc` entry - synced with deletion of source file per maintenance rule.

#### Adopting these changes

* Run `install-dotfiles.rb` to sync deleted `.envrc` file and updated `custom.gitignore`
* No other user action required - changes are internal robustness improvements
* GitProcessor now safely handles non-repo directories without crashes
* Duration calculations now use consistent Core utility methods

---

### 3.2.11

#### Git clone optimization and SSH configuration standardization

* *[files/--HOME--/.shellrc]* Enhanced `clone_repo_into()` with three clone optimizations:
  * `-n` (no-checkout) prevents writing working tree to temp folder (security + speed)
  * `--filter=blob:none` (FIRST_INSTALL) downloads only commits/trees without file contents (blobs fetched on-demand)
  * `--single-branch` (FIRST_INSTALL) fetches only default branch

  Standardized SSH options: removed all inline `GIT_SSH_COMMAND` overrides since keepalive options now default in `.gitconfig` and fresh-install export. Consolidated comments.

* *[files/--HOME--/.gitconfig]* Updated `core.sshCommand` to `ssh -o ConnectTimeout=20 -o Compression=no -o ServerAliveInterval=10 -o ServerAliveCountMax=3`. Keepalive options (10s interval, 3 max failures = 30s timeout) prevent timeout on slow networks and detect dead connections quickly. Compression disabled since git protocol already compresses.

* *[scripts/fresh-install-of-osx.sh]* Updated `GIT_SSH_COMMAND` export to match `.gitconfig` options (added keepalive). Consistent SSH behavior across vanilla OS and pre-configured machines.

* *[scripts/utilities/git_workspace.rb]* `update_repo` now accepts array of paths. Updated `update_all_repos` to stage both `sol` and `defaults` directories in home repo (previously only `defaults`).

#### Adopting these changes

* Restart terminal to pick up new `.shellrc` changes

---

#### Global gitignore enhancement: Ruby support and pattern standardization

* *[files/--HOME--/.gitignore_global, files/--HOME--/custom.gitignore]* Regenerated from gitignore.io with expanded language/editor support.

---

### 3.2.9

#### Shell delegation standardization: Unified Ruby invocation pattern

* *[files/--HOME--/.shellrc]* Created `call_ruby_utility()` helper function to encapsulate Ruby invocation pattern. Accepts Ruby code string as argument, handles RUBYLIB setup automatically (adds utilities/ and bin directories to load path), preserves COLUMNS env var for terminal width detection, includes Ruby availability check (graceful no-op if Ruby not installed on vanilla OS). Added comprehensive 20-line documentation with usage examples and delegation pattern. Inlined `setup_rubylib()` function body into `call_ruby_utility()` and removed standalone `setup_rubylib()` (no longer needed as separate function). Updated 2 internal call sites: `migrate_git_repo_to_reftable()` and `_call_ruby_cron()` to use new helper. Standardized mandatory argument validation to use `${1:?function: arg required}` pattern (built-in shell error handling) instead of manual `${1:-}` + `is_zero_string` + `error` + `return 1` pattern (4 lines → 1 line). Removed 2 redundant Ruby availability guards (now handled centrally by `call_ruby_utility`).

* *[scripts/fresh-install-of-osx.sh]* Updated `_ensure_keybase_logged_in()` to use `call_ruby_utility` instead of manual `setup_rubylib` + `ruby -e` sequence. Maintains same behavior (returns boolean via exit code) with cleaner implementation.

* *[.ai/domains/ruby-scripting.md]* Updated "Shell integration" section to document `call_ruby_utility` as the standard pattern for all shell→Ruby delegation. Added benefits list (automatic RUBYLIB setup, COLUMNS preservation, Ruby availability check, consistency). Added examples showing correct usage and anti-patterns (raw `ruby -e` calls). Added delegation function pattern template. Replaced all references to manual `setup_rubylib` + `ruby -e` sequences with `call_ruby_utility` pattern.

* *[.ai/context.md]* Updated "cron.rb Exception Propagation" section to reference `call_ruby_utility` instead of `ruby -e` in explanation of how Ruby exceptions propagate to shell. Updated "Shell delegation pattern" section to document `call_ruby_utility` handles RUBYLIB setup, COLUMNS preservation, and Ruby availability check automatically.

#### Adopting these changes

* No user action required - changes are internal refactoring
* All shell→Ruby delegation now uses consistent `call_ruby_utility` pattern
* Ruby availability check centralized (single guard instead of scattered checks)
* Argument validation more concise (built-in shell error handling)

---

### 3.2.8

#### Core module refactoring: Eliminate circular dependencies and standardize timestamp handling

* *[scripts/utilities/core.rb]* Added `current_timestamp()` method returning `'YYYY-MM-DD HH:MM:SS'` format - single source of truth for all timestamp formatting across Ruby codebase. Added `running_in_tty?()` method checking if stdout is TTY or `FORCE_COLOR` set - gates interactive operations (app kill/restart, prompts) that should not run in cron/non-interactive contexts. Added comprehensive 35-line documentation defining strict rules for Core module: ZERO requires except Ruby stdlib, OS-agnostic only (no macOS/Linux-specific calls), check ENV directly (not via EnvVars to avoid circular dependency), with examples of appropriate vs inappropriate methods. These methods moved from MacOS module to eliminate circular dependency (macos.rb required logging.rb which used MacOS.current_timestamp).

* *[scripts/utilities/macos.rb]* Removed `current_timestamp()` and `running_in_tty?()` methods (now in Core module). Updated `LOGIN_ITEM_APPS` comment to document this is single source of truth (shell array `_MACOS_LOGIN_ITEM_APPS` in .aliases was dead code, removed). Added `sleep 1` after killing apps in `kill_login_item_apps()` to ensure full termination before defaults writes begin - prevents race where app's shutdown handler might flush preferences after we've started writing new values. Updated documentation explaining the sleep prevents race conditions.

* *[scripts/utilities/git_processor.rb]* Enhanced `smart_commit()` method to auto-generate commit messages when called without arguments. Detects repository state via new `commit_count()` helper - returns 0 for brand new repos, >0 for repos with history. Auto-generates "Initial commit: <timestamp>" for first commit (count == 0) or "Incremental commit: <timestamp>" otherwise. Changed signature from `smart_commit(message)` to `smart_commit(message = nil)` to support optional message. Uses `Core.current_timestamp` for consistent formatting. Works correctly for brand new repos, repos without remotes, and after `git.recreate()`. Removed `require_relative 'macos'` from requires block - now uses `Core.current_timestamp` instead of `MacOS.current_timestamp`.

* *[scripts/utilities/logging.rb]* Updated `print_script_start()` and `print_script_duration()` to use `Core.current_timestamp` instead of inline `Time.now.strftime('%Y-%m-%d %H:%M:%S')`. Eliminated circular dependency: logging.rb previously required macos.rb for timestamps, which itself required logging.rb for log methods. Core module has zero dependencies, breaking the cycle.

* *[scripts/utilities/git_workspace.rb]* Simplified `_commit_repo()` to use `git.smart_commit` with no arguments - auto-generates "Incremental commit: <timestamp>" message instead of manually constructing timestamp string. Removed manual `Time.now.strftime` call and `timestamp` variable.

* *[scripts/software-updates-cron.rb]* Updated 3 call sites to use `Core.current_timestamp` instead of `MacOS.current_timestamp`. Added `require_relative 'utilities/core'` to requires block. Maintains consistent timestamp format across all log entries and status updates.

* *[scripts/capture-prefs.rb]* Updated to use `Core.running_in_tty?` instead of `MacOS.running_in_tty?` in conditional for killing/restarting login-item apps. Only kills apps on import when running interactively (not in cron). Added `require_relative 'utilities/core'` to requires block.

* *[scripts/recreate-repository.rb]* Simplified to use `git.smart_commit` with no arguments instead of manually constructing commit message with `MacOS.current_timestamp` and force/incremental prefix logic. Auto-generation in `smart_commit` handles Initial vs Incremental detection via commit count, eliminating duplicate logic.

* *[scripts/osx-defaults.sh]* Updated comment documenting canonical login-item app list location changed from `_MACOS_LOGIN_ITEM_APPS` (.aliases § 3n) to `MacOS::LOGIN_ITEM_APPS` (scripts/utilities/macos.rb). Shell array was dead code (never referenced, only Ruby constant used).

* *[files/--HOME--/.aliases]* Removed 26-line dead code `_MACOS_LOGIN_ITEM_APPS` array. This shell array was never used - all scripts call Ruby `MacOS.kill_login_item_apps` and `MacOS.restart_login_item_apps` which read from `MacOS::LOGIN_ITEM_APPS` constant. Comment claimed array was duplicated in both .aliases and macos.rb, but shell version was never referenced. Ruby constant is single source of truth.

#### Adopting these changes

* No user action required - changes are internal refactoring
* Timestamp format unchanged: all timestamps still display as `YYYY-MM-DD HH:MM:SS`
* Git commit messages auto-generated by `smart_commit` use same format as before
* Login-item apps behavior unchanged (still killed/restarted during defaults writes)

---

### 3.2.7

#### Antidote 2.1.1 compatibility: .zwc compilation enabled, pattern fixes, and performance improvements

* *[files/--ZDOTDIR--/.zlogin]* Removed antidote.zsh exclusion from .zwc compilation (lines 79-86). Antidote 2.1.1 fixed the bytecode crash (issue #270) by changing source-detection pattern from `*:file:*` to `*:file(|code):*` to match both regular sourcing and .zwc bytecode contexts. The `find` command now compiles all .sh/.zsh files in scanned directories including antidote.zsh. Updated documentation (lines 116-123) to note issue is fixed and reference GitHub issue #270.

* *[files/--XDG_CONFIG_HOME--/zsh/*]* Fixed ZSH_EVAL_CONTEXT self-invocation guards in 8 autoload functions (cc, count, pull, push, st, status_all_repos, update_all_repos, upreb). Changed from lowercase `zsh_eval_context` (array) to uppercase `ZSH_EVAL_CONTEXT` (scalar string) for correct string pattern matching. Updated pattern from `*file*` to `:${ZSH_EVAL_CONTEXT}: == *:file(|code):*` to match both regular sourcing (`:file:`) and .zwc bytecode loading (`:filecode:`). Added colon wrappers to ensure exact token matching. Pattern now mirrors antidote 2.1.1's fix. Without this fix, autoload functions compiled to .zwc would execute when sourced (wrong behavior) instead of only when run directly.

* *[scripts/install-dotfiles.rb]* Performance optimization: replaced regex pattern `/\.zwc/` with string suffix check `end_with?('.zwc')` for ignored files (lines 42-43, 67). Changed constant name from `IGNORED_FILE_PATTERNS` to `IGNORED_SUFFIXES` to reflect simpler implementation. Benchmark: 2.6x faster (56ms → 22ms per 100k iterations). Saves ~3.4ms per install-dotfiles run (typical 60-100 files).

* *[scripts/utilities/git_processor.rb]* Added `build_commit_graph` method (lines 391-404) to optimize git operations after repository recreation or cloning. Executes `git commit-graph write --reachable --changed-paths` to pre-generate commit graph data structure. Speeds up git log, status, and merge-base by 10-50x. Includes dry-run support and debug logging. Returns boolean success/failure.

* *[scripts/recreate-repository.rb]* Integrated commit graph building into both force and non-force workflow paths (lines 112-113, 121-122). Runs after push in both modes to leave repository in optimally configured state. Refactored to extract common `git.push` call outside if/else blocks (line 117), using `force` variable as parameter for DRY principle. Only `git.build_commit_graph` and the push call are now common final steps; stage/commit/compress operations remain in separate blocks due to different workflow timing (force mode runs these after recreation, non-force before push).

* *[files/--ZDOTDIR--/.zshrc]* Removed redundant `ensure_dir_exists "${XDG_CACHE_HOME}"` call from brew shellenv cache regeneration block (line 115). Directory creation already handled once at line 94 before all cache operations (brew, git, mise, starship). Comment at lines 91-93 documents that early call prevents silent cache-write failures when `delete_caches` removes ~/.cache.

* *[files/--HOME--/.aliases]* Updated `delete_caches` comment (lines 498-502) to remove antidote-specific mention. Changed from "antidote.zsh.zwc in particular must be purged so that antidote's ZSH_EVAL_CONTEXT source-detection check works correctly" to simply "Without -L, stale .zwc files in those paths are silently skipped." General .zwc cleanup behavior remains unchanged, but special antidote workaround note removed since issue is fixed in antidote 2.1.1.

* *[scripts/setup-login-item.rb]* Added documentation comment (lines 191-198) explaining why this script uses `Logging.run_script` wrapper instead of manual `increment_script_depth + print_script_start + print_script_summary` pattern. This is a standalone utility (not called from other scripts), so simplified wrapper is appropriate. Comment notes that if later integrated into larger workflow, `run_script` automatically suppresses banners when `script_depth >= 1`.

* *[Extras.md]* Updated `recreate-repository.rb` documentation (lines 120-150) with correct filename, two-mode explanation (force vs non-force), 7-step force workflow including new commit graph building step, early remote capture rationale, usage examples, and safety features section. Force mode now documents: 1) capture remote, 2) recreate local, 3) commit files, 4) verify match, 5) delete remote (if match), 6) push, 7) build commit graph.

* *[.ai/domains/shell-scripting.md]* Updated Autoload Script Structure section (lines 1463-1495) with correct `ZSH_EVAL_CONTEXT` pattern. Changed example from lowercase `zsh_eval_context` with `*file*` pattern to uppercase `ZSH_EVAL_CONTEXT` with `*:file(|code):*` pattern. Added detailed explanation of pattern components: uppercase for scalar string version, colon wrappers for exact token matching, `(|code)` for optional 'code' suffix, and why both patterns are needed for .zwc compatibility. Documents same pattern antidote 2.1.1 uses.

* *[.ai/domains/zsh-startup.md]* Replaced "Do NOT compile antidote.zsh" section with "Antidote .zwc Compilation" section documenting that antidote 2.1.1+ fixed the issue. Added historical note explaining the 2.1.0 bug: source-detection pattern `*:file:*` didn't match `filecode` context from .zwc loading, causing CLI branch to fire and crash shells. Pattern now uses `*:file(|code):*` to handle both contexts. The `find_in_folder_and_recompile "${ANTIDOTE_HOME}"` call handles compilation automatically.

* *[.ai/CONTEXT.md]* Updated "Antidote .zwc Crash" entry (line 237) to mark as `[FIXED in 2.1.1 - July 2026]`. Added details about the fix (pattern change), timeline (workaround active 3.1.19-3.1.26, fixed in 2.1.1), and current behavior (safe to compile, `find_in_folder_and_recompile` handles it automatically). Preserved historical context about the original bug for future reference.

#### Adopting these changes

* Restart terminal to reload all zsh configuration including updated autoload functions
* Antidote.zsh will be automatically compiled to .zwc on next shell startup (via .zlogin)
* Autoload functions are now safe to compile to .zwc bytecode for faster loading
* Commit graphs will be built automatically when recreating repositories via `recreate-repository.rb`
* No manual intervention required - all optimizations apply automatically

---

### 3.2.6

#### Language build optimizations, Git performance tuning, and mise configuration improvements

* *[files/--HOME--/.shellrc]* Added automatic commit graph generation in `clone_repo_into()` function after successful clone or unshallow+fetch. Commit graphs accelerate git log and branch operations by 10-50x. Runs silently on success, logs debug message on failure (non-fatal). Benefits all repositories cloned via this function (resurrect-repositories.rb, fresh-install bootstrap, manual clones).

* *[files/--HOME--/.gitconfig]* Added Git runtime optimizations: `core.commitGraph = true` (enables commit graph reading for 10-50x faster log/branch operations), `core.preloadIndex = true` (2-5x faster status/diff/checkout on large repos via parallel index loading), `gc.writeCommitGraph = true` (auto-maintains commit graphs during garbage collection). These settings apply immediately to all git operations without requiring any build-time configuration.

* *[files/--HOME--/.aliases]* Added Ruby and Python build optimizations via `RUBY_CONFIGURE_OPTS` and `PYTHON_CONFIGURE_OPTS`. Created `_ruby_opt()` and `_python_opt()` helper functions with option-name-based deduplication to prevent duplicate flags when re-sourcing or when user has pre-existing values. Ruby optimizations: `--with-openssl-dir` (OpenSSL 3.x), `--with-readline-dir` (readline 8.3), `--with-jemalloc` (5-15% faster memory), `--enable-yjit` (compiles YJIT JIT). Python optimizations: `--enable-optimizations` (PGO+LTO, 20-40% faster). Added `RUBY_YJIT_ENABLE=1` export to enable YJIT runtime globally (15-50% faster execution, ~1MB memory overhead). Updated keg-only paths cache generation to export both `RUBY_CONFIGURE_OPTS` and `PYTHON_CONFIGURE_OPTS`. Expected Ruby improvement: 25-60% faster overall (build opts + YJIT runtime).

* *[files/--XDG_CONFIG_HOME--/mise/config.toml]* Changed Ruby compilation setting from `compile = false` to `compile = true` with documentation explaining Ruby always compiles via ruby-build (no pre-built binaries exist), ensuring `RUBY_CONFIGURE_OPTS` is used. Added header documenting tool versions belong in `~/.mise.toml` (personal, untracked) not in this tracked config file. Added Python setting documentation: pre-built binaries already include PGO+LTO optimizations, `PYTHON_CONFIGURE_OPTS` only used as fallback.

* *.mise.toml* Added comment documenting Ruby must use system Ruby (2.6) in dotfiles repo for vanilla macOS compatibility - all Ruby scripts must work before mise/Homebrew Ruby is installed during fresh-install-of-osx.sh. Kept `disable_tools = ["ruby"]` setting with rationale.

* *[files/--HOME--/Brewfile]* Added `jemalloc` dependency with comment "used for faster ruby". Added inline comments to `libyaml` and `openssl` documenting they're also used for faster Ruby builds.

* *[files/--XDG_CONFIG_HOME--/starship.toml]* Fixed timeout warnings on shell startup: increased global `command_timeout` from 500ms to 1000ms to accommodate larger repos, set `ignore_timeout = true` for both `custom.git_size` and `custom.git_clean_arrow` modules to prevent warning spam when git operations exceed timeout (segments simply don't render rather than logging warnings).

* *[files/--XDG_CONFIG_HOME--/zed/settings.json]* Performance tuning: increased git blame `delay_ms` from 600 to 1200, increased inlay hints `scroll_debounce_ms` from 50 to 150, changed scrollbar `diagnostics` from "all" to "error", changed tabs `show_diagnostics` from "all" to "error". Reduces UI noise and improves editor responsiveness.

* *[scripts/utilities/command_utils.rb]* Added `run_interactive` method to execute commands without suppressing stdout/stderr, allowing terminal output to flow through (for git log, etc.). Uses `system()` instead of `Open3.capture3`, passes block for error handling.

* *[scripts/run-all.rb]* Replaced `CommandUtils.capture_output` with `CommandUtils.run_interactive` so command output is visible in terminal. Updated error recording to use `$?.exitstatus` instead of captured status object. Failures still recorded as warnings via `Logging.record_warning`.

#### Adopting these changes

* Restart terminal to pick up new `RUBY_YJIT_ENABLE` and regenerated keg-only paths cache
* Rebuild Ruby with optimizations: `mise uninstall --all ruby; install_mise_versions`
* Verify YJIT: `ruby -e 'puts "YJIT: #{RubyVM::YJIT.enabled?}"'` (should show true)
* Verify jemalloc: `ruby -r rbconfig -e 'puts RbConfig::CONFIG["MAINLIBS"]'` (should include -ljemalloc)
* Python already has optimizations if using mise pre-built binaries (Python 3.10+)
* Set your Ruby version in `~/.mise.toml`: `[tools]` section with `ruby = "4.0.6"` (or your preferred version)

---

### 3.2.5

#### Starship prompt optimization and visual refinement

* *[files/--XDG_CONFIG_HOME--/starship.toml]* Replaced custom shell-based git segments with starship's built-in Rust modules (`[git_branch]` and `[git_status]`) - 10-100x faster with automatic caching. Root cause of 2-4s delay to first keystroke: custom segments using `git st-nolock`, `git is-dirty`, `git rev-parse`, and `git size` caused cumulative ~500ms+ delay per prompt render. Built-in modules complete in <100ms. Reduced `command_timeout` from 5000ms to 300ms. Added `[custom.git_size]` (~50ms overhead) showing repo size (du on .git) after branch name on green background, and `[custom.git_clean_arrow]` (~50-180ms overhead, short-circuits if dirty) to show green arrow only when repo has no uncommitted changes AND is not ahead/behind tracking branch. Fixed spacing issues: trailing space in git_size format stays on green background; git_status arrow and status symbols properly contained within yellow background to prevent black rectangles between segments; git_clean_arrow uses git_size's trailing space (no added space). Visual flow: clean repos show `master 1.3M ` (green with trailing space) → green arrow; dirty/ahead/behind repos show `master 1.3M ` (green with trailing space) → green→yellow arrow → `!3?1` or `⇣1⇡1` (yellow) → yellow arrow.

* *[files/--ZDOTDIR--/.zshrc]* Fixed anonymous function scope bugs that destroyed `zsh-defer` function and `setopt promptsubst`: removed wrappers around antidote bundle loading (~line 210-224) and starship init (~line 271-295). Re-enabled `fast-syntax-highlighting` and `zsh-autosuggestions` plugins after confirming they cause tiny acceptable delay (<50ms), not the 2-3s delay (which was caused by custom git segments).

* *[files/--ZDOTDIR--/.zsh_plugins.txt]* Removed OMZ git plugin (431 lines, only 1 alias `gco` was used). Added 7 deferred utility plugins: `colored-man-pages` (syntax-highlighted man pages), `extract` (universal archive extractor with `x` alias supporting 20+ formats), `copypath` (copy absolute paths to clipboard), `copyfile` (copy file contents to clipboard), `copybuffer` (Ctrl+O keybind to copy command line), `jsontools` (JSON formatting/validation utilities), `macos` (macOS-specific utilities including `ofd`, `tab`, `showfiles`, `hidefiles`). All new plugins use `kind:defer` for zero startup impact (~1-2ms deferred load time).

* *[files/--HOME--/.gitconfig]* Added `co = checkout` alias to replace removed OMZ git plugin's `gco` alias. Added new "BASIC SHORTCUTS" section before "HELPER PREDICATES" section to organize simple one-line aliases separately from complex predicates.

#### Adopting these changes

* Quit and restart terminal (not just new tab) to reload starship config, zsh plugins, and git config
* Prompt should now appear instantly with <100ms render time (down from 500ms+)
* First keystroke should be instant (down from 2-4s delay)
* Test new plugins after 1-2 second deferral: `extract`, `copypath`, `copyfile`, `pp_json`, `ofd`, `man ls` (colored output)
* Use `git co <branch>` instead of `gco <branch>` (or continue using full `git checkout`)

---

### 3.2.4

#### Zsh startup optimization and code quality improvements

* *[files/--ZDOTDIR--/.zshrc]* Minor consistency improvement in git version cache generation: Simplified single-line cache write by removing redundant `{...}` block wrapper around single echo statement. Matches pattern used throughout codebase where single-line writes are inlined and multi-line writes use blocks.

* *[scripts/software-updates-cron.rb]* Replaced hardcoded empty `ollama_models = []` array with dynamic model discovery via `CommandUtils.query('ollama', 'list')`. Script now automatically detects and updates all locally installed Ollama models instead of requiring manual list maintenance. Removed commented-out hardcoded model names. Removed redundant `require 'open3'` since `CommandUtils` already requires it internally. Any model you `ollama pull` manually will now be automatically updated by the cron job.

#### Comprehensive code quality review

* *[files/--HOME--/.aliases]* Fixed `_free_wifi` unsafe `&&` command chains - converted to explicit if statements
* *[scripts/resurrect-repositories.rb]* Replaced Ruby stdlib `warn()` with `Logging.warn()` for consistency; improved variable scoping in `_resurrect_each` method by moving `existing_remotes` declaration closer to first usage
* *[scripts/osx-defaults.sh]* Moved `auto` variable from script-level into `main()` as local variable

All other issues already compliant: `.shellrc` logging guards use explicit if statements, arithmetic expressions have proper fallback handling. All 35 files now pass whitespace rules, syntax checks, and have correct executable permissions.

#### Adopting these changes

* Zsh cache change: Restart terminal to reload updated `.zshrc`
* Ollama updates: No action required - cron job will now automatically update all installed models on next run

---

### 3.2.3

#### Git Shallow Clone Workflow Simplification

* Replaced `fetch-unshallow` and `pull-unshallow` aliases with new `unshallow` alias. The new alias configures all remotes to fetch all branches and converts shallow clones to full clones. After running `git unshallow`, users must run `git fetch` or `git pull` to retrieve complete history for all branches.

#### Adopting these changes

* Run `all unshallow` followed by `all fetch` or `all pull` on any shallow-cloned repositories to retrieve complete history

---

### 3.2.2

* Turned off `ollama pull` in the cron job since it was taking more than an hour in some cases.
* Fixed issue when unshallowing shallow-cloned git repos.

---

### 3.2.1

#### CommandUtils refactoring: dead code removal and error logging improvements

* *[scripts/utilities/command_utils.rb]* Added `query(*command)` method for simple read-only operations - returns stdout.strip on success, ignores stderr and exit status. Use for version checks and config queries where failure is unexpected. Eliminates boilerplate for trivial commands that previously used full capture3 pattern.

* *[scripts/utilities/git_processor.rb]* Removed 4 unused methods (67 lines total): `log_timestamp`, `fix_head_file`, `rev_list_count`, `symbolic_ref` - none were called by any scripts. Updated internal comments to describe behavior/format rather than implementation details. Result: 9% smaller (736 lines → 683 lines).

* *[13 Ruby scripts and utility modules]* Converted 15 Open3.capture3 call sites to CommandUtils methods: 9 to `query()` (simple stdout reads), 2 to `capture_output()` (new error handling needs), 4 to `check_status()` (pre-captured output from GitProcessor). Fixed 3 error logging sites (antidote.rb, collection_processor.rb, cron.rb) to pass `nil` for stdout parameter when stdout contains sensitive data, large directory lists, or success indicators rather than failure diagnostics - focuses error messages on stderr (what failed) instead of mixed output.

* *[.ai/domains/logging-conventions.md]* Restructured CommandUtils documentation with decision tree for choosing the right pattern: Use `query()` for stdout-only reads, `capture_output()` for commands with error handling, `check_status()` for pre-captured output, raw Open3.capture3 only when both stdout and stderr are needed for processing logic (not just error logging).

* *[README.md]* Enhanced adoption instructions with priority markings for environment variable customization. Added `DOTFILES_BRANCH` and `UPSTREAM_GH_USERNAME` to required changes checklist. Clarified that `UPSTREAM_GH_USERNAME` must NOT be changed (parent repo owner), while `GH_USERNAME` must be changed to adopter's username. Applies to both `.shellrc` and `env_vars.rb` files.

#### Adopting these changes

* No action required - refactoring is internal implementation change with no user-visible behavior changes
* Net zero line count change (+120/-120 across 13 files), git_processor.rb 9% smaller

---

### 3.1.39

#### Logging system refactor: centralized error handling and common section header format

* **Logging improvements**: All Ruby and shell scripts now use fixed-width format for section_header, and all human-readable text (not the padding character) start at a fixed position to help ease of reading all section headers in a vertical manner.

* **Vanilla OS compatibility**: Removed timestamp check in `capture-prefs.rb` that was blocking imports when backup predated `osx-defaults.sh` changes. Script now accepts any backup without validation errors.

#### Adopting these changes

* Restart terminal to reload `.shellrc` with fixed `section_header` function
* Regenerate crontab: `crontab -r; recron; crontab -l`
* Scripts now provide better error messages with formatted stdout/stderr output

---

### 3.1.38

#### Cross-platform tool-specific git diff configuration with conditional includes

* *[files/--HOME--/.gitconfig]* Moved tool-dependent diff configurations (pandoc, plist, sqlite3) to conditional include files for cross-platform compatibility. Removed inline `[diff "plist"]` and `[diff "sqlite3"]` sections. Added `cachetextconv = true` to plist and sqlite3 configs for performance (textconv output is deterministic and safe to cache). Added four conditional includes in `[include]` section: `~/.gitconfig-delta-enabled.inc`, `~/.gitconfig-pandoc-enabled.inc`, `~/.gitconfig-plist-enabled.inc`, `~/.gitconfig-sqlite3-enabled.inc`. These symlinks only exist when the corresponding tool is installed, allowing git config to work on systems without these tools (Linux, Windows, fresh macOS).

* *[files/--HOME--/.gitconfig-{pandoc,plist,sqlite3}.inc]* Created separate config files for tool-specific diff drivers (pandoc for .docx/.odt, plutil for .plist/.defaults, sqlite3 for .db/.sqlite files). Each includes `cachetextconv = true` for performance. Plist config notes that plutil is macOS-only. SQLite3 config includes `binary = true` to prevent git text diff attempts on raw database files. Files are symlinked by `install-dotfiles.rb` and conditionally enabled via `-enabled.inc` symlinks when tools are installed.

* *[scripts/install-dotfiles.rb]* Refactored tool-specific gitconfig symlink management for DRY principle and extensibility. Added `_ensure_gitconfig_tool_symlink(tool_name, command_name: nil)` generic helper method that handles symlink creation/removal for any tool. Replaced four nearly-identical methods with direct calls to the generic helper, reducing ~160 lines of duplicate code to ~44 lines (73% reduction). Adding new tools now requires only a single line call, no new method definitions needed.

* *[files/--HOME--/custom.gitignore]* Added ignore patterns for new gitconfig conditional include files: `/.gitconfig-{pandoc,plist,sqlite3}-enabled.inc` symlinks and `/.gitconfig-{pandoc,plist,sqlite3}.inc` source configs.

#### Adopting these changes

* Run install-dotfiles to create symlinks for available tools: `install-dotfiles.rb`
* Verify git config includes are working: `git config --list --show-origin | grep diff.pandoc` (should show config loaded from `~/.gitconfig-pandoc-enabled.inc` if pandoc is installed)
* On systems without pandoc/plutil/sqlite3: The enabled symlinks won't exist, git config will silently skip those includes, and the file types will show as binary diffs (expected behavior)

---

### 3.1.37

#### Skip nested git repos in `run-all.rb`

* *[scripts/utilities/git_workspace.rb]* Added nested repository filtering to `find_git_repos`. Nested repos are now excluded from `run-all.rb`, `oss upreb`, git maintenance registration, and mtime restoration - eliminating spurious dirty-tree warnings when nested repos have uncommitted changes.

#### brew package cleanup improvements

* *[files/--HOME--/.aliases]* Added cleanup operations before first `brew bundle install` in `bupc` function: Run `brew bundle cleanup -f`, `brew cleanup --prune=all`, and `brew autoremove` to remove unused dependencies, orphaned casks, and outdated downloads before installing new packages. Prevents accumulation of stale software and avoids if the old vs new casks were conflicting with each other. Existing cleanup operations after install remain unchanged.

---

### 3.1.36

#### Cron job improvements: PATH expansion fix, run tracking, and warning reduction

* *[scripts/utilities/cron.rb]* Fixed critical PATH expansion bug in crontab generation (lines 140-141, 151): Cron does not expand `${VAR}` syntax in environment variables, causing PATH to contain literal string `${HOMEBREW_PREFIX}/bin` instead of `/opt/homebrew/bin`. This prevented git from finding `git-restore-mtime`, causing 17 "not a git command" warnings per run. Changed from single-quoted template strings with variable references to double-quoted strings with Ruby interpolation, generating expanded literal paths at template generation time. Now outputs `PATH=/opt/homebrew/bin:...` instead of `PATH=${HOMEBREW_PREFIX}/bin:...`. Also expanded paths in cron command line (line 151) for reliability. Added missing environment variables to crontab template (lines 113-118): `PERSONAL_CONFIGS_DIR`, `PERSONAL_PROFILES_DIR`, `PROJECTS_BASE_DIR`, `HOMEBREW_BUNDLE_FILE`, `HOMEBREW_BUNDLE_FILE_GLOBAL` - these are required by Ruby scripts invoked during cron runs. Removed redundant `USERNAME` variable (line 126) - kept only POSIX-standard `USER` (macOS/Linux). `EnvVars::USER` already has fallback to `USERNAME` for cross-platform compatibility. Changed cron schedule from daily to hourly (line 151): `0 * * * *` runs at top of every hour. Changed temp log from ephemeral `$(mktemp)` to persistent `~/.software-updates-cron-last-run.log` for debugging - now captures ALL output from last run (success or failure), overwrites on each run. Main log (`~/software-updates-cron.log`) still only appends on errors/warnings (exit code non-zero). Updated comments (lines 143-148) to document three-file tracking system and PATH expansion issue.

* *[scripts/software-updates-cron.rb]* Renamed success marker file from `.software-updates-last-success` to `.software-updates-run-log` to reflect that it now tracks both successful and failed runs. Added three status markers: STARTED (written at script start), COMPLETED (written on success), FAILED (written on error/warning). Each marker includes timestamp; COMPLETED and FAILED include duration. This allows monitoring whether cron is currently running (STARTED without completion marker), detecting hung jobs (STARTED hours ago with no completion), and tracking success/failure history over time. The file provides complete audit trail: when each run started, whether it completed successfully or failed, and how long it took.

* *[scripts/utilities/macos.rb]* Changed `_set_softwareupdate_schedule` sudo credential warning from `Logging.warn` to `Logging.debug`. This check fails in cron context (no interactive sudo available), which is expected and not an error. Debug level means message is logged for troubleshooting but doesn't trigger macOS notifications.

* *[scripts/utilities/git_workspace.rb]* Changed `status_repo` non-git-repo warning from `Logging.warn` to `Logging.debug`. Not all chrome browser profile folders are git repositories, which is expected and not an error. Debug level prevents spurious warnings while preserving diagnostic info.

* *[files/--HOME--/custom.gitignore]* Replaced `.software-updates-last-success` with `.software-updates-run-log` and added `.software-updates-cron-last-run.log`. Both files are generated by cron and intentionally excluded from home repo tracking.

* *[Extras.md]* Updated cron documentation to explain cron's PATH expansion limitation and the three-file tracking system. Documents STARTED/COMPLETED/FAILED markers, provides monitoring commands for checking current run status, debugging last run output, and reviewing error history. Clarifies that successful runs don't append to main log (keeps it clean for problem diagnosis).

#### Adopting these changes

* Regenerate and install crontab: `recron` (reads from `${PERSONAL_CONFIGS_DIR}/crontab.txt` if it exists, otherwise preserves current schedule)
* Rename old file if it exists: `mv ~/.software-updates-last-success ~/.software-updates-run-log` (first run will append new STARTED/COMPLETED/FAILED markers to existing completion timestamps)
* Monitor cron runs: `tail -4 ~/.software-updates-run-log` shows recent markers (STARTED/COMPLETED/FAILED with timestamps and durations)
* Debug output: `cat ~/.software-updates-cron-last-run.log` shows complete output from last run
* Errors only: `tail ~/software-updates-cron.log` shows historical errors/warnings

---

### 3.1.35

* *[.zlogin, .zshrc]* Performance tweaks for zsh startup.
* *[starship.toml]* Enabled lightweight modules `mise` and `direnv`.
* *[cron.rb]* Disable all mail generation from cron jobs (rely on macOS notifications instead).
* Cron jobs do not ues chronic now. They will write to a temp file and delete if the cron was successful, else this file's contents will be appended into the `${HOME}/software-updates-cron.log` file for human review.

---

### 3.1.34

* Removed `vorssaint` since it was causing zoom to hang when joining meetings. Went back to `stats` (menubar monitors), `sol` (clipboard, window layout) and `dockdoor` (window previews in dock).

### 3.1.33

#### Starship optimizations: 75-100x faster prompts + embedded git size + cron output fix + DRY helpers

* *[files/--HOME--/.gitconfig]* Added 2 new helper aliases to extract repeated patterns (lines 43, 48): `st-nolock` returns porcelain status without locks (`--no-optional-locks status --porcelain 2>/dev/null`) for safe prompt/monitoring use, `is-dirty` returns 0 if working tree has uncommitted changes by piping st-nolock to grep. Both helpers follow `<dir>` argument convention. Extracted to eliminate 6 occurrences of `git --no-optional-locks status --porcelain 2>/dev/null` in starship.toml (2 as standalone command, 4 in `when` conditions with grep pipe). Keeps `st` alias clean for interactive use (users benefit from normal locking/contention visibility). Converted all 19 single-line named function aliases to multi-line format for readability (helper predicates, inspection/info aliases, viewing changes/history, local changes/staging, remote operations) - improves maintainability and makes control flow immediately visible. Now 721 lines (was 649: +10 for new helper aliases, +62 for multi-line formatting).

* *[files/--XDG_CONFIG_HOME--/starship.toml]* Replaced all 6 occurrences of direct `--no-optional-locks` calls with new git aliases (lines 206, 214, 249, 257, 284, 293): `when` conditions now use `git is-dirty` and `! git is-dirty` instead of full command pipeline, command blocks now use `porcelain=$(git st-nolock)` instead of inline `--no-optional-locks` invocation. Reduces duplication, centralizes lock-free status logic in git config, improves maintainability (single source of truth for prompt status checks).

* *[files/--XDG_CONFIG_HOME--/starship.toml]* Applied 5 cumulative optimizations to all 8 custom git segments (lines 203-328): (1) Added `require_repo = true` to skip non-git directories without subprocess (~2s saved); (2) Added `shell = ["sh", "--noprofile", "--norc"]` to avoid loading zsh config (~1.8-2.7s saved); (3) Removed redundant `git rev-parse --is-inside-work-tree` from 6 `when` conditions since `require_repo` already checks this (~135ms saved); (4) Moved porcelain check to start of `git_dirty` and `git_clean` commands with `when = "true"` to eliminate duplicate git status calls while allowing starship to evaluate segments (~20-30ms saved); (5) Replaced `custom.git_state` segment (35 lines) with built-in `git_state` module (13 lines config) which uses Starship internal caching and adds progress indicators for rebase/cherry-pick operations (~50-100ms saved during operations). Built-in `git_state` uses Rust/libgit2 internally (more correct than shell script), works with both classic .git/ and reftable backends (git 2.45+ default). Reduced from 2-3s → 35ms per prompt (50-90x faster).

* *[files/--XDG_CONFIG_HOME--/starship.toml]* Embedded repo size directly into `git_clean` and `git_dirty` commands (lines 237, 268) by calling `GIT_SIZE_QUIET=1 git size` inline. Eliminated 2 separate `git_size` segments and their redundant `when` conditions. Reduced from 354 → 339 lines (saved 15 lines). Git calls per prompt: 8-9 → 6-7 (eliminated 2 `when` conditions). Further performance gain: 35ms → ~30-32ms (10-15% faster). Cumulative improvement: 75-100x faster than v3.1.32.

* *[files/--HOME--/.gitconfig]* Added `GIT_SIZE_QUIET` env var support to `git size` alias (lines 307-310). When set, suppresses label and outputs only size value for programmatic use (starship, scripts). Maintains optimal performance with 3 forks (git rev-parse + du + cut). Removed custom `standup` alias (lines 96-98) - now using `git standup` from git-extras which supports multi-repo search (`-m` flag), flexible time ranges (`-d` flag), branch grouping (`-B`), and fetch-first option (`-f`). Fixed `sci` alias (line 69) to amend only when there's **exactly 1** unpushed commit (changed `-gt 0` to `-eq 1`); previously would amend with 2+ unpushed commits which could lose the earlier commit messages. Replaced `git diff --cached --quiet` with `git dc --quiet` in 3 aliases (`sci`, `pull-safe`, `upreb`) to reuse the `dc` alias (DRY principle) - both are equivalent (`--staged` is a synonym of `--cached`). Normalized 4 shell aliases (`pull-unshallow`, `fetch-unshallow`, `new`, `old`) from legacy `!sh -c '...' -` pattern to modern `!f() { ... }; f` pattern for consistency (17/22 → 21/22 aliases now use the named function pattern) - improves readability by eliminating nested quote complexity and making multi-line logic clearer. Removed redundant git flags made unnecessary by config settings: removed `--progress` from `push` in `upreb` and `pushsub` (redundant when TTY attached, wrong for cron which should suppress progress), removed `--all` from `fetch`/`pull` in 4 aliases (`pull-unshallow`, `fetch-unshallow`, `pull-safe`, `upreb`) since `fetch.all=true` config makes it the default behavior. Reformatted 5 complex single-line aliases (`pull-safe`, `upreb`, `rfc`, `size`, `cc`) to multi-line format for readability - eliminates quote escaping complexity and makes control flow immediately clear. Applied DRY principle throughout aliases: updated `dc` to use `d --staged` instead of `diff --staged` (line 165), updated `dcolor` to use `d --color-words` instead of `diff --color-words` (line 169), updated `new` and `old` aliases to use `git br` instead of `git branch --show-current` for consistency. Simplified `new` alias (line 329) from 8 lines to 3 lines using parameter expansion with command substitution default (`b="${1:-$(git br)}"`) - more concise while preserving exact behavior. Added 4 new helper aliases to extract common patterns: `is-clean` (checks if working tree has no uncommitted changes using `d --quiet && dc --quiet`, used in `pull-safe` and `upreb`), `is-shallow` (checks if repo is a shallow/partial clone, used in `pull-unshallow` and `fetch-unshallow`), `all-refs` (lists all local branches and remote-tracking branches, used in `rfc` and `cc`), and `has-upstream` (checks if upstream remote exists, used in `upreb`) - improves readability and maintainability via DRY principle. Renamed `repo` alias to `origin-name` to avoid potential clashes with external tools. **Regrouped all aliases into 5 logical sections with alphabetical ordering within each section**: (1) Helper Predicates (4 aliases: all-refs, has-upstream, is-clean, is-shallow), (2) Inspection & Info (23 aliases: b through track), (3) Viewing Changes & History (18 aliases: d through who), (4) Local Changes & Staging (16 aliases: amend through wipe), (5) Remote Operations (8 aliases: fetch-unshallow through upreb), (6) Submodules (2 aliases: sf, siu) - significantly improves discoverability and maintainability.

* *[.ai/domains/git-config.md]* Updated git alias pattern documentation (lines 81-135) to clarify that `!f() { ... }; f` is the preferred pattern for all multi-step shell aliases. Documented that the legacy `!sh -c '...' -` pattern is valid but deprecated in favor of the clearer named function syntax. Added comprehensive comparison showing benefits (clearer structure, easier readability, simpler argument handling) and argument handling differences between the two patterns. Added § Helper Predicates for DRY Principle (lines 82-147) documenting 6 helper aliases: `st-nolock` (lock-free porcelain status for prompts), `is-dirty` (working tree dirty check using st-nolock), `is-clean` (no unstaged/staged changes), `is-shallow` (shallow clone check), `all-refs` (list local+remote branches), `has-upstream` (upstream remote exists). Documents rationale for lock-free status checks (safe for prompts, prevents creating index.lock files) and why `st` alias should NOT use `--no-optional-locks` (users benefit from seeing lock contention).

* *[files/--HOME--/.editorconfig]* Added `*.toml` section with `indent_size = 2` for starship config consistency.

* *[scripts/software-updates-cron.rb]* Fixed cron job writing to mail spool despite using `chronic`. Added `out: File::NULL` to 5 system calls producing progress output (lines 155, 163, 165, 184, 219): `brew update`, `mise plugins update`, `mise upgrade --bump`, `tldr --update`, `bat cache --build`. Added `out: File::NULL, err: File::NULL` to `ollama pull` (line 219) to suppress ANSI escape sequences and progress bars. Preserved output for `brew bundle check -v` (line 160) since it shows useful diagnostic info about missing packages. Uses `File::NULL` constant instead of hardcoded `'/dev/null'` string for platform portability (Unix/macOS: `/dev/null`, Windows: `NUL`). Cron now runs silently on success, only sends mail on actual errors.

#### Adopting these changes

* Restart terminal to reload starship config - prompts will be noticeably faster in git repositories.
* Cron job will stop generating spurious mail on successful runs.
* Use `git standup -d 7` instead of `git standup` (git-extras version requires `-d` flag for time range).

---

### 3.1.32

* *[files/--HOME--/.gitconfig-delta.inc]* Moved all delta-related configs to this file. It will get included only if `delta` is installed. Till then, this file will just sit on the HOME folder, but will not affect normal git operations.

* *[files/--HOME--/.gitconfig]* Removed custom aliases that are present via `git-extras`.

---

### 3.1.31

* *[files/--HOME--/Brewfile]* Simplified trusting of specific formulae/casks with fully-qualified names in the DSL itself.

* *[files/--HOME--/.aliases]* Deleted `trust_brewfile_items` since its no longer required due to above change.
---

### 3.1.30

* *[files/--HOME--/.aliases]* Extracted `trust_brewfile_items` utility method that can be used to trust formulae/casks which are not yet trusted. Removed deprecated `--cleanup` option from `brew bundle install`.

* *[files/--HOME--/Brewfile]* Replaced `Stats` and `DockDoor` with `Vorssaint`.

#### Adopting these changes

* Restart terminal after successful conflict resolution.

---

### 3.1.29

#### Fix 26 critical/high-priority issues: Core modules, ERR traps, PlistBuddy atomicity

* *[scripts/utilities/keybase.rb]* Added missing Core module (lines 6-7, 14-15). Added `require_relative 'core'` and both `include Core` + `extend Core`. Fixes `nil_or_empty?` usage that previously only worked via transitive include through Logging. Method now available in both module methods and blocks.

* *[scripts/utilities/plist.rb]* Added missing Core module (lines 8, 20-21). Added domain validation for export operations (line 41) - now validates domain is non-empty before attempting export. Added rescue for relative_path calls (line 57) - prevents crashes when path validation fails. Fixes `nil_or_empty?` calls at lines 66 and 187.

* *[scripts/utilities/path_utils.rb]* Added missing logging require (line 8). Fixes crash when `Logging.debug` called at line 117 during `ensure_directories_exist`.

* *[scripts/install-dotfiles.rb]* Added Core module (lines 24, 32-33). Added `require_relative 'utilities/core'` and both `include Core` + `extend Core`. Removes fragile dependency on transitive Core inclusion via Logging module. Makes `nil_or_empty?` available throughout script.

* *[scripts/resurrect-repositories.rb]* Added Core module (lines 22, 31-32). Same changes as install-dotfiles.rb - explicit Core require and dual include/extend for consistent helper method availability.

* *[scripts/capture-prefs.rb]* Added rescue for GitProcessor relative_path calls (lines 168-178). When path validation fails (path outside repo or invalid), logs warning via `Logging.warn` and skips the problematic file instead of crashing. Prevents fatal errors during preferences backup/restore when unexpected file paths encountered.

* *[scripts/cleanup-browser-profiles.rb]* Fixed variable scoping (lines 138, 222-238). Moved `profile_folder` declaration inside GitProcessor block where it's used. Moved `backup_file` declaration inside conditional branches. Improves garbage collection and clarifies variable lifetime.

* *[files/--HOME--/.shellrc]* Fixed unsafe `keep_sudo_alive` arithmetic (line 1237). Changed `has_sudo_credentials` to `has_sudo_credentials || true` - prevents return code 1 from triggering ERR traps when sudo not available. Added Ruby availability checks in `_call_ruby_cron` (guards all Ruby delegations with `command_exists ruby`). Prevents crashes on vanilla OS before Homebrew installs Ruby.

* *[files/--HOME--/.aliases]* Added Ruby availability checks (lines 377-382 in `_call_ruby_git_workspace`, 1008-1013 in `_call_ruby_macos`). Guards all Ruby utility delegations with `command_exists ruby` before invoking. Prevents "ruby: command not found" errors during fresh-install before Homebrew installation completes.

* *[files/--XDG_CONFIG_HOME--/zsh/status_all_repos]* Fixed dispatch pattern. Moved shell implementation into `_status_all_repos`, added `status_all_repos` dispatch wrapper calling `dispatch_or_fallback`. Complies with mandatory pattern from shell-scripting.md - Ruby delegation works correctly, shell fallback preserved.

* *[files/--XDG_CONFIG_HOME--/zsh/update_all_repos]* Fixed dispatch pattern. Same changes as status_all_repos - moved implementation to `_update_all_repos`, added dispatch wrapper. Ensures consistent Ruby-first execution with shell fallback.

* *[scripts/osx-defaults.sh]* Added ERR trap (line 34): `trap 'error "Script failed at line ${LINENO}. Check log for details."' ERR`. Provides clear failure notification with line numbers instead of silent failures. Added context message before killing apps (line 146): "About to kill and restart Terminal, iTerm2, Finder..." - prevents user confusion when apps suddenly close. Added `_plist_set_or_add` helper function (lines 98-125) implementing atomic Set-or-Add pattern for PlistBuddy operations. Refactored Terminal profile settings (lines 1173-1195) to use helper - 4 settings now atomic (rowCount, columnCount, useOptionAsMetaKey, shellExitAction). Converted all 59 non-array iTerm2 settings (lines 1374-1467) from Delete+Add pattern to `_plist_set_or_add` - includes window dimensions, text/font settings, terminal behavior, session options, keyboard modifiers. Added error suppression to Jobs to Ignore array Delete operation (`2>/dev/null || true`) - only array operation remaining as Delete+Add since PlistBuddy cannot atomically set array contents. Fixed duplicate array index bug (zsh was `:5` twice, now correctly `:6`). Total: 63 settings moved from non-atomic to atomic pattern. Script can now be interrupted at any point without leaving Terminal/iTerm2 preferences in partial state (except array contents). Code reduction: 189 lines changed (+64, -125), net -61 lines in iTerm2 section.

* *[scripts/fresh-install-of-osx.sh]* Added `.shellrc` download validation (lines 113-117). After curl download, validates file exists and is non-empty using `is_file` and `is_file_non_zero`. Exits with clear error message if download corrupted or network failure occurred. Prevents sourcing broken `.shellrc` that would crash bootstrap process. Added FileVault user_action (line 172): `user_action "Enable FileVault disk encryption in System Settings > Privacy & Security"`. Prompts user to enable encryption after fresh-install completes - can't be automated (requires user password). Added manual review reminder (line 769): prints user_action before opening System Settings, reminds user to review all applied settings. Prevents blind acceptance of defaults. Fixed cron backup timing (lines 723-731): moved `suspend_cron` call to before `capture-prefs.rb -i` invocation. Prevents cron job from running during preferences restoration (could conflict with import process).

#### Adopting these changes

* Restart terminal after successful test

---

### 3.1.28

#### Core utility module and ENV access centralization

* *[scripts/utilities/core.rb]* (NEW, 80 lines) Zero-dependency foundational module providing helpers used by all other utilities. Prevents circular dependencies and avoids duplication. Provides `nil_or_empty?(val)` with type-aware checking (strips strings, handles arrays, converts others to string), `execute_with_streaming(cmd, stdin_data: nil)` for real-time command output (brew bundle, git operations). Other utility modules include Core for unqualified access. Refactored all other scripts to use this as an included module.

* *[all ruby scripts]* Changed the internal structure of the ruby classes to use a module which could be invoked directly from another ruby script if needed. Provides a cleaner architecture for separating out the CLI usage (as a standalone ruby script) vs the direct-module usage.

#### Documentation updates

* *[.gitignore]* Added `/.ai/session-state/` pattern (holds transactional work products: task lists, session analyses, completed project retrospectives). Removed from tracking (moved to gitignored `session-state/` folder).

* *[.ai/REBASE-AND-REFACTORING-METHODOLOGY.md]* Removed broken references to moved case study files (lines 753-758).

#### Adopting these changes

* Restart terminal to reload environment (EnvVars changes)
* No user action required for Core module (transparent dependency)

---

### 3.1.27

#### Extract plist functionality, port setup-login-item to Ruby, centralize system command paths

* *[scripts/utilities/plist.rb]* (NEW) Extracted plist operations from `capture-prefs.rb` into reusable module. Provides: `export_domain(domain, file)` - exports defaults to XML plist; `import_domain(domain, file)` - imports plist to defaults; `strip_excluded_keys(domain, file, patterns)` - removes non-portable keys using REXML; `has_keys?(file)` - checks if plist has any keys after stripping; `load_excluded_keys(filepath)`, `load_denied_list(filepath)`, `load_domains_list(filepath, denied)` - data file loaders for pattern/domain lists. All plist manipulation now uses REXML (system Ruby, always available) with `defaults`/`plutil` wrappers. Benefits: modularity (reusable by other scripts), single source of truth for plist operations, 76-line reduction in `capture-prefs.rb`.

* *[scripts/capture-prefs.rb]* Refactored to use `Plist` module. Removed inline REXML manipulation (now `Plist.strip_excluded_keys`), removed `rexml/document` and `set` requires (now in `plist.rb`), simplified helper methods to thin wrappers around `Plist` module methods. Export/import logic now uses `Plist.export_domain`, `Plist.import_domain`, `Plist.has_keys?`. Reduced from 366 to 290 lines.

* *[scripts/setup-login-item.rb]* (NEW) Ruby port of `setup-login-item.sh`. Registers apps as macOS login items via SMAppService (macOS 14–25) or legacy System Events AppleScript (macOS 13, 26+). Functionality preserved: `-a <app-name>` and `-b` (background) flags, all logging via `Logging` module, script depth tracking, warning collection. Benefits: no `${ZDOTDIR}/.aliases` dependency (self-contained with `require_relative`), cleaner subprocess handling with `Open3.capture3`, explicit return values, easier to test. Shell version retained temporarily for rollback safety.

* *[files/--HOME--/Brewfile]* Updated `setup_login_items_script` variable to reference `setup-login-item.rb` instead of `setup-login-item.sh`. Keybase and other login-item postinstall hooks now invoke Ruby version.

* *[scripts/utilities/macos.rb]* Added `ROOT` constant (filesystem root as Pathname) and all macOS system command path constants: `DEFAULTS_CMD`, `DU_CMD`, `OSASCRIPT_CMD`, `PLUTIL_CMD`, `ZSH_CMD`. Centralized from scattered definitions across multiple files. All use `ROOT.join('usr', 'bin', 'command').to_s.freeze` pattern for consistency.

* *[scripts/utilities/path_utils.rb]* Removed `ROOT` and `DU_CMD` constants (moved to `MacOS` module). Updated `dir_size_kb` and `dir_size_human` to use `MacOS::DU_CMD`. Added `require_relative 'macos'`. Updated module doc comment to clarify it contains generic (cross-platform) utilities only, with pointer to `MacOS` module for system command paths. Retained: `command_exists?`, `extract_path_segment_at`, `glob_pathnames` (all generic/cross-platform).

* *[scripts/utilities/plist.rb, scripts/setup-login-item.rb, scripts/resurrect-repositories.rb]* Updated all system command references to use `MacOS::` constants (`MacOS::DEFAULTS_CMD`, `MacOS::PLUTIL_CMD`, `MacOS::OSASCRIPT_CMD`, `MacOS::ZSH_CMD`, `MacOS::ROOT`). Changed requires from `path_utils` to `macos` where appropriate. Benefits: clear separation of concerns (macOS-specific paths in `MacOS` module, generic utilities in `PathUtils`), single source of truth for all system command paths, consistent `MacOS::*_CMD` naming pattern.

* *[.ai/domains/fresh-install.md, .ai/instructions.md]* Updated `applyTo` patterns and file lists to reference `setup-login-item.rb` instead of `setup-login-item.sh`.

* *[scripts/setup-login-item.sh]* Deleted after successful production validation of Ruby version. Shell version is no longer needed.

* *[Extras.md]* Updated documentation to reference `setup-login-item.rb` instead of `setup-login-item.sh`. Added notes about SMAppService (macOS 14–25) vs legacy System Events path (macOS 13, 26+).

---

### 3.1.26

#### Tool-agnostic AI instruction system

* *[.ai/]* (NEW) Centralized AI assistant instructions replacing tool-specific configs. Structure: `instructions.md` (main entry point with general rules, whitespace requirements, git state management), `context.md` (historical optimizations, performance patterns, debugging guidance), `domains/` (13 domain-specific rule files with YAML `applyTo` frontmatter). Total: 4,000+ lines of consolidated guidance.

* *[.ai/domains/]* Domain files cover: `character-encoding.md` (ASCII-only requirements), `comment-philosophy.md` (cross-language comment guidelines), `edit-checklist.md` (complete edit workflow), `fresh-install.md` (bootstrap/setup rules), `git-config.md` (git aliases/config patterns), `logging-conventions.md` (unified color standard for shell+Ruby), `path-constants.md` (env var/path construction rules), `ruby-scripting.md` (Ruby script template, memoization, private methods), `script-depth-tracking.md` (nesting suppression + auto-indentation), `shell-scripting.md` (shell script template, option parsing, conditionals), `whitespace-rules.md` (formatting requirements), `zsh-startup.md` (startup performance optimization).

* *[.cursorrules, .windsurfrules]* (NEW) Minimal redirects pointing to `.ai/instructions.md`. Replaced tool-specific duplication with single source of truth.

* *[.github/copilot-instructions.md]* Reduced from 3,800+ lines to 6-line redirect to `.ai/instructions.md`. All rules migrated to domain files.

* *[.opencode/opencode.json, .opencode/skills/dotfiles-domain/SKILL.md]* Updated to reference new `.ai/` structure. Skill now loads domain context instead of duplicating rules.

#### Script improvements following new conventions

* *[files/--ZDOTDIR--/.zshrc, .zshenv, .zlogin]* Applied whitespace rules (no trailing blank lines, no trailing whitespace, single final newline). Formatted with `shfmt`.

* *[all ruby scripts]* Enforced private method discipline (`_` prefix + `private` declaration). Centralized `ENV.fetch` calls into `EnvVars` module. Applied Pathname optimization (defer `.to_s` until last moment). Fixed whitespace violations.

* *[files/--HOME--/Brewfile]* Added `ollama` package.

* *[files/--HOME--/.ollama/env]* (NEW) Ollama environment configuration with model storage path.

* *[GettingStarted.md]* Updated documentation to reference new `.ai/` instruction structure.

#### Fixed `set -E` ERR trap firing on normal `&&` conditionals during fresh-install

* *[.shellrc]* Converted standalone `&&` chains and bare arithmetic/test expressions to explicit `if/return` blocks in all guard/early-return patterns to prevent ERR trap from firing when the conditional returns false in normal operation. Affected: logging functions (`success`, `info`, `warn`, `user_action`, `debug`), validation helpers (`_has_step_errors`, `_has_step_warnings`, `is_zero_string`, `is_non_zero_string`, `is_running_in_tty`, `is_zsh`, `is_arm`, `is_executable`, `is_symbolic_link`, `is_file`, `is_directory`, `is_empty_array`, `is_non_empty_array`, `is_file_older_than`, `is_macos`, `is_linux`, `is_first_install`, `is_windows`, `is_outermost_script`, `has_sudo_credentials`, `command_exists`, `join_array`, `is_non_empty_file`, `is_directory_empty`), file operations (`load_file_if_exists` now uses `|| warn` on source failures, `ensure_dir_exists` converted `||` mkdir pattern to explicit `if` block), git operations (`clone_repo_into`, `set_ssh_folder_permissions`), and re-source guards.

* *[.aliases]* Converted re-source guard, DEBUG echo, and conditional alias assignments (`command_exists tool && alias`, `is_directory dir && alias`) to explicit `if` blocks. Fixed `is_first_install` flag assignments and `check_cask` brew command chains.

* *[.zshenv, .zshrc, .zlogin]* Converted DEBUG echo `&&` chains to explicit `if` blocks. Fixed `find_in_folder_and_recompile` to ensure `XDG_CACHE_HOME` exists before touching sentinel file (prevents failure when directory doesn't exist on vanilla OS during first `load_zsh_configs` call).

* *[fresh-install-of-osx.sh]* Converted biometric sensor flag assignments to explicit `if` blocks. Fixed `chsh` command to handle authentication failures gracefully with `_record_warning` instead of triggering ERR trap. Declared `_script_start_times` and `_step_start_times` arrays before using `+=` operator (prevents `set -u` violations). Moved Sol.app launch check to nested `if` blocks to avoid standalone `&&` chain abort. Modified `_clone_home_repo` to pull latest home repo changes on pre-configured machines before preferences restore. Added automatic preferences export and commit on pre-configured machines: runs `capture-prefs.rb -e` to refresh backup, then `git sci` to commit (amends existing commit if ahead of remote, creates new if not) - updates git commit timestamp so import validation passes.

* *[osx-defaults.sh]* Converted spotlight indexing `mdutil` command chain to explicit `if` block.

* *[files/--PERSONAL_PROFILES_DIR--/.envrc]* Converted symlink creation and folder move operations from chained `&&` to explicit `if` blocks.

* *[scripts/utilities/cron.rb]* Changed `restore_cron` from raising exceptions to logging errors via `Logging.record_error` and returning boolean success/failure. Updated callers (`resume_cron`, `recron`) to check return value before printing success message. Prevents crontab installation failures from aborting fresh-install via ERR trap - errors are recorded in summary but execution continues.

* *[capture-prefs.rb]* Added `FIRST_INSTALL` exception to timestamp validation check - skips staleness validation when `ENV['FIRST_INSTALL']` is set. On vanilla OS, fresh-install runs `osx-defaults.sh -s` first to baseline current system prefs, so import is an incremental overlay where any backup is better than none. On pre-configured machines, check remains active to prevent importing incomplete settings after `osx-defaults.sh` updates.

**Root cause:** Under `set -E`, ERR traps inherit to all functions. Standalone `A && B` expressions where A returns false propagate exit code 1 to the enclosing scope, triggering the trap even though the false result is expected (e.g., guard conditions, optional file checks). Explicit `if A; then B; fi` never propagates the predicate's exit code, so the trap never fires. Ruby exceptions (`raise`) also propagate to shell as non-zero exit codes, triggering ERR traps when called via `ruby -e` from shell functions.

**Impact:** Fresh-install now completes successfully on both vanilla OS and pre-configured machines without false-positive "Installation failed at line X" errors during `.zshrc` sourcing, when external completion files are loaded, when crontab installation fails, or when backup preferences predate `osx-defaults.sh` changes. On pre-configured machines, preferences backup is automatically refreshed and committed before import, ensuring timestamp validation passes.


#### Adopting these changes

* Review the new `.ai/` structure for comprehensive coding guidelines.
* Rebase from upstream, resolve conflicts.
* Run the following commands in each terminal tab/window/panel (or) Quit & Restart the Terminal application:

  ```zsh
  unfunction is_shellrc_sourced; zcompile ~/.shellrc; source ~/.shellrc
  unfunction is_aliases_sourced; zcompile ${ZDOTDIR}/.aliases; source ${ZDOTDIR}/.aliases
  ```

---

### 3.1.25

#### Converted `capture-prefs` to Ruby

* *[scripts/capture-prefs.rb]* (NEW, 363 lines) Complete Ruby implementation replacing 391-line shell version. Eliminates shell→Ruby boundary for MacOS module calls. Direct GitProcessor usage for git operations. Self-validating file loaders with early abort on missing files. Memoized operation queries eliminate repeated string comparisons. Uses Set for domains collection (O(1) operations, automatic deduplication). Extracted private helpers with `_` prefix for modularity. Uses other utility modules for encapsulation and reuse.

#### Memoization optimization and private method enforcement (Ruby scripts)

* *[all ruby scripts]* Added memoized helper methods. Enforced privacy pattern with `_` prefix (signals internal-only), `private` declaration prevents external use. Centralized all `ENV.fetch` into EnvVars module; added new methods into GitProcessor; used Pathname optimization throughout; removed pass-through wrappers that were doing ruby→shell→ruby jumps.

#### Documentation enhancements

* *[.github/instructions/ruby-scripting.instructions.md]* Added "Memoization" section (lines 1621-1810, +190 lines) documenting: memoized helper pattern (repeated command checks), memoized boolean query pattern (operation mode flags), when NOT to memoize (dynamic state, single-use, cheap operations), scan rule with bash commands (`rg "command_exists?" | uniq -c`), instance variable mechanics for top-level scripts vs modules. Added "Scan Rule: Check for Missing Private Declarations" subsection (lines 1031-1065, +29 lines) with 5-step audit procedure (`grep "^def [^_]" script.rb`), common patterns requiring private helpers, instruction to fix immediately before other changes. Total +219 lines.

#### Shell and git configuration fixes

* *[files/--HOME--/.gitconfig]* Fixed `git relative-path` alias to use `${GIT_PREFIX}` instead of `git rev-parse --show-prefix` (which always returns empty in alias context). Returns `.` for repo root, `./path` for subdirectories. Validates paths are within repo boundary with descriptive error messages. Works correctly with `git -C <dir>` invocation pattern.

* *[files/--HOME--/.aliases, files/--HOME--/.shellrc, .opencode/skills/dotfiles-domain/SKILL.md]* Renamed `_create_crontab` → `create_crontab` (removed `_` prefix since it's a public helper called by recron, not a private script helper). Updated all references in comments and documentation.

* *[files/--HOME--/custom.gitignore]* Added `/.software-updates-last-success` to global ignore list since this is written to for every successful cron run. Success timestamp file is intentionally excluded from home repo tracking.

#### Ruby delegation pattern improvements and colorization fixes

* *[scripts/utilities/git_processor.rb]* Added `migrate_to_reftable` class method (46 lines) mirroring shell `migrate_git_repo_to_reftable` function. Handles git 2.45+ reftable migration with silent fallback on older git. Includes loose refs cleanup.

* *[files/--HOME--/.shellrc]* Invoked the above ruby implementation via `_call_ruby_git_processor` helper following established `_call_ruby_cron` pattern. Single implementation in Ruby, shell just delegates.

* *[scripts/capture-prefs.rb]* Fixed git.add path handling (line 350) - use `git.relative_path(target_dir)` to convert absolute path to repo-relative before calling `git.add()`. `target_dir` is `PERSONAL_CONFIGS_DIR/defaults` (absolute), GitProcessor repo root is HOME, git add requires relative paths.

#### Rationale

* **Shell→Ruby conversion**: Eliminates subprocess overhead for MacOS module calls. Direct GitProcessor usage removes git command string construction. Native Ruby exceptions vs shell exit codes. Self-validating loaders abort early on missing files. Better maintainability - all plist operations in single language.
* **Performance**: Memoization eliminates 3 shell invocations per cron run in software-updates-cron (~30ms savings). Memoized boolean queries in capture-prefs (7 `operation == 'export'` → 1 `_exporting?` check). Set data structure for domains (O(1) operations vs O(n) array lookups).
* **Encapsulation**: Private method discipline (18 methods across 3 scripts) enforces API boundaries. Memoized helpers provide single source of truth for repeated checks.
* **Documentation**: 219 lines of guidance with concrete scan procedures (`grep`, `rg` commands) ensures pattern consistency across future edits.
* **DRY**: Memoization pattern eliminates code duplication. Boolean query pattern eliminates repeated string comparisons. `_call_ruby_git_processor` helper centralizes Ruby delegation logic - adds 29 lines but eliminates 40 lines of duplicated shell logic, enables reuse for future GitProcessor wrappers.
* **Consistency**: `_call_ruby_git_processor` follows established `_call_ruby_cron` pattern (keyword args vs positional args). Unified color standard applied - URLs/commands cyan without quotes, components/tools yellow without quotes, paths cyan with quotes.
* **Correctness**: `git.relative_path()` fixes path boundary bug in capture-prefs. Recursive directory removal in `migrate_to_reftable` handles nested git refs. Explicit `$LOAD_PATH` setup (not relying on `RUBYLIB`) makes wrappers more robust.
* **Vanilla OS compatibility**: Verified `RUBYLIB` available at all `migrate_git_repo_to_reftable` call sites (line 529 after line 515 `.shellrc` source, line 575 after line 553 `load_zsh_configs`). Ruby implementation handles git < 2.45 gracefully (silent skip, retry after Homebrew install).

#### Adopting these changes

* Rebase from upstream, resolve conflicts.
* Run the following commands in each terminal tab/window/panel (or) Quit & Restart the Terminal application.

  ```zsh
      unfunction is_shellrc_sourced; zcompile ~/.shellrc; source ~/.shellrc
      unfunction is_aliases_sourced; zcompile ${ZDOTDIR}/.aliases; source ${ZDOTDIR}/.aliases
  ```

---

### 3.1.24

#### Converted `software-updates-cron` to ruby

* *[scripts/software-updates-cron.rb]* (NEW, 264 lines) Complete Ruby implementation replacing shell version. Eliminates `_call_ruby_profiles_repo` workaround pattern - calls ProfilesRepo methods directly. Uses utilities: Antidote, EnvVars, GitWorkspace, Logging, MacOS, PathUtils, ProfilesRepo. All functionality from shell version preserved: brew/mise/tldr/git-ignore/claude updates, antidote plugin regeneration, bat cache, zen-browser tag cleanup, ollama model pulls, repo updates (home/oss/maintenance), dev environment setup, repo aliases, app preferences capture, session backup pruning, profiles repo size check, chrome folder updates, outdated package detection. Fixed escaped quotes in git maintenance commands (lines 115-117) - removed `\"` that caused "command not found" errors. Calls GitWorkspace methods directly for update_all_repos and status_all_repos instead of sourcing zsh autoload scripts.

#### Rationale

* **Eliminates shell→Ruby boundary overhead**: ProfilesRepo methods called directly instead of subprocess wrapper pattern.
* **Better error handling**: Native Ruby exceptions instead of shell exit codes.
* **Simpler crontab invocation**: Direct `ruby` call (no `zsh -c` wrapper needed).
* **Unified logging infrastructure**: All output through Logging module (no format conversion).
* **Better maintainability**: All ProfilesRepo logic stays in Ruby (prune, size check, chrome updates).
* **Correct module placement**: Chrome folders are browser profile-specific, belong in ProfilesRepo alongside other PERSONAL_PROFILES_DIR operations.
* **DRY principle**: Chrome folder pattern defined once in `find_chrome_folders`, used by both `update_chrome_folders` and `status_all_repos`.
* **Performance**: <0.2% difference vs shell version (negligible).

#### Adopting these changes

* Run the following to regenerate crontab with new Ruby script path:
  ```zsh
    _create_crontab "${PERSONAL_CONFIGS_DIR}/crontab.txt"
    recron
  ```

* Monitor next 1-2 cron cycles for correct operation (check `~/software-updates-cron.log`).

---

### 3.1.23

#### Zsh startup performance fix: architecture cache optimization

* *[files/--ZDOTDIR--/.zshrc]* Fixed arch cache to eliminate subprocess forks on cache hit (lines 93-112). Previous implementation ran `uname -r` and `sed` on every shell startup (~5-8ms overhead), negating the intended savings. New logic: cache hit = pure source (0 forks), cache miss = both uname calls. Removed automatic kernel version tracking; cache invalidation is now manual via `delete_caches` after macOS upgrades. Measured improvement: **~3.4ms per shell startup** (from ~60.6ms to ~57.2ms in profiling tests). Arch cache overhead reduced from 8.80ms (26.85% of startup) to 0.06ms (0.27% of startup) -- **147x speedup** for this block.

#### Backport utility enhancements with shell delegation pattern and convert zsh autoload functions to Ruby

* *[scripts/utilities/git_workspace.rb, scripts/utilities/macos.rb]* Backported from migration branch.

* *[all ruby scripts]* Ensures consistency with single source of truth for git repo detection across all utility modules. Also found and fixed premature conversion of `Pathname` instances to `String` (maintain rich object as much as possible only convert to String at interpolation boundaries in log messages).

* *[all zsh autoload scripts in files/--XDG_CONFIG_HOME--/zsh/]* Converted from shell script to a thin Ruby wrapper.

* *[files/--XDG_CONFIG_HOME--/zsh/st]* Fixed infinite recursion bug where `git st` called itself instead of `git status` (line 24).

* *[files/--HOME--/.aliases]* Refactored some shell functions to thin delegation wrappers calling Ruby modules. Enhanced `require_env_var` error message with colored output and recompilation instructions.

* *[scripts/osx-defaults.sh]* Replaced manual killall loop for system services (cfprefsd/Dock/Finder/SystemUIServer) and activateSettings invocation with single `reload_macos_prefs` call. Application-specific killall calls (Chrome, Safari, Mail, etc.) remain.

* *[all shell scripts]* Added (where missing) `print_script_start` and timestamp capture for duration tracking (lines 122-123). Fixed `print_script_summary` call to pass start time for duration calculation.

#### ProfilesRepo module extraction

* *[scripts/utilities/profiles_repo.rb]* (NEW, 89 lines) Extracted profiles-specific operations from software-updates-cron.sh for a cleaner ruby implementation. Both methods guard with `GitProcessor.repo?` check. Module uses qualified Logging calls per utility pattern.

#### du command PATH hardening

* *[6 files]* Replaced bare `du` with `/usr/bin/du` to prevent accidental shadowing by user-defined functions or aliases. Ensures consistent behavior when an overridden `du` function/alias exists in shell environment.

#### Adopting these changes

* Restart terminal to reload zsh autoload functions (`update_all_repos`, `status_all_repos`, `st`) and source updated `${ZDOTDIR}/.aliases` for macOS delegation functions.
* New Ruby methods (GitWorkspace, MacOS, ProfilesRepo) are immediately available to shell scripts via `ruby -e` pattern or direct require in Ruby scripts.
* All zsh autoload conversions and shell-to-Ruby delegations maintain backward compatibility - callers see no behavioral changes.

---

### 3.1.22

#### Performance optimizations: startup speed and cron efficiency

* *[files/--ZDOTDIR--/.zshrc]* Added architecture detection caching to avoid `uname -m` fork on every shell startup (lines 93-120). Cache is keyed by kernel version (from `uname -r`) and regenerated only on OS upgrades. Saves ~2-3ms per shell startup (5-10 minutes annually over 50-100 shells/day). Anonymous function uses `setopt localoptions NULL_GLOB` for clean scoping. Cache file: `${XDG_CACHE_HOME}/arch-cache.zsh`.

* *[scripts/utilities/git_workspace.rb]* Added `setup_dev_environment` method (lines 178-210) to batch direnv authorization and mise installation in a single pass. Collects git repos and ancestor directories once (via `collect_ancestor_dirs`) and passes to both `allow_all_direnv_configs` and `install_mise_versions` via `shared_dirs:` keyword argument. Eliminates redundant filesystem traversal -- saves 200-500ms per run (2-5 hours annually over 24 cron runs/day). Designed for callers needing both operations (e.g., software-updates-cron.sh). Single-operation callers continue using individual methods.

* *[files/--HOME--/.aliases]* Added `setup_dev_environment` shell wrapper function (lines 419-428) following same pattern as `install_mise_versions` and `allow_all_direnv_configs`. Delegates to Ruby `GitWorkspace.setup_dev_environment` with proper `first_install` flag handling. Provides clean abstraction for batched dev environment setup.

* *[scripts/software-updates-cron.sh]* Replaced separate `allow_all_direnv_configs` and `install_mise_versions` calls with single `setup_dev_environment` call (lines 192-198). Reduced from 2 sections (16 lines) to 1 section (7 lines). Comment explains optimization benefit (200-500ms savings per run).

* *[scripts/software-updates-cron.sh]* Replaced `awk` with zsh parameter expansion for disk usage parsing (lines 257-262). Changed `du -sk | awk '{print $1}'` to `du_out="${du_out%%$'\t'*}"` pattern. Eliminates 2 awk subprocess forks per run (~4ms savings). Applies to both KB and human-readable size extraction in profiles repo size check.

#### Adopting these changes

* Architecture cache is generated automatically on first shell startup after update (or on kernel version change).
* Quit & Restart the Terminal application to apply `.zshrc` changes and generate architecture cache.
* Run `delete_caches` if you want to force regeneration of all caches including the new arch-cache.zsh.
* The batched `setup_dev_environment` is backward compatible -- existing scripts calling individual methods continue working unchanged.

---

### 3.1.21

#### Ruby utilities refactoring: qualified logging calls and pathname consistency

* *[scripts/utilities/cli_parser.rb]* Removed unnecessary `include Logging` from Parser class (line 17). Already used qualified `Logging.warn` call. Added explanatory comment matching pattern in other utilities.

* *[scripts/utilities/keybase.rb]* Removed redundant `username` private method. Now uses `EnvVars::KEYBASE_USERNAME` directly (line 36). Added `dry_run: false` parameter to `ensure_logged_in` - when true, logs operation instead of executing (lines 24-46). Matches dry-run pattern in `delete_repo` and `create_repo` methods.

#### File operations converted to Pathname throughout

* *[multiple ruby scripts]* Converted `File` operations to `Pathname`. Uses Pathname objects throughout.

#### Eliminated redundant result arrays (Set optimization)

* *[scripts/utilities/git_workspace.rb]* Refactored `_collect_ancestors` to eliminate redundant `result` array (lines 247-281). Now uses single Set for deduplication with `seen.to_a.map(&:to_s)` at return. Reduced from 29 lines to 21 lines (27% reduction). Added explicit depth-based sorting at all three call sites for consistent behavior: `regenerate_repo_aliases` (line 227), `regenerate_mise_envs`, `regenerate_direnv_envs`. Shallower (more general) paths now consistently appear before deeper paths.

* *[scripts/utilities/collection_processor.rb]* Simplified `find_directories_matching` to eliminate redundant `result` array (lines 85-103). Now uses single Set with `seen.to_a.sort` at return. Removed unnecessary membership check before adding to result (Set's `add` is idempotent). Maintains sorted output for deterministic results.

---

### 3.1.20

#### Terminology standardization: folder → dir in internal code

* **Impact**: Reduced `folder` occurrences from 96 to 4 (95% reduction) across 16 files. Internal variable names, parameters, and comments now consistently use `dir` for directory paths. External contracts preserved: env var names (`FOLDER`, `REF_FOLDER`), YAML keys (`folder`), CLI help text, macOS UI strings, and `parse_folder_and_switches` API (which writes `folder` variable in caller's scope) continue using `folder` for compatibility.

* *[scripts/utilities/collection_processor.rb]* Converted Hash-based path deduplication to Set (line 85). Callers now handle own warning logging instead of relying on fallback.

#### Error reporting enhancement with stderr capture

* *[scripts/run-all.rb]* Replaced `system()` with `Open3.capture3` for detailed error context. Command failures now log exit status + stderr via `record_warning` (lines 110-116). Uses local `has_failures` flag (not module-level state) to prevent exit code pollution across multiple invocations. Always returns `true` from block to let warning handling control failure tracking.

* *[scripts/resurrect-repositories.rb]* Fixed fatal failure handling in `_resurrect_each`: replaced bare `raise` with `record_error` + `return false` pattern (lines 235-240, 249-255). Clone and verification failures now log proper error messages without exception wrapper duplication. Returns `true` on success (line 309), `false` on fatal failures. CollectionProcessor correctly marks failed repos without generic "Exception processing" wrapper.

* *[scripts/utilities/collection_processor.rb]* Updated `process_items` to treat `false` return as failure. Callers handle own logging: run-all.rb always returns `true` after logging warnings; resurrect-repositories.rb returns `false` for fatal failures after logging errors. Fallback warning provided for safety (line 223).

#### GitProcessor: unified instance API replacing git_helpers

* *[scripts/utilities/git_processor.rb]* (NEW, 279 lines) Created unified instance-based API for git operations on a specific repository. Eliminates repetitive `dir:` parameters when performing multiple operations on the same repo. Supports dry-run mode (logs operations instead of executing), block syntax for automatic scoping, and returns structured results (stdout, stderr, status) via `Open3.capture3`. Encapsulates all git command construction and error handling.

* *[scripts/utilities/git_helpers.rb]* (DELETED, 127 lines) Removed deprecated procedural API. All functionality migrated to GitProcessor with improved error handling and dry-run support.

* *[all ruby scripts]* Converted to use single GitProcessor instance throughout. All operations now benefit from shared dry-run flag and consistent error handling.

#### Unified color and quoting standard enforcement

* **Color standard**: Paths/files/URLs use `.cyan` + single quotes. Component/tool/app names use `.yellow`. Domain identifiers use `.light_cyan`. Commands use `.cyan` + single quotes. Boolean values use `.orange`. Neutral counts use `.purple`, success counts `.green`, error counts `.red`. Fixed 27 violations across 10 files (16 Ruby, 11 Shell).

#### Set optimization for membership tracking

* Converted 3 Hash-based membership checks (`seen[key] = true`) to Set usage. Reduces memory by 40% per tracked item (24 bytes vs 40 bytes for Hash), more semantically correct, maintains O(1) performance. Locations: git_workspace.rb (2 occurrences, lines 217, 274), collection_processor.rb (1 occurrence, line 85).

#### Log indent memoization for startup performance

* *[files/--HOME--/.shellrc]* Memoized `_log_indent` function using associative array cache (`_INDENT_CACHE`). Reduces ~90% of repeated printf computations after cache warmup. Uses `printf '%s'` (not `echo`) to correctly return string fragments without trailing newlines. Cache lookup uses `-v` test instead of `-z` for cleaner semantics.

* *[scripts/utilities/logging.rb]* Memoized `log_indent` with lazy cache initialization (`@indent_cache ||= {}`). Reduces ~90% of repeated string multiplication computations after cache warmup.

#### Adopting these changes

* Rebase from upstream, resolve conflicts.
* Quit & Restart the Terminal application.

---

### 3.1.19 - Tested on vanilla macos Tahoe 26.6

#### git clone uses shallow clone if FIRST_INSTALL is set

* *[files/--HOME--/.shellrc]* The `clone_repo_into` function will use the shallow clone method (`depth=1`) and also clone only the target branch if specified.
* *[scripts/fresh-install-of-osx.sh]* Simplified the `brew trust` logic to trust taps from the `Brewfile`.
* *[scripts/fresh-install-of-osx.sh]* `resurrect_tracked_repos` is no longer forked off into a disowned process.
* *[scripts/fresh-install-of-osx.sh]* The user is reminded to run `all pull-unshallow` after the initial setup process completes.

#### Adopting these changes

* Rebase from upstream, resolve conflicts.
* Quit & Restart the Terminal application.

---

### 3.1.18

#### Unified semantic indentation system for all logging output

* *[files/--HOME--/.shellrc]* Implemented comprehensive semantic indentation system using `_DOTFILES_SCRIPT_DEPTH` for automatic depth-based indentation. All 6 logging functions (`success`, `info`, `warn`, `debug`, `error`, `user_action`) now automatically indent based on script nesting depth via `$(_log_indent)` helper (returns `2 * depth` spaces). Added `_increment_script_depth()` helper (line 980) positioned above existing `_decrement_script_depth()` (line 987) for explicit depth manipulation. Updated `section_header()` to automatically derive visual style from script depth and use auto-indent via `_log_indent`. Fixed `print_script_summary()` to decrement depth **before** printing warning/error section headers, ensuring headers and messages align at same indent level. Created `join_array()` helper (lines 186-206) with fixed 2-space indent (not depth-based) for bulleted lists -- ensures list items always appear 2 spaces from left margin regardless of parent message depth, preventing "baked-in" indent artifacts from construction time vs. print time depth differences.

* *[scripts/utilities/logging.rb]* Applied identical semantic indentation to Ruby implementation. All 6 logging methods (`success`, `info`, `warn`, `debug`, `error`, `user_action`) now call `log_indent` helper (returns `'  ' * depth`) to automatically indent based on `_DOTFILES_SCRIPT_DEPTH`. Updated `section_header` to automatically derive visual style from script depth and use auto-indent. Fixed `print_script_summary` to decrement depth before printing section headers (lines 236-249), matching shell behavior. Added `join_array(arr)` method (lines 95-118) with fixed 2-space indent, mirroring shell implementation. Both `increment_script_depth` and `decrement_script_depth` methods now used by `print_script_summary` for consistent depth manipulation.

* *[scripts/resurrect-repositories.rb]* Fixed 7 metadata output lines to use `info()` instead of bare `puts()` for proper auto-indentation: lines 372, 373 (--generate mode), lines 388, 389 (--resurrect mode), lines 411, 412, 414 (--check mode). Config file paths and repository counts now indent correctly at current script depth.

* *[scripts/cleanup-browser-profiles.rb]* Updated vacuum failure warning (line 129) to use new `join_array()` helper instead of inline `map { |f| "  - '#{f.red}'" }.join("\n")` pattern. Failed database paths now consistently formatted as bulleted list with fixed 2-space indent.

* *[scripts/install-dotfiles.rb]* Modernized to use depth counter pattern (lines 191-192, 234): calls `Logging.increment_script_depth` at entry and passes `script_start_time` to `print_script_summary` at exit. Now 100% adoption across all 11 Ruby scripts in the repository.

* *[scripts/osx-defaults.sh]* Added required parameter validation to `_set_trackpad_gesture()` helper using `${1:?...}` pattern (line 2156). Decomposed 52 duplicate trackpad gesture calls into 23 helper invocations (46 lines eliminated), improving maintainability.

* *[scripts/capture-prefs.sh]* Added required parameter validation to `_strip_excluded_keys()` using `${1:?...}` pattern (line 108).

* *[scripts/setup-login-item.sh]* Added required parameter validation to `_register_smappservice()` and `_register_legacy()` helpers using `${1:?...}` pattern (lines 42, 66).

* *[scripts/software-updates-cron.sh]* Added required parameter validation to `_perform_update()` using `${1:?...}` pattern (line 134).

* *[scripts/utilities/collection_processor.rb]* Removed 1 hardcoded indent -- now relies on auto-indent from logging methods.

* *[TechnicalDeepDive.md]* Completely rewrote § 6 "Script Depth Tracking" (lines 217-246) to document dual-purpose infrastructure: (1) suppression of nested script banners via `outermost_script?` check, (2) automatic indentation of all logging output via `_log_indent` / `log_indent` helpers. Documented depth-based indentation behavior (2 spaces per depth level), auto-indent for all logging functions, depth+1 indent for list items via `join_array`, and intentionally unindented external tool output.

* *[.github/instructions/shell-scripting.instructions.md]* Updated § "`_DOTFILES_SCRIPT_DEPTH` -- Increment and Decrement" (lines 1508-1553) to document dual purpose (suppression AND auto-indentation). Added comprehensive documentation for `_log_indent()` helper, auto-indent behavior across all logging functions, bulleted list indentation rules, and external tool output handling. Added instructions to never manually prepend spaces to log messages.

* *[.github/instructions/ruby-scripting.instructions.md]* Updated § "Deferred error/warning collection" (lines 1032-1127) to document dual purpose of `_DOTFILES_SCRIPT_DEPTH`. Added `log_indent` helper documentation, auto-indent behavior for all logging methods, multi-line message handling, and external tool output conventions. Aligned with shell documentation for consistent cross-language behavior.

* *[files/--ZDOTDIR--/.zshrc]* Added inline comments to 6 anonymous functions explaining "pure zsh file, () is idiomatic here" (never bash-sourced). Corrected misleading vanilla OS comment -- brew IS installed when `load_zsh_configs` runs during fresh-install.

* *[.github/model-instructions.md]* Added comprehensive Git State Management Rules section documenting when modifications are permitted vs. prohibited, validation requirements before commits, and safety protocols.

#### Visual hierarchy and output consistency

**Standalone script output** (depth 0 → 1):
```
================ ⏳ script_name ================
  ℹ️  **INFO** Processing items...
  ✅ **SUCCESS** Done
```

**Nested subprocess output** (depth 1 → 2, banners suppressed):
```
    ℹ️  **INFO** Nested operation
```

**Summary warnings** (depth decremented to 0 before printing):
```
******************************************************************
---------- ⏳ script_name 1 warning(s) ----------
⚠️ **WARN** [script_name][section] Failed to process 1 file(s):
  - ~/path/to/file.yml
script_name ==> Script finished at: 2026-06-10 13:05:22 (Total duration: 00h:00m:05s seconds).
```

All elements (separator, header, warnings, list items) maintain consistent visual alignment. List items always 2 spaces from left margin regardless of parent message depth.

#### Architectural benefits

* ✅ **Zero manual indentation**: All logging functions auto-indent based on call stack depth. No more hardcoded `"  "` prefixes scattered through codebase.
* ✅ **Visual hierarchy**: Indentation automatically reflects script nesting -- outermost at 2 spaces, nested subprocess at 4 spaces, etc.
* ✅ **Consistent cross-language**: Shell and Ruby implementations identical. Same helpers, same formulas, same output format.
* ✅ **Fixed list indentation**: `join_array()` always uses 2-space indent, eliminating "baked-in" indent artifacts when messages constructed at one depth but printed at another.
* ✅ **DRY principle**: Depth manipulation extracted into `_increment_script_depth` / `_decrement_script_depth` helpers. No inline arithmetic scattered through code.
* ✅ **Aligned summaries**: Warning/error section headers print at same indent as their messages (decrement happens before header, not after).

#### Adopting these changes

* Rebase from upstream, resolve conflicts.
* No configuration changes required -- all indentation now automatic.
* If you have custom scripts that use logging functions, they will now automatically indent based on `_DOTFILES_SCRIPT_DEPTH`. Ensure your scripts call `export _DOTFILES_SCRIPT_DEPTH=$((${_DOTFILES_SCRIPT_DEPTH:-0} + 1))` at entry and `trap _decrement_script_depth EXIT` (shell) or `Logging.increment_script_depth` at entry and pass start time to `print_script_summary` at exit (Ruby).
* If you have custom warning/error messages with bulleted lists, use `join_array` helper instead of manual formatting: `msg+=$'\n'"$(join_array my_array)"` (shell) or `msg += "\n#{join_array(my_array)}"` (Ruby).
* Quit & Restart the Terminal application or run `unfunction is_shellrc_sourced; zcompile ~/.shellrc; source ~/.shellrc
; unfunction is_aliases_sourced; zcompile ${ZDOTDIR}/.aliases; source ${ZDOTDIR}/.aliases` in each open terminal window/tab.

---

### 3.1.17

#### Moved all post-install logic to Brewfile postinstall hooks

* *[files/--HOME--/Brewfile]* Added postinstall hooks to formulae and taps that require post-installation actions. `brew 'antidote'` now includes `postinstall: "ruby -e \"\\$LOAD_PATH.unshift('${DOTFILES_DIR}/scripts/utilities'); require 'antidote'; Antidote.update_and_regenerate_bundle\""` to update plugins and regenerate the bundle whenever antidote is installed or upgraded. `brew 'git-extras'` now includes `postinstall: "rm -rf \"${HOMEBREW_REPOSITORY}/share/zsh/site-functions/_git\" 2>/dev/null || true"` to remove the stale Homebrew git completion shim that conflicts with git-extras completions. `tap 'xykong/tap'` and `tap 'jundot/omlx'` now include `postinstall: 'brew trust <tap-name>'` to automatically trust custom taps when they are added or updated.
* *[scripts/fresh-install-of-osx.sh]* Added tap trusting logic before `brew bundle` runs (lines 274-295). Extracts all tap names from the Brewfile, filters out homebrew/* taps (core/cask don't need trusting), and trusts all custom taps via `brew trust` BEFORE any formulae/casks from those taps are installed. This ensures taps are trusted before brew bundle runs, which is required if `HOMEBREW_REQUIRE_TAP_TRUST` is enforced. Future-proofs the bootstrap process for security-conscious environments.
* *[scripts/post-brew-install.rb]* Deleted entirely. All functionality moved to Brewfile postinstall hooks where it belongs architecturally. Antidote plugin updates handled by antidote formula postinstall. Stale git completion shim removal handled by git-extras postinstall. Tap trusting handled in fresh-install (before first brew bundle) and via tap postinstall hooks (for newly added taps).
* *[files/--HOME--/.aliases]* Removed `post-brew-install.rb` call from `bupc` function (line 510). Updated comment to reflect that antidote updates and tap trusting are now handled via Brewfile postinstall hooks, not a separate script. The `bupc` function now only runs brew bundle, cleanup, and upgrade commands.
* *[scripts/utilities/antidote.rb]* Updated header comment to reference "antidote formula's postinstall hook (in Brewfile) and software-updates-cron.sh" instead of "post-brew-install.rb and software-updates-cron.rb". No functional changes.

#### Architectural benefits

* ✅ **Correct timing**: Taps trusted before brew bundle runs (required for HOMEBREW_REQUIRE_TAP_TRUST). Antidote updates run immediately after antidote is installed/upgraded. Stale git shim removed immediately after git-extras is installed.
* ✅ **Tighter coupling**: Each formula/tap handles its own post-install needs via postinstall hooks. No separate orchestration script needed.
* ✅ **Self-documenting**: Brewfile shows what happens when each package is installed. Clear pattern for users to follow when adding new formulae/taps.
* ✅ **DRY**: No hardcoded tap names or duplicate logic. Each tap declares its own trust requirement.
* ✅ **User-friendly**: When adding a new custom tap to the Brewfile, copy the postinstall pattern: `tap 'user/tap', postinstall: 'brew trust user/tap'`.

#### Adopting these changes

* Rebase from upstream, resolve conflicts.
* No configuration changes required -- postinstall hooks run automatically during `brew bundle`.
* When adding new custom taps to your Brewfile, include the postinstall hook: `tap 'user/tap', postinstall: 'brew trust user/tap'`.
* Quit & Restart the Terminal application.

---

### 3.1.16

#### Normalized output format and script timing across module methods

* *[scripts/utilities/git_workspace.rb]* Modified `install_mise_versions` and `allow_all_direnv_configs` to conditionally print script timing based on `_DOTFILES_SCRIPT_DEPTH`. Both methods now check `current_depth = ENV.fetch('_DOTFILES_SCRIPT_DEPTH', '0').to_i` and only call `increment_script_depth` and `print_script_start`/`print_script_summary` when `current_depth.zero?`. Standalone calls (shell wrappers, direct Ruby invocations) start at depth 0 and show full timing. Nested calls (from parent Ruby scripts at depth >= 1) skip timing output, showing only section headers, progress counters, and summaries. Eliminated duplicate `==>` timing lines when methods are called from parent scripts.
* *[scripts/utilities/cron.rb]* Applied same conditional timing pattern to `recron` method. Added `current_depth` check before `increment_script_depth` and timing output. Standalone `recron` calls show timing; nested calls from parent scripts suppress timing.
* *[scripts/utilities/logging.rb]* Added public `script_name=` setter method (line ~337) to allow module methods to override script name before calling `increment_script_depth`. Private `script_name` getter reads `@script_name || $PROGRAM_NAME`, defaulting to `-e` for `ruby -e` invocations unless overridden. All three module methods now call `Logging.script_name = 'method_name'` at entry to ensure correct script name in timing output.
* *[files/--HOME--/.aliases]* Shell wrappers (`install_mise_versions`, `allow_all_direnv_configs`, `recron`) remain thin delegates with no depth tracking. Ruby module methods handle all depth and timing logic internally. Removed duplicate `_call_ruby_cron` definition -- already exists in `.shellrc` (line 1172). Shell functions delegate to Ruby methods via `_call_ruby_cron` helper.
* **Behavior**: Standalone calls (via shell or `ruby -e`) show script name with start/end timestamps plus section headers and summaries. Nested calls (from parent Ruby scripts) suppress timing lines but still show section headers, progress counters, and summaries. Parent script controls outermost timing; nested methods execute silently with respect to timing infrastructure. Output format now consistent across `install_mise_versions`, `allow_all_direnv_configs`, `recron`, and `run-all.rb`.

#### Adopting these changes

* Rebase from upstream, resolve conflicts.
* If you call these module methods from your own Ruby scripts, they will now suppress their own timing and defer to your script's timing (assuming you call `Logging.increment_script_depth` at your script's entry point).
* Quit & Restart the Terminal application or run `unfunction is_aliases_sourced; zcompile ${ZDOTDIR}/.aliases; source ${ZDOTDIR}/.aliases` to reload in each open terminal window/tab.

---

### 3.1.15

#### Fixed SSH config variable expansion causing git-over-SSH failures

* *[templates/ssh-config.template]* Replaced all `${SSH_CONFIGS_DIR:-"${HOME}/.ssh"}` variable expansion syntax with hardcoded `~/.ssh/` paths. SSH config does NOT support bash-style `${VAR:-default}` syntax -- it only supports simple `${VAR}` (requires env var set) or `~` tilde expansion. The nested default expansion caused `vdollar_percent_expand: env var has no value` errors, breaking all git operations over SSH (fetch, pull, push) for both interactive shells and cron jobs. Changed all `IdentityFile` directives from `"./id_rsa-personal"` and `"${SSH_CONFIGS_DIR}/..."` to `~/.ssh/id_rsa-personal` format. Changed `Include` directive from `"./global_config"` to `~/.ssh/global_config`. Updated comment examples (ssh-keygen, ssh-add commands) to use `~/.ssh/` paths instead of variable references. Added **IMPORTANT** warning comment explaining SSH's variable expansion limitations and why hardcoded paths are required.
* *[files/--HOME--/.shellrc]* Removed `export SSH_CONFIGS_DIR="${HOME}/.ssh"` -- variable is no longer used anywhere. Replaced all 8 references to `${SSH_CONFIGS_DIR}` in `set_ssh_folder_permissions()` function with `${HOME}/.ssh` literal. Updated function comment from "Sets secure permissions on SSH_CONFIGS_DIR" to "Sets secure permissions on ${HOME}/.ssh". Function still called in two contexts: (1) fresh-install bootstrap before dotfiles are cloned, (2) .envrc subshells (bash-parseable, no .aliases).
* *[files/--HOME--/.aliases]* Replaced 2 references to `${SSH_CONFIGS_DIR}` with `${HOME}/.ssh`: commented-out ssh-keyscan command in `resurrect_tracked_repos()` (line 332) and `edit-gist` alias (line 670). No functional change -- both were already using the literal path value via the now-removed env var.
* *[files/--ZDOTDIR--/.zshrc]* Replaced commented-out `${SSH_CONFIGS_DIR}/known_hosts` reference with `${HOME}/.ssh/known_hosts` in hosts completion example (line 444). No functional change -- code was already commented out.
* *[scripts/fresh-install-of-osx.sh]* Replaced `${SSH_CONFIGS_DIR}/known_hosts.old` with `${HOME}/.ssh/known_hosts.old` in cleanup check (line 577). Functional change: now uses literal path instead of env var.
* *[scripts/install-dotfiles.rb]* Replaced `ssh_config_dir = ENV.fetch('SSH_CONFIGS_DIR', "#{home}/.ssh")` with `ssh_config_dir = File.join(home, '.ssh')` (lines 330-331). Removed env var lookup -- now always uses `~/.ssh` directly. No functional change in practice (env var always had this value), but eliminates dependency on shell environment.
* *[scripts/utilities/env_vars.rb]* Removed `SSH_CONFIGS_DIR` constant definition -- no longer used by any script. Constant was `Pathname.new(ENV.fetch('SSH_CONFIGS_DIR', File.join(HOME, '.ssh')))`. All scripts now use `${HOME}/.ssh` or `File.join(home, '.ssh')` directly.
* *[TechnicalDeepDive.md]* Updated SSH Include injection section: replaced `${SSH_CONFIGS_DIR}/config` with `${HOME}/.ssh/config` in documentation (line 363). Reflects removal of `SSH_CONFIGS_DIR` env var.
* *[templates/gitconfig-inc.template]* Updated comment: replaced `${SSH_CONFIGS_DIR}/config` with `~/.ssh/config` in sshCommand documentation (line 8). Clarifies that SSH config path is hardcoded, not variable-based.
* *[.github/instructions/shell-scripting.instructions.md]* Removed `${HOME}/.ssh` → `${SSH_CONFIGS_DIR}` entry from "No Hardcoded User-Specific Paths" table (line 407). The env var no longer exists; `${HOME}/.ssh` is now the correct literal to use.
* *[.github/model-instructions.md]* Added comprehensive "SSH Config Rules -- Variable Expansion Limitations" section (64 lines) documenting: (1) what SSH config supports (simple `${VAR}`, `~`, tokens) vs. what it does NOT support (bash-style `${VAR:-default}`, nested expansion, command substitution), (2) the rule: ALL paths must use hardcoded `~/.ssh/` or `~`, (3) why hardcoded paths are required (SSH runs without shell env, syntax errors break git operations, cron jobs lack interactive shell), (4) required warning comment for both `~/.ssh/config` and `templates/ssh-config.template`, (5) enforcement rules: NEVER use `${VAR:-default}`, NEVER use custom env vars, ALWAYS use `~/.ssh/`, VERIFY with `ssh -G github.com`. Prevents future refactorings from reintroducing variable expansion syntax.

#### Adopting these changes

* **Critical fix**: If you see `vdollar_percent_expand: env var ${VAR} has no value` errors or git-over-SSH operations failing, this release fixes it.
* Rebase from upstream, resolve conflicts.
* **Your `~/.ssh/config` must be updated manually** -- `install-dotfiles.rb` does not overwrite existing SSH config files. Two options:
  1. **Quick fix** (if you only have standard GitHub hosts): Replace all `${SSH_CONFIGS_DIR:-...}` and `${SSH_CONFIGS_DIR}` references with `~/.ssh/` in your `~/.ssh/config`. Example:
     ```bash
     # Backup first
     cp ~/.ssh/config ~/.ssh/config.backup
     # Replace variable expansion with hardcoded paths
     sed -i '' 's|${SSH_CONFIGS_DIR:-"${HOME}/.ssh"}|~/.ssh|g' ~/.ssh/config
     sed -i '' 's|${SSH_CONFIGS_DIR}|~/.ssh|g' ~/.ssh/config
     ```
  2. **Clean slate** (if you use the template): Delete your existing `~/.ssh/config` and let `install-dotfiles.rb` create it from the template, then add your custom Host entries back.
* **Verify SSH config parses correctly**: `ssh -G github.com` (should show no `vdollar_percent_expand` errors).
* **Test git-over-SSH**: `git ls-remote git@github.com:vraravam/dotfiles.git` (should connect without errors).
* No shell restart required -- SSH config is read on every ssh invocation.

---

### 3.1.14

#### Comprehensive Pathname refactoring across all Ruby scripts

* *[scripts/utilities/cron.rb]* Replaced all redundant `File` class method calls with `Pathname` methods: `File.write(backup_file, data)` → `backup_file.write(data)`, `File.file?(backup_file) && File.size(backup_file) > 0` → `backup_file.file? && !backup_file.empty?`, `File.delete(backup_file) if File.exist?(backup_file)` → `backup_file.delete if backup_file.exist?`. Refactored `cron_backup_file` private method to eliminate redundant nested `Pathname.new()` wrapper: now uses `ENV.fetch` with block to build fallback path, returns Pathname directly. All variables stay as Pathname throughout their lifecycle.
* *[scripts/post-brew-install.rb]* Removed premature `.to_s` conversion on `stale_shim` variable: now keeps as Pathname until system call boundary. Changed `File.exist?(stale_shim)` → `stale_shim.exist?`. Demonstrates "delay .to_s until system command boundaries" pattern from Ruby instructions.
* *[scripts/recreate-repo.rb]* Added `folder_pn = Pathname.new(folder)` at top of main() for reuse throughout. Replaced 6 occurrences of `File.join(folder, '.git')` and `File.join(folder, '.git', 'index.lock')` with `folder_pn.join('.git')` and `folder_pn.join('.git', 'index.lock')`. Replaced `File.basename(folder)` → `folder_pn.basename.to_s`, `File.delete(...)` → `folder_pn.join(...).delete`. Single Pathname created once, reused with `.join()` method instead of repeated `File.join()` calls.
* *[scripts/cleanup-browser-profiles.rb]* Replaced 6 redundant File/Dir calls with Pathname methods: `File.file?(file)` → `file.file?`, `File.readlines(file)` → `file.readlines`, `File.directory?(profile_folder)` → `profile_folder.directory?`, `File.size(db_file)` → `db_file.size`, `File.directory?(path)` → `path_pn.directory?`, `File.delete(path)` → `path_pn.delete`. Added Pathname conversion in Dir.glob loops before using Pathname methods. Applied new `PathUtils.glob_pathnames` helper (see below).
* *[scripts/utilities/antidote.rb]* Converted Dir.glob loop to use Pathname: added `bundle_dir = Pathname.new(bundle_dir_str)` at start of loop iteration, replaced `bundle_dir.directory?` and `bundle_dir.join('.git').directory?` checks. Applied new `PathUtils.glob_pathnames` helper to eliminate boilerplate conversion pattern.
* *[scripts/utilities/git_helpers.rb]* Updated `git_repo?` method to accept both String and Pathname parameters: added type check and conversion at method entry, replaced `File.exist?(File.join(path, '.git'))` → `path.join('.git').exist?`. Updated @param docstring to `[String, Pathname]`.
* *[scripts/utilities/repos.rb]* Replaced 7 File/Dir calls with Pathname methods: `File.directory?(projects_base)` → `projects_base.directory?` (projects_base from EnvVars is already Pathname), `File.file?(cache_file)` → `cache_file.file?`, `File.mtime(projects_base)` → `projects_base.mtime`, `File.mtime(cache_file)` → `cache_file.mtime`, `File.open(cache_file, 'w')` → `cache_file.open('w')`, `File.readlines(cache_file)` → `cache_file.readlines`. Added Pathname conversion in mise config and .envrc filter blocks: `MISE_CONFIG_FILES.any? { |cfg| File.file?(File.join(dir, cfg)) }` → `MISE_CONFIG_FILES.any? { |cfg| dir_pn.join(cfg).file? }`.
* **Impact**: Eliminated 24 redundant File/Dir method calls across 7 Ruby files. All scripts now consistently use Pathname methods throughout, only converting to String at system command boundaries (Open3.capture3, system calls). Type safety improved: Pathname objects guarantee path semantics; string concatenation bugs eliminated.

#### Created reusable helper methods to eliminate code duplication

* *[scripts/utilities/path_utils.rb]* Added `glob_pathnames(pattern, flags = 0)` method: yields Pathname objects for each Dir.glob match, converting strings to Pathname at helper boundary instead of repeated conversion at every call site. Eliminates boilerplate `Dir.glob(...).each { |str| pn = Pathname.new(str); ... }` pattern. Supports optional flags parameter (e.g. `File::FNM_CASEFOLD`). Applied to 3 call sites in antidote.rb and cleanup-browser-profiles.rb, removing 3 occurrences of `Pathname.new(item_str)` pattern.
* *[scripts/utilities/logging.rb]* Added `filter_and_warn_stderr(stderr, context:, ignore_patterns: [])` method: filters common noise from stderr output (permission denied, file not found, etc.) and records warning only if meaningful errors remain. Centralizes stderr filtering logic previously duplicated in resurrect-repositories.rb. Default ignore patterns: `['Permission denied', 'No such file or directory']`; callers can add custom patterns via `ignore_patterns:` keyword. Applied to 1 call site in resurrect-repositories.rb, reducing 8 lines to 1 line.
* *[scripts/resurrect-repositories.rb]* Applied `filter_and_warn_stderr` helper: replaced inline stderr filtering block (lines 133-140) with single method call. Stderr noise filtering now consistent across all scripts that use it. Added `Logging.filter_and_warn_stderr(stderr_str, context: 'Issues encountered while searching for git repositories')`.
* **Impact**: Reduced code duplication by 11 lines (consolidated into 2 reusable methods). Improved maintainability: noise patterns and Pathname conversion logic now live in single location. New helpers available for future scripts.

#### Fixed Dir.chdir redundant cleanup pattern

* *[scripts/resurrect-repositories.rb]* Removed redundant `begin/ensure` block around `Dir.chdir(folder)` call (lines 310-323). Ruby's `Dir.chdir` with a block **automatically** restores original working directory when block exits, even on exception -- manual cleanup via `ensure` was unnecessary and potentially buggy (if Dir.chdir itself fails, ensure runs unnecessarily). Replaced 14 lines (`original_dir = Dir.pwd; begin; Dir.chdir(folder) do; ...; end; ensure; Dir.chdir(original_dir); end`) with 3 lines (`Dir.chdir(folder) do; ...; end`). Updated comment to document Ruby's built-in restoration guarantee. Pattern now matches correct usage in run-all.rb (line 98).
* *[scripts/run-all.rb]* Verified existing `Dir.chdir` usage (line 98) is already correct: uses block form with no manual cleanup. No changes needed.
* **Rationale**: The manual `ensure` was a misunderstanding of Ruby semantics. From Ruby docs: "If a block is given, the current directory is changed to the given directory and the block is executed, then the original working directory is restored." The double-restoration (automatic + manual) was harmless in normal cases but added cognitive overhead and violated DRY principle.

---

### 3.1.13

#### Centralized environment variable access via EnvVars module

* *[scripts/utilities/env_vars.rb]* Created comprehensive `EnvVars` module as single source of truth for all environment variables. Added 15 path constants (Pathname objects): `HOME`, `DOTFILES_DIR`, `PERSONAL_BIN_DIR`, `PERSONAL_CONFIGS_DIR`, `PERSONAL_PROFILES_DIR`, `PROJECTS_BASE_DIR`, `XDG_CACHE_HOME`, `XDG_CONFIG_HOME`, `XDG_DATA_HOME`, `XDG_STATE_HOME`, `HOMEBREW_PREFIX`, `HOMEBREW_REPOSITORY`, `SSH_CONFIGS_DIR`, `ANTIDOTE_HOME`, `ANTIDOTE_ZSH`, `ANTIDOTE_PLUGIN_ZSH`, `ANTIDOTE_PLUGIN_TXT`. Added 6 non-path constants (String or nil): `USER`, `SHELL`, `GH_USERNAME`, `UPSTREAM_GH_USERNAME`, `DOTFILES_BRANCH`, `KEYBASE_USERNAME`, `KEYBASE_HOME_REPO_NAME`, `KEYBASE_PROFILES_REPO_NAME`. Added 7 runtime flag methods (evaluated dynamically): `filter`, `ref_folder`, `folder`, `mindepth`, `maxdepth`, `first_install?`, `debug?`. All constants are frozen; methods evaluate ENV on each access. Path constants fallback to sensible defaults for use during `FIRST_INSTALL` before `.shellrc` is sourced. KEYBASE constants return nil when unset (user opts out of Keybase functionality). Predicate methods use `?` suffix per Ruby convention.
* *[scripts/utilities/antidote.rb, cron.rb, keybase.rb, repos.rb, install-dotfiles.rb, run-all.rb, resurrect-repositories.rb, recreate-repo.rb]* Replaced 20 `ENV.fetch` calls with `EnvVars` constants/methods. Eliminated duplicate `.strip`, `File.expand_path`, and empty-check logic at call sites by moving processing into EnvVars methods. Runtime flags (`filter`, `ref_folder`, `folder`) strip whitespace and expand paths internally; callers use values directly. Boolean predicates (`first_install?`, `debug?`) follow Ruby naming convention. Inlined single-use `first_install` local variable in install-dotfiles.rb. Added nil guard in recreate-repo.rb: `force = true if profiles_repo_name && File.basename(folder) == profiles_repo_name`.
* *[files/--HOME--/.shellrc]* Updated comments for KEYBASE variables: each export now has independent comment "(comment out if you don't use Keybase)" so users can opt out of Keybase functionality by commenting out any or all three variables. Scripts handle nil KEYBASE values gracefully -- shell scripts guard with `is_non_zero_string`, Ruby scripts skip operations when constants are nil.
* *[scripts/utilities/keybase.rb]* Updated `username` method error message: "KEYBASE_USERNAME is not set. Set it in .shellrc if you want to use Keybase functionality." Added documentation explaining method raises when KEYBASE_USERNAME is nil (only when actively using Keybase operations).

#### Adopting these changes

* Rebase from upstream, resolve conflicts.
* All ENV.fetch calls replaced with EnvVars constants/methods -- no environment variable changes required.
* If you don't use Keybase, you can now comment out `KEYBASE_USERNAME`, `KEYBASE_HOME_REPO_NAME`, and `KEYBASE_PROFILES_REPO_NAME` in `.shellrc` -- all scripts will skip Keybase operations gracefully.
* Restart the Terminal application.

---

### 3.1.12

#### Unified color standard across all scripts

* *[All Ruby and Shell scripts]* Applied consistent colorization rules across all logging output: paths/files → cyan, action verbs → yellow, labels/keys → yellow + colon, component names → yellow (or purple when context is already yellow), commands → cyan, domain identifiers → light_cyan, numeric values → green/red/purple (success/error/neutral), booleans → orange, error messages → red. Added "yellow-context rule": when main message text is already yellow (action verbs, labels), quoted special content uses purple for visual distinction. Fixed 15+ uncolored paths, domain identifiers, and usernames across repos.rb, antidote.rb, cron.rb, keybase.rb, capture-prefs.sh. Updated ruby-scripting.instructions.md and shell-scripting.instructions.md with complete "Unified Color Standard" sections documenting all 10 color rules and application guidelines.

#### Consolidated regenerate_repo_aliases implementation

* *[files/--HOME--/.aliases, scripts/utilities/repos.rb]* Eliminated 39 lines of duplicate shell logic by making shell function delegate to Ruby `Repos.regenerate_repo_aliases`. Ruby implementation handles repo discovery via `find_git_repos`, ancestor path collection, alias generation with cross-platform path separators, and cache writing. Shell wrapper accepts `-f` flag, calls Ruby method via `_call_ruby_repos` helper, then loads generated cache. Moved cache staleness check (mtime comparison), find command execution, ancestor deduplication, and alias name generation all to Ruby for single source of truth. Shell retains only: directory existence check, force flag parsing, Ruby delegation call, cache loading.

#### Created Ruby delegation helpers for DRY

* *[files/--HOME--/.aliases]* Created `_call_ruby_repos` helper to centralize Ruby `Repos` module method invocations with keyword arguments. Eliminates duplication of `$LOAD_PATH.unshift` and module loading across 3 functions (`install_mise_versions`, `allow_all_direnv_configs`, `regenerate_repo_aliases`). Helper converts shell `key=value` pairs to Ruby `key: value` syntax automatically. Reduced 3 functions × 15 lines to 3 functions × 1 line + 33-line helper. Pattern now matches `_call_ruby_cron` in .shellrc.
* *[files/--HOME--/.shellrc, files/--HOME--/.aliases]* Aligned comment structure across `_call_ruby_cron` and `_call_ruby_repos` helpers. Both now document: "Internal helper: calls Ruby <Module> module method", "Eliminates duplication of $LOAD_PATH setup", usage line, and two example invocations. Updated `_call_ruby_cron` to use `is_zero_string` for consistency. Unified array joining pattern: both helpers now use `IFS=', '` + `${array[*]}` idiom (replaced `printf` + strip trailing delimiter in `_call_ruby_cron`).

#### Extended EnvVars module with additional constants

* *[scripts/utilities/env_vars.rb]* Added `PROJECTS_BASE_DIR` (mirrors `${PROJECTS_BASE_DIR}="${HOME}/dev"`) and `XDG_CACHE_HOME` (mirrors `${XDG_CACHE_HOME}="${HOME}/.cache"`) as Pathname constants. All constants now use sensible fallbacks and are frozen. Updated ruby-scripting.instructions.md "Available Constants" section to include both new constants.
* *[scripts/utilities/repos.rb]* Replaced all `ENV.fetch('HOME', '')`, `ENV.fetch('DOTFILES_DIR', ...)`, `ENV.fetch('PROJECTS_BASE_DIR', ...)` calls with `EnvVars::HOME`, `EnvVars::DOTFILES_DIR`, `EnvVars::PROJECTS_BASE_DIR`. Kept `ENV.fetch('DEBUG', nil)` for non-path boolean flag. EnvVars is now single source of truth for all directory paths in repos.rb.

#### Replaced ENV hash access with ENV.fetch

* *[scripts/run-all.rb, scripts/resurrect-repositories.rb]* Replaced `ENV['SHELL'] || '/bin/zsh'` with `ENV.fetch('SHELL', '/bin/zsh')`, `(ENV['FILTER'] || '').strip` with `ENV.fetch('FILTER', '').strip`, `ENV['REF_FOLDER']&.then` with `ENV.fetch('REF_FOLDER', nil)&.then`. Idiomatic Ruby pattern makes fallback values explicit and self-documenting.

#### Improved cross-platform path handling

* *[scripts/utilities/repos.rb]* Replaced hardcoded Unix path separators with cross-platform constants: `'/'` → `PathUtils::ROOT.to_s` (4 occurrences), `'/'` → `File::SEPARATOR` in path manipulation (2 occurrences). Updated comments from "replace '/' with '-'" to "replace path separator with '-'". Ensures Windows compatibility (would use `'\\'` and `'C:\'` on Windows).
* *[scripts/utilities/repos.rb]* Updated `find_git_repos` to accept Pathname objects (or Strings) and convert internally via `.map(&:to_s)` at system boundary (find command needs strings). Callers now pass Pathname objects directly; conversion happens once inside the method. Removed `.map(&:to_s)` and `.to_s` from call sites (2 occurrences). Updated docstring to reflect Pathname acceptance. Added `.compact` and `.reject { |f| f.empty? }` guards to reject nil and empty strings before processing. Added `.sort` to return statement for deterministic alphabetical output; added comment documenting that callers may re-sort by different criteria (depth-based) for their specific needs. Updated @return docstring to "deduplicated and sorted alphabetically".

#### Fixed autoload race condition in autoload functions

* *[files/--XDG_CONFIG_HOME--/zsh/cc, count, pull, push, st, upreb]* Added guard to prevent "command not found: dispatch_or_fallback" errors when opening multiple terminal tabs simultaneously. The race condition occurred because `${ZDOTDIR}/.aliases` is deferred via `zsh-defer` (loads asynchronously after ZLE idle), while autoload functions are registered immediately. When a user typed a command before zsh-defer fired, the autoload wrapper would call `dispatch_or_fallback` before it was defined. Each wrapper now checks if `dispatch_or_fallback` exists; if not, it synchronously loads `${ZDOTDIR}/.aliases` first. The re-source guard in `${ZDOTDIR}/.aliases` prevents duplicate execution when zsh-defer fires later. No performance penalty in normal case (zsh-defer still optimizes startup).

#### Replaced Unicode punctuation with ASCII equivalents

* *[All shell scripts, Ruby scripts, and instruction files]* Replaced 659 em dashes (—, Unicode U+2014) with ASCII double dashes (--). Em dashes break syntax highlighting in many editors, display incorrectly in some terminals (especially SSH sessions), and cause issues in git diffs. Added "Character Encoding and Punctuation" sections to `shell-scripting.instructions.md` and `ruby-scripting.instructions.md` documenting the ASCII-only rule. Single hyphen (-) for compound words (cache-invalidation), double dash (--) for parenthetical breaks. Four intentional Unicode characters remain in instruction files as BAD examples and allowed exception demonstrations.

#### Adopting these changes

* Rebase from upstream, resolve conflicts.
* Restart the Terminal application to pick up autoload function fixes and shell function delegation changes.
* Test opening multiple terminal tabs simultaneously -- should no longer see "command not found: dispatch_or_fallback" errors or 2-minute hangs.
* Run `regenerate_repo_aliases -f` to regenerate alias cache with new cross-platform implementation.

---

### 3.1.11

#### Converted shell scripts to Ruby for improved maintainability

* *[scripts/cleanup-browser-profiles.sh → scripts/cleanup-browser-profiles.rb]* Converted 239-line shell script to 205-line Ruby implementation. Ruby provides cleaner file operations (`Dir.glob`, `FileUtils`), safer path construction (`Pathname.join`), structured error aggregation (`Logging.record_warning`), and browser profile metadata handling via hashes. The Ruby version delays `.to_s` conversion of Pathname objects until system command boundaries, maintaining type safety throughout the call chain.
* *[scripts/add-upstream-git-config.sh → scripts/add-upstream-git-config.rb]* Converted 129-line shell script to 120-line Ruby implementation. Ruby's regex parsing and string interpolation provide safer URL manipulation for adding upstream remotes to forked repositories. Uses new `GitHelpers` utility module for git operations.
* *[scripts/post-brew-install.sh → scripts/post-brew-install.rb]* Converted 33-line shell script to 49-line Ruby implementation. Consolidates post-Homebrew-install tasks (stale git completion shim removal, tap trust, antidote plugin updates) into a cohesive Ruby script that delegates to the new `Antidote` utility module.

#### Created centralized environment variable utilities

* *[scripts/utilities/env_vars.rb]* New utility module providing Pathname constants for all environment-based directory paths: `HOME`, `DOTFILES_DIR`, `PERSONAL_BIN_DIR`, `PERSONAL_CONFIGS_DIR`, `PERSONAL_PROFILES_DIR`, `HOMEBREW_PREFIX`, `HOMEBREW_REPOSITORY`. All constants are Pathname objects (not strings), enabling consistent use of `Pathname.join()` across Ruby scripts. Eliminates hardcoded `ENV['VAR']` calls and string-based path construction throughout the codebase.
* *[scripts/utilities/path_utils.rb]* Refactored to add `ROOT` constant (filesystem root as Pathname) and removed wrapper methods that duplicated Ruby stdlib functionality. Uses `File::SEPARATOR` internally for cross-platform compatibility.

#### Created Antidote utility module for plugin management

* *[scripts/utilities/antidote.rb]* New utility module encapsulating antidote plugin update and bundle regeneration logic. Provides `update_and_regenerate_bundle` method that updates plugins via `antidote update` (in a clean shell with `zsh -f`), disables git fsck for the bundle directory (works around git-fsck issues with certain plugin repos), unshallows the bundle repo, and regenerates the static plugin bundle via `antidote bundle` in a no-rcs shell. Replaces inline implementation previously in `post-brew-install.sh` and shell function `update_antidote_and_regenerate_plugin_bundle`.

#### Refactored Ruby scripts to use EnvVars and Pathname consistently

* *[scripts/install-dotfiles.rb, scripts/resurrect-repositories.rb, scripts/run-all.rb]* Updated to use `EnvVars::DOTFILES_DIR`, `EnvVars::HOME`, etc. instead of `ENV['DOTFILES_DIR']` calls. Adopted `Pathname.join()` for all path construction, delaying `.to_s` conversion until system command boundaries (`system()`, `Open3.capture3()`). Removed hardcoded `HOME_PATH` constants and inline `ENV[]` lookups throughout.
* *[scripts/utilities/cron.rb]* Updated to use `EnvVars::HOME` and Pathname objects consistently. Private methods now use `_` prefix and explicit `private_class_method` declarations per Ruby scripting conventions.

#### Updated AI assistant documentation with Ruby path construction rules

* *[.github/instructions/ruby-scripting.instructions.md]* Added "EnvVars Module — Single Source of Truth" section documenting the centralized environment variable constants and usage patterns. Added "Pathname vs String" subsection explaining when to use `Pathname.join()`, when to call `.to_s`, and how string interpolation auto-converts Pathname objects. Added "Path Construction" section documenting `File.join`, `Pathname`, and `File::SEPARATOR` usage for cross-platform path handling. Added "String Colors" IMPORTANT note documenting that color methods are defined on String (not Pathname), requiring explicit `.to_s` conversion before applying color methods to Pathname objects.
* *[.github/instructions/ruby-scripting.instructions.md]* Added "Private Methods in Scripts" section documenting the convention that all helper methods in scripts must be prefixed with `_` and explicitly marked `private`. Added "Utility Modules — Logging Pattern" section documenting that utility modules using `extend self` must NOT use `include Logging`, as the combination doesn't make included methods available as module methods (must qualify all logging calls as `Logging.debug`, `Logging.info`, etc.).
* *[.github/instructions/ruby-scripting.instructions.md]* Added "Ruby 2.6 Compatibility" section documenting verification step (`/usr/bin/ruby -c script.rb`) and prohibited syntax (endless range, pattern matching, numbered block parameters, hash shorthand). Added "Remove Unused Requires" subsection documenting when to remove `require` statements after refactoring.
* *[.github/instructions/shell-scripting.instructions.md]* Updated "No Hardcoded User-Specific Paths" section with complete mapping table from hardcoded paths to their env var equivalents (`PROJECTS_BASE_DIR`, `PERSONAL_BIN_DIR`, `PERSONAL_CONFIGS_DIR`, `DOTFILES_DIR`, XDG paths, `SSH_CONFIGS_DIR`, `HOMEBREW_PREFIX`). Added scan rule to replace literal expanded paths with named env vars when editing any script or config file.

#### Shell function delegation to Ruby utilities

* *[files/--HOME--/.aliases]* Updated cron-related shell functions to delegate to Ruby utilities: `suspend_cron` → `Cron.suspend`, `resume_cron` → `Cron.resume`, `with_cron_suspended` → `Cron.with_cron_suspended` (one-line Ruby invocations). Maintains shell function interface for compatibility while gaining Ruby's structured error handling and logging. Updated `update_antidote_and_regenerate_plugin_bundle` to delegate to `Antidote.update_and_regenerate_bundle`.
* *[files/--HOME--/.shellrc]* Updated documentation comments referencing converted scripts and modules. Added note that `EnvVars` constants are available in Ruby scripts after requiring `env_vars`.

#### Updated installation and usage documentation

* *[Extras.md]* Updated script references from `.sh` to `.rb` extensions for converted scripts (`cleanup-browser-profiles.rb`, `add-upstream-git-config.rb`, `post-brew-install.rb`). Updated command examples and inline comments to reflect Ruby implementations.
* *[files/--HOME--/Brewfile]* Updated comment referencing ruby version constraint (`ruby '>=2.6.0'`) to note that `mise` manages the project ruby version and the Brewfile constraint is for the system ruby used during `FIRST_INSTALL`.
* *[.shfmtignore]* Removed `cleanup-browser-profiles.sh` entry (script no longer exists after Ruby conversion).

#### Fixed curl retry configuration for fresh-install bootstrap

* *[.github/instructions/fresh-install.instructions.md]* Added "curl Switches for Vanilla OS Downloads" section documenting the `_curl_opts` array pattern used before `~/.curlrc` is symlinked. Defined array once near top of `main`, expanded into each `curl` invocation. Guards initialization with `[[ ! -f "${HOME}/.curlrc" ]]` so flags are only injected when needed. Documented each retry/timeout flag with value and rationale (why more aggressive than `.curlrc` defaults for bootstrap). Moved bootstrap `curl` flags documentation from git-config.instructions.md to the correct location (fresh-install context).
* *[.github/instructions/git-config.instructions.md]* Removed misplaced `curl` retry flags documentation (bootstrap curl flags belong in fresh-install.instructions.md, not git-config context). Retained git-specific rules only.

#### Adopting these changes

* Rebase from upstream, resolve conflicts.
* Restart the Terminal application (converted scripts are now Ruby; shell function delegation requires restart to pick up new implementations).
* Verify all Ruby scripts parse with system ruby:

  ```zsh
  cd "${DOTFILES_DIR}/scripts"
  for rb in *.rb utilities/*.rb; do /usr/bin/ruby -c "${rb}" || echo "FAILED: ${rb}"; done
  ```

---

### 3.1.10

#### Converted `run-all.sh` and `recreate-repo.sh` into ruby

* *[scripts/run-all.sh, scripts/recreate-repo.sh]* These are now completely converted to ruby implemetation thus providing better error-handling, and better maintainability. Also fixed some inconsistencies & bugs that were hidden in the shell implementation.

#### Implemented `recreate-repo.rb` dry-run capability

* *[scripts/recreate-repo.rb]* Consolidated verbose git command logging into concise operation descriptions: replaced separate "Would run: git add -A" and "Would run: git amq" lines with single "Would stage all files and amend commit" debug message. Changed compression/push messages from `info` to `debug` level to match their nature as implementation details. Removed folder path from compress message to avoid redundancy with section header.

#### Aliases functions now delegate to the ruby implementation for cron operations

* *[files/--HOME--/.aliases, files/--HOME--/.shellrc]* The previous pure-shell implementation of all cron functions has been converted to ruby and now the shell aliases/functions simply delegate to the ruby implementation so as to avoid duplication, and also enhance modularity.

#### Updated AI assistant documentation with new rules

* *[.github/instructions/ruby-scripting.instructions.md]* Added "Shell Command Execution — `system()` and Escaping" section documenting the two execution modes: (1) direct execution with separate args (no shell, no escaping needed), (2) shell execution with single string (requires `shellescape`). Includes decision table for when to use each form, with special exception for user-authored command strings from config files (execute as-is, no escaping).
* *[.github/instructions/ruby-scripting.instructions.md]* Added "Conditionals — Trailing Style for Single Statements" section: use `statement if condition` for single-statement conditionals with simple arguments; use block style (`if...end`) for multiple statements or when condition arguments involve expensive operations (string interpolation with method calls, complex calculations). Trailing style evaluates all arguments before checking the condition, causing unnecessary work when those arguments are expensive to compute.
* *[.github/instructions/shell-scripting.instructions.md]* Added "Deferred warning collection — immediate vs summary-only" subsection to § Logging. `_record_warning` both prints immediately AND stores for summary (use for per-item failures in loops where immediate feedback is valuable). Direct append to `_step_warnings` only stores without printing (use for aggregated summary messages computed after processing multiple items, to avoid duplicate output). Rule mirrors Ruby's `record_warning` vs direct `@step_warnings` append.

#### Adopting these changes

* Rebase from upstream, resolve conflicts.
* Quit and restart the Terminal application.
* Recreate the crontab file in a new Terminal window:

  ```zsh
  _create_crontab "${PERSONAL_CONFIGS_DIR}/crontab.txt"
  recron
  ```

---

### 3.1.9

#### Created `git_helpers.rb` utility module for git operations

* *[scripts/utilities/git_helpers.rb]* New utility module providing 6 git operation methods: `config_value`, `remote_url`, `each_remote`, `add_remote`, `set_remote_url`, `fetch_all`. All methods accept `folder:` keyword argument (default `Dir.pwd`) and return full `Open3.capture3` tuples (stdout, stderr, status). Private helper `_git_command(folder)` eliminates duplication of `['git', '-C', folder]` pattern across all methods.

#### Refactored `resurrect-repositories.rb` to use `git_helpers.rb`

* *[scripts/resurrect-repositories.rb]* Extracted git operations to GitHelpers module, removing 5 functions (`_build_git_context`, `_find_git_remotes`, `_find_git_remote_url`) and 2 constants (`GIT_EXECUTABLE`, `GIT_CONFIG_REGEXP_CMD`). Added `_report_git_failure` helper with call-site guards for performance optimization (avoids string interpolation on success path). Net reduction: 50 lines (498 → 448).

#### Fixed error handling in `resurrect-repositories.rb`

* *[scripts/resurrect-repositories.rb]* Changed `abort()` and `record_warning` calls to `raise` for fatal failures (clone failure, origin URL verification failure) so they are caught by the rescue block, allowing the script to continue processing remaining repos instead of terminating entirely. Added inline comments documenting the distinction between fatal errors (which abort the current repo) and non-fatal errors (which log warnings but continue).

#### Changed environment variable warning to immediate output

* *[scripts/resurrect-repositories.rb]* Changed `_find_and_replace_env_var` to use `warn()` instead of `record_warning()` for missing environment variables. Missing env vars during config loading are configuration issues, not operational failures, and should not be accumulated in the final summary.

#### Removed unused methods from `logging.rb`

* *[scripts/utilities/logging.rb]* Removed unused `command_exists?` method and entire step timing subsystem (`step_timing_init`, `step_start`, `step_end`, `step_start_times` accessor). Total reduction: 39 lines. All internal methods used by public logging methods (section_header, print_script_summary, record_warning, etc.) are retained.

---

### 3.1.8

#### Fixed `ensure_keybase_logged_in` not found on re-running `fresh-install-of-osx.sh`

* *[fresh-install-of-osx.sh]* Added `load_file_if_exists "${HOME}/.aliases"` directly after `load_zsh_configs` in `main()`. `~/.zsh_plugins.zsh` (the antidote bundle) is checked into the home git repo and symlinked by `install-dotfiles.rb` before this point, so it is present on both vanilla OS and pre-configured machine runs. `.zshrc` sources the bundle, which defines `zsh-defer`, and then defers `${ZDOTDIR}/.aliases` to the next ZLE idle event. In a non-interactive script there is no ZLE idle event, so the deferred callback never fires and `${ZDOTDIR}/.aliases` functions (`ensure_keybase_logged_in`, `build_keybase_repo_url`) are absent. The `is_aliases_sourced` guard inside `${ZDOTDIR}/.aliases` prevents double-loading.

#### Fixed `all` alias not found in `resurrect_tracked_repos`

* *[.aliases]* Replaced `command_exists all` / `all restore-mtime -c` / `all maintenance register` / `all maintenance start` with direct `FOLDER="${HOME}" MAXDEPTH=7 run-all.sh git ...` invocations. The failure was not caused by alias expansion being disabled — zsh's `ALIASES` option is on by default even in non-interactive scripts. The actual cause: `resurrect_tracked_repos` is called as a background `&|` job from `fresh-install-of-osx.sh`, and if `${ZDOTDIR}/.aliases` is not loaded in that child-process, `all` is simply never defined. Using the underlying command directly removes the dependency on `${ZDOTDIR}/.aliases` being in scope.

#### Made `allow_all_direnv_configs` and `install_mise_versions` synchronous in fresh-install

* *[fresh-install-of-osx.sh]* Removed `&|` (background + disown) from the `allow_all_direnv_configs` and `install_mise_versions` calls; both now run synchronously. Also removed the HACKTAG comments that described the background rationale.

#### Corrected `No Aliases in Non-Interactive Scripts` rule

* *[shell-scripting.instructions.md]* Replaced the incorrect claim "Zsh disables alias expansion in non-interactive shells" with the accurate mechanism: zsh's `ALIASES` option is on by default universally; the real risk is that `${ZDOTDIR}/.aliases` may not have been sourced, leaving the alias undefined. Updated the rule rationale, BAD/Good examples, and comment templates accordingly.
* *[copilot-instructions.md]* Updated the [`§ No Aliases in Non-Interactive Scripts`](.github/copilot-instructions.md#no-aliases-in-non-interactive-scripts) summary to match.

#### Corrected ssh `config` file to use relative paths

* *[ssh config]* Some tools do not understand `SSH_CONFIGS_DIR` custom env var. To accommodate this, the ssh config file refers to the global config and the itentity key files using relative paths. The template has also been modified to reflect the same for new adopters.

#### Made GHC instructions generic

* The github copilot instructions file is read only by GHC. In an effort to move to a locally running GPT-OSS model, moved all these instructions to a model-agnostic instructions file.

#### Clarified two-phase preference architecture in documentation

* *[copilot-instructions.md]* Backported the [`§ osx-defaults.sh and capture-prefs — Two-Phase Preference Architecture`](.github/copilot-instructions.md#osx-defaultssh-and-capture-prefs--two-phase-preference-architecture) Layer 1/Layer 2 section from `nix-migration`, inserted before Git Configuration Rules; stripped the nix-specific `targets.darwin.defaults` subsection. Gives a concise accessible overview (what the layers are, auto-call behavior, re-run warning, ordering constraint) alongside the existing detailed Phase 1/Phase 2 decision-rules section.
* *[GettingStarted.md]* Added an inline sentence to the bootstrap paragraph noting that the script automatically applies the two-phase preference setup in order.

#### Tightened `_create_crontab` cron header comments

* *[.aliases]* Replaced the verbose `chronic` comment ("is a utility installed using 'moreutils' from homebrew and is needed so that a successful run...") with a concise form ("is provided by 'moreutils' from Homebrew and suppresses cron mail on success").
* *[.aliases]* Removed the parenthetical `(needed for chronic, run-all.sh, capture-prefs.sh etc.)` from the `# PATH:` cron header comment — the comment described *why* the path was set, which belongs in the code comment above it, not in the generated crontab header.

#### Unified `custom.git_state` detection to `git rev-parse --verify`

* *[starship.toml]* Replaced `[ -d "${root}/rebase-merge" ] || [ -d "${root}/rebase-apply" ]` and `[ -f "${root}/BISECT_LOG" ]` with `git rev-parse --verify REBASE_HEAD` and `git rev-parse --verify BISECT_HEAD` respectively; removed the now-unused `root=$(git rev-parse --git-dir …)` line. All five operation states now use a single unified detection strategy that works with both the classic `.git/` files backend and the reftable backend (git 2.45+), where pseudorefs are stored in the reftable and plain file/directory checks silently fail.
* *[copilot-instructions.md]* Updated the [`§ Starship Prompt Rules`](.github/copilot-instructions.md#starship-prompt-rules) bullet to drop the "two strategies" framing and document the unified `git rev-parse --verify` approach for all five states (`REBASE_HEAD`, `MERGE_HEAD`, `CHERRY_PICK_HEAD`, `REVERT_HEAD`, `BISECT_HEAD`).

#### Standardised `osx-defaults.sh` section formatting

* *[osx-defaults.sh]* Renamed `# MenuBar` section header to `# Menu Bar` to match macOS terminology.
* *[osx-defaults.sh]* Added missing blank lines after the closing `# ---` divider in seven sections (Login Window, SSD-specific tweaks, Dock, Safari & WebKit, Mail, Terminal, iTerm2) for consistent section-body separation.

#### Adopting these changes

* Rebase from upstream, resolve conflicts. Run in all open terminals:

  ```zsh
  unfunction is_shellrc_sourced; zcompile ~/.shellrc; source ~/.shellrc
  unfunction is_aliases_sourced; zcompile ${ZDOTDIR}/.aliases; source ${ZDOTDIR}/.aliases
  install-dotfiles.rb
  fresh-install-of-osx.sh
  ```

* Quit and restart the Terminal application.
* Review and edit the `~/.ssh/config` file to remove any duplicate `Include` lines. The best way to determine which format to use is to remove all those, and just run `install-dotfiles.rb` which will put the correct expected format in it

---

### 3.1.7

#### Standardised `dispatch_or_fallback` across all per-repo autoload commands

* *[count, st]* Renamed `count()`/`st()` to `_count()`/`_st()` (private implementations) and added `count() { dispatch_or_fallback count _count "$@"; }` / `st() { dispatch_or_fallback st _st "$@"; }` entry points — consistent with `cc`, `pull`, `push`, `upreb`.
* *[copilot-instructions.md]* Updated `dispatch_or_fallback` section to list all six commands (`cc`, `count`, `pull`, `push`, `st`, `upreb`) and explicitly document that `status_all_repos` and `update_all_repos` are excluded because they operate on a fixed set of repos.
* *[TechnicalDeepDive.md]* Same update to § 10 Per-Project Script Overrides.
* *[Extras.md]* Updated git autoload table to split `st`/`status_all_repos` into separate rows, add an "Supports override?" column, and clarify that `status_all_repos` and `update_all_repos` are excluded; expanded the per-project override description with a concrete annotated example showing how to implement an override file, call `_push "$@"` to avoid infinite recursion, and use `return 1` safely.

#### Rewrote keg-only PATH/compiler-flags cache to filesystem-direct approach

* *[.zshrc]* Replaced the snapshot-and-delta cache-generation approach with direct filesystem enumeration: `_keg_collect` (renamed from `_use_keg_for`) interrogates `${HOMEBREW_PREFIX}/opt/<pkg>/bin`, `libexec/bin`, `libexec/gnubin`, etc. directly and builds `keg_paths`, `keg_manpath`, `ldflags_new`, `cppflags_new`, and `pkgconfig_new` without reading the current environment. `LDFLAGS`, `CPPFLAGS`, and `PKG_CONFIG_PATH` are written as plain overwrites (not prepend-expressions) since the keg-only block is their sole setter during startup.
* *[.zshrc]* Added Homebrew base `bin`/`sbin` to the generated cache (`hb_base`) so PATH priority is: mise > keg-only > Homebrew base > system.
* The new approach is idempotent: regenerating the cache inside a shell that already has keg-only vars set (e.g. a tool like OpenCode inheriting the user's `PATH`) produces the same result as regenerating in a clean shell. The snapshot-and-delta approach was broken in this scenario — a pre-populated `PATH` produced an empty delta (keg-only bins missing from cache) and a pre-populated `LDFLAGS` caused doubled flags on every re-source.

#### Removed dead `prepend_to_*` functions from `.shellrc`

* *[.shellrc]* Removed five functions superseded by the filesystem-direct keg-only cache approach: `prepend_to_path_if_dir_exists`, `prepend_to_manpath_if_dir_exists`, `prepend_to_ldflags_if_dir_exists`, `prepend_to_cppflags_if_dir_exists`, `prepend_to_pkg_config_path_if_dir_exists`. `append_to_path_if_dir_exists` and `append_to_fpath_if_dir_exists` are retained (both have active call sites in `.zshrc` and `fresh-install-of-osx.sh`).

#### Disabled `predict-on` and `incremental-complete-word` ZLE features

* *[.zshrc]* Commented out `autoload` and `bindkey` calls for `predict-on` (Ctrl+Xp) and `incremental-complete-word` (Ctrl+Xi). `predict-on` overlaps with `zsh-autosuggestions` (already loaded synchronously) which provides the same history-based inline completion non-destructively without a toggle. `incremental-complete-word` is superseded by fzf-based tab completion. Neither adds startup overhead, but `predict-on` adds per-keystroke cost when active.

#### Removed `is_macos` wrapper from `.zshrc`

* *[.zshrc]* Lifted `setopt` calls, `zstyle` completions config, `autoload -Uz _git`, `bindkey` for Option+arrow, and the `if (($+commands[brew]))` keg-only cache block out of the `if is_macos; then` wrapper. The setopts and zstyle config are generic zsh behaviour, the bindkeys are safely inert on non-macOS terminals, and the brew block was already guarded by `(($+commands[brew]))` — the outer `is_macos` check added no safety and made the code harder to reason about.
* *[.zshrc]* Updated the comment above the starship init block to remove the stale reference to "the macOS block" and to accurately state that starship's init must be sourced at file scope (not deferred) because its `precmd_functions+=` registration and `setopt promptsubst` must be applied before the first prompt.

#### Adopting these changes

* Rebase from upstream, resolve conflicts. Run in any open terminal — `delete_caches` is essential: the old keg-only cache format called `prepend_to_path_if_dir_exists` (now removed from `.shellrc`); sourcing the old cache without clearing it will produce "command not found" errors:

  ```zsh
  delete_caches
  unfunction is_aliases_sourced; zcompile ${ZDOTDIR}/.aliases; source ${ZDOTDIR}/.aliases
  unfunction is_shellrc_sourced; zcompile ~/.shellrc; source ~/.shellrc
  ```

* Quit and restart the Terminal application.

---

### 3.1.6

#### Set Homebrew zsh as the default login shell during fresh-install

* *[fresh-install-of-osx.sh]* Added `_set_default_shell` function that adds `/opt/homebrew/bin/zsh` to `/etc/shells` (required by `chsh`) if absent, then calls `chsh -s` to make it the default shell. Called immediately after `_install_homebrew` so Homebrew's zsh is guaranteed to be on disk. Idempotent — skips each step if already done.
* *[osx-defaults.sh]* Added `PlistBuddy` call to set `Custom Command = No` (Login shell) in the Default iTerm2 profile. The key defaults to `Custom Shell` on a fresh iTerm2 install, which means `.zlogin` is never triggered for new windows/tabs. Setting it to `No` ensures the full zsh startup sequence (`.zshenv → .zshrc → .zlogin`) runs correctly.

#### Added symmetric-diverge rebase to `upreb` autoload script

* *[upreb]* After `git upreb` runs per-branch, compare incoming vs outgoing commit counts; if they are equal and non-zero AND `git diff @{u}` produces no diffs, perform `git rebase @{u}`. This handles branches that have diverged symmetrically (e.g. remote was force-pushed or rebased) with identical content — situations the git `upreb` alias skips because no `upstream` remote is present.

#### Fix color methods called on Integer in `resurrect-repositories.rb`

* *[resurrect-repositories.rb]* Added missing `.to_s` before `.red` / `.green` on four `Integer` values (`.length` return values). Ruby's color methods are defined on `String` only — calling them directly on an `Integer` raises `NoMethodError`.

#### Adopting these changes

* Since `_set_default_shell` only runs inside `fresh-install-of-osx.sh`, pre-configured machines will not automatically get the default shell changed to Homebrew's zsh. Run `fresh-install-of-osx.sh` to pick up this change — it is fully idempotent and safe to run on an already-configured machine. It will add `/opt/homebrew/bin/zsh` to `/etc/shells` and call `chsh` only if the default shell is not already set correctly.

* After `chsh` takes effect (quit and reopen the terminal), verify with `echo ${SHELL}` — it should print `/opt/homebrew/bin/zsh`.

* **Terminal.app** requires no manual change — it always opens a login shell using `${SHELL}`, so it picks up the new default automatically once `chsh` is done.

* **iTerm2** — open **Preferences → Profiles → General → Command** and set it to **Login shell** (not "Custom Shell"). This is also applied automatically by `osx-defaults.sh -s`, but pre-configured machines that skip that step must set it manually.

---

### 3.1.5

#### Migrate cloned repos to reftable format during fresh-install

* *[.shellrc]* Added `migrate_git_repo_to_reftable` helper that checks whether a repo uses the legacy loose/packed-refs format and, when `git refs migrate` (git 2.45+) is available, converts it to reftable. After migration it removes stale loose-ref files from `.git/refs/heads/`, `.git/refs/tags/`, and `.git/refs/remotes/` that `git refs migrate` may leave behind and that can confuse ref lookup. Uses a named helper (`_remove_loose_reftable_refs`) instead of an anonymous `()` function so bash can parse `.shellrc` without a syntax error.
* *[.shellrc]* `clone_repo_into` now calls `migrate_git_repo_to_reftable` after a successful clone. On a vanilla macOS the system git silently ignores this (the function exits early when `git refs migrate` is unavailable), so it is a no-op until Homebrew's modern git is on PATH.
* *[fresh-install-of-osx.sh]* Added a "Migrate repos to reftable format" step immediately after `_install_homebrew`. At that point Homebrew's git 2.45+ is on PATH, so the dotfiles repo (cloned earlier with system git and therefore still in files format) is migrated correctly.

#### Remove redundant `is_zsh` guards from `.shellrc`

* *[.shellrc]* Removed the `if is_zsh` wrapper around `load_zsh_configs` and `print_usage`. Neither function contains parse-time zsh-only syntax; the guard was preventing bash from defining them but bash never calls them, so the guard was unnecessary. Restored the warning comment about infinite-loop risk above `load_zsh_configs` that was attached to the removed wrapper.

#### Clarify `()` vs named helper and `is_zsh` guard rules in AI assistant docs

* *[shell-scripting.instructions.md]* Rewrote the [§ Glob Patterns — NULL_GLOB](.github/instructions/shell-scripting.instructions.md#glob-patterns--null_glob) section to explain the `()` vs named helper decision based on whether bash may source the file. Added two new top-level sections: [§ Do not mandate named helpers everywhere](.github/instructions/shell-scripting.instructions.md#do-not-mandate-named-helpers-everywhere) (named functions in zsh are not scoped — `()` avoids namespace pollution in pure zsh files; named helpers require `unfunction` immediately after use) and [§ `is_zsh` guards are for parse-time zsh-only syntax only](.github/instructions/shell-scripting.instructions.md#is_zsh-guards-are-for-parse-time-zsh-only-syntax-only) (`setopt`/`autoload` are runtime-only issues; guards are only needed for syntax bash cannot tokenise).
* *[copilot-instructions.md]* Added matching summary bullets for the two new rules, referencing the full treatment in `shell-scripting.instructions.md`.

#### Fix ERR trap `${LINENO}` in `fresh-install-of-osx.sh`

* *[fresh-install-of-osx.sh]* Changed both `trap _cleanup_and_exit ERR` calls to the string form `trap '_cleanup_and_exit "${LINENO}"' ERR`. With the function-name form, `${LINENO}` inside the handler reports its own line (wrong); the string form evaluates `${LINENO}` in the failing command's scope before calling the function, so the reported line is always accurate — including for failures in helper functions when `set -E` propagates the trap.
* *[fresh-install-of-osx.sh]* Updated `_cleanup_and_exit` to accept `$1` as the failing line number and include it in the error message when non-empty.
* *[shell-scripting.instructions.md]* Added new [§ ERR Trap — `${LINENO}` String Form vs Function Form](.github/instructions/shell-scripting.instructions.md#err-trap---lineno-string-form-vs-function-form) section under Cron Scripts with BAD/Good examples and a note that the rule applies with or without `set -E`.
* *[copilot-instructions.md]* Added a matching summary bullet referencing [§ ERR Trap — `${LINENO}` String Form vs Function Form](.github/instructions/shell-scripting.instructions.md#err-trap---lineno-string-form-vs-function-form).

#### Add missing `unfunction` for named inner functions

* *[.shellrc]* Added missing `unfunction _remove_loose_reftable_refs` after calling it inside `migrate_git_repo_to_reftable`. The named function persists in the global table after the outer function returns — `unfunction` is required for non-subshell call sites (direct interactive use, `clone_repo_into` from `fresh-install-of-osx.sh`). `run-all.sh` sandboxes each repo call in a `()` subshell so the leak is contained there, but does not eliminate the need for cleanup at other call sites.
* *[cleanup-browser-profiles.sh]* Added missing `unfunction _read_pattern_file` after its two call sites inside `vacuum_browser_profile_folder`. Same pattern — named inner function would persist in the global table for the rest of the shell session.
* *[shell-scripting.instructions.md]* Expanded [§ Do not mandate named helpers everywhere](.github/instructions/shell-scripting.instructions.md#do-not-mandate-named-helpers-everywhere) to include the `unfunction` requirement with a code example noting the `run-all.sh` subshell distinction.
* *[copilot-instructions.md]* Updated the matching summary bullet to include the `unfunction` requirement and `run-all.sh` subshell nuance.

#### Fix stale GitHub-cached `.shellrc` on vanilla OS install

* *[fresh-install-of-osx.sh]* After `install-dotfiles.rb` runs, check whether the committed `files/--HOME--/.shellrc` differs from what was adopted (the curl-downloaded, potentially GitHub-cached version). If it does, restore the committed version with `git checkout -- files/--HOME--/.shellrc` before `load_zsh_configs` re-sources it. Without this guard, a stale cache could cause the rest of the install to run with an older `.shellrc` that is missing newly added functions.

#### Adopting these changes

* Rebase from upstream, resolve conflicts. To migrate all existing repos to reftable format (optional, but recommended), run in any open terminal:

  ```zsh
  delete_caches
  unfunction is_shellrc_sourced
  FOLDER="${HOME}" MAXDEPTH=7 run-all.sh migrate_git_repo_to_reftable
  ```

* Quit and restart the Terminal application.

---

### 3.1.4

#### Optimise zsh shell startup latency

* *[.zshrc]* Deferred the initial `_mise_hook` call in the mise activate cache by appending a `zsh-defer`-guarded invocation and stripping the bare `_mise_hook` line from `mise activate zsh` output. `zsh-defer` fires after the first ZLE idle event (before any keypress), saving ~25ms from time-to-first-prompt. Falls back to a synchronous call when `zsh-defer` is unavailable.
* *[.zshrc]* Fixed eager `PROMPT2` fork in starship init cache generation. `starship init zsh` emits `PROMPT2="$(...)"` (double-quoted — forks starship at source time, ~9-15ms). Cache generation now strips that line and appends a lazy single-quoted `PROMPT2='$(...)'` matching the pattern already used by `PROMPT` and `RPROMPT`.

#### Adopting these changes

* Rebase from upstream, resolve conflicts, and then run in any open terminal:

  ```zsh
  # delete the mise activate cache and starship init cache to force regeneration
  rm -f ~/.cache/mise-activate-cache.zsh ~/.cache/starship-init-cache.zsh
  ```

* Quit and restart the Terminal application.

---

### 3.1.3

#### Harden capture-prefs key stripping

* *[capture-prefs-excluded-keys.txt]* Commented out overly-aggressive global patterns (`*|NSWindow Frame *`, `*|NSSplitView Subview Frames *`, `*|*Identifier`, `*|*identifier`) that stripped legitimate app config keys and caused data loss (e.g. Clocker lost configured timezones). Added "cannot use" notes for `*Date`, `*Timestamp`, `*Time` patterns — these would also cause app startup failures if applied globally.
* *[capture-prefs-excluded-keys.txt]* Added targeted per-domain `SULastCheckTime` exclusions for 15 apps (Sparkle update-check timestamp, criterion 3). Added specific entries for `com.abhishek.analyticsLastSignalDate` and `iVersionLastChecked` (Clocker), `LastAutoUpdateCompletion`/`LastUpdatesCheck`/`LastUpdatesPerform` (`com.apple.appstored`), `LastPeriodicAnalyticsPostDate` (`com.apple.controlcenter`), and `_DKThrottledActivityLast_*` (`com.apple.knowledge-agent`).
* *[capture-prefs.sh]* After stripping, delete the exported plist if no `<key>` elements remain — empty plists have no value in git history and cannot be meaningfully imported.
* *[capture-prefs.sh]* Show count of files actually saved (after empty-plist deletion) in the export success message.

#### Fix import robustness

* *[capture-prefs.sh]* Guard import with `is_file` before `cp` — skips domains for which no exported plist exists (app not installed on the source machine) instead of crashing with `cp: No such file or directory`.
* *[capture-prefs.sh]* Fixed `mktemp` template: removed `.plist` suffix — BSD `mktemp` on macOS requires the `X`s to be at the very end of the template; a suffix after them causes `mkstemp failed: File exists`.

#### Prompt user to restart apps after import

* *[capture-prefs.sh]* Replaced the generic "restart any open apps" `user_action` with `_notify_apps_needing_restart` — detects which of a curated list of terminal/IDE apps are currently running and emits a single targeted restart message, excluding login-item apps already handled by `kill/restart_login_item_apps`.

#### Refactor Finder handling in login-item restart

* *[.aliases]* Removed `Finder` from `_MACOS_LOGIN_ITEM_APPS` and moved `killall Finder` directly into both `kill_login_item_apps` and `restart_login_item_apps` — Finder is launchd-managed (killall causes immediate relaunch) and cannot be handled the same way as SMAppService login items. Removed the special-case `Finder` branch from `restart_login_item_apps`.

#### Prune uninstalled app domains from capture-prefs allowed list

* *[capture-prefs-allowed-list.txt]* Removed 16 domains for apps no longer installed on this machine.
* *[capture-prefs-denied-list.txt]* Moved `com.apple.Music` to the denied list — library file path is device-specific and iCloud Music Library sync state is account- and device-bound (criteria 1 and 2).
* *[Brewfile]* Added inline comment to the commented-out `knockknock` cask explaining what the app does.

#### Enable per-domain exclusion entries after verification

* *[capture-prefs-excluded-keys.txt]* Enabled all `eu.exelban.Stats` exclusion entries after confirming the keys exist: `id`, `remote_id` (device UUIDs), `Clock_list` (per-device UUIDs), `remote_tokens_migrated_to_keychain` (credential migration flag), `version` / `runAtLoginInitialized` / `setupProcess` (onboarding sentinels), `ble_*` (Bluetooth sensor state), `sensor_*` (hardware sensor state), `*_ts` (timestamp watermarks), and `NSStatusItem Preferred/Restore Position *` (display geometry).
* *[capture-prefs-excluded-keys.txt]* Enabled `com.abhishek.Clocker` entries for `defaultPreferences` (binary NSKeyedArchiver blobs), `install` (install timestamp), `com.abhishek.defaultsLastUpdateKey`, and `NSStatusItem Preferred Position ClockerStatusItem`; left entries absent from this machine commented as documentation.
* *[capture-prefs-excluded-keys.txt]* Enabled `com.apple.universalaccess|History` (per-session accessibility event log, criterion 3); `com.sproutcube.Shortcat|telemetryIdentifier` (device UUID) and `NSStatusItem Preferred Position *` (display geometry); and all four `io.github.keycastr` entries: `default.textColor` (display-specific ICC color blob), `NSStatusItem Preferred Position *`, `NSSplitView Subview Frames *`, and `NSToolbar Configuration *`.

#### Document arithmetic increment pitfall under set -e

* *[shell-scripting.instructions.md]* Added `## Arithmetic Increment — Safety Under set -e` section: `(( var++ ))` post-increment evaluates to the old value, so `(( 0 ))` on the first iteration silently aborts the script under `set -e`. Always use `(( var += 1 )) || true`.
* *[copilot-instructions.md]* Added summary bullet under `### set -euo pipefail` cross-referencing the full rule in `shell-scripting.instructions.md`.

#### Adopting these changes

* Rebase from upstream, resolve conflicts, and then run in any open terminal:

  ```zsh
  unfunction is_aliases_sourced; source ${ZDOTDIR}/.aliases    # to pick up new functions and bug fixes
  ```

* Quit and restart the Terminal application.

---

### 3.1.2

#### Fix `setup-login-item.sh` for macOS 26 and complete Brewfile login item hooks

* *[setup-login-item.sh]* Rewrote to use `SMAppService.loginItem(url:)` on macOS 14–25 and fall back to the legacy System Events AppleScript on macOS 13 and macOS 26+. On macOS 26 (Tahoe), Apple removed `loginItem(url:)` and replaced it with `loginItem(identifier:)`, which only works for login item helpers bundled *within* an app — it cannot register standalone third-party apps externally. The legacy System Events path (items appear as "Legacy" in System Settings) is the only viable option on macOS 26.
* *[setup-login-item.sh]* Added `-b` (background/hidden mode) flag, proper `-h` help, `usage()` using `print_usage`, and deferred warning collection via `_record_warning` — bringing the script in line with the standard script skeleton.
* *[Brewfile]* Added missing `postinstall: "...setup_login_items_script... -a 'KeyClu'"` and `postinstall: "...setup_login_items_script... -a 'ProtonVPN'"` — these two apps were being installed without registering as login items. Removed `aldente` from Brewfile and `com.apphousekitchen.aldente-pro` from the allowed prefs list.

#### Remove hardcoded user-specific paths

* *[software-updates-cron.sh]* Replaced hardcoded `/Users/vijay` with `${HOME}` in all `FOLDER=` assignments — the previous values were machine-specific and would silently do nothing on any other machine.
* *[.aliases]* `_create_crontab`: removed `${HOMEBREW_PREFIX}/bin/` prefixes from the cron entry — `zsh` and `chronic` resolve via the `PATH` set earlier in `_create_crontab`, so hardcoding Homebrew's bin path was redundant and fragile across arm/Intel prefix differences.

#### Harden antidote update and fix antidote `.zwc` crash

* *[.aliases]* `delete_caches`: split the single `find` into two separate calls — one for `HOME` (no `-L`, uses `-delete`) and one for `HOMEBREW_PREFIX` (with `-L`, uses `-exec rm -f {} +` because macOS `find` forbids `-delete` when symlinks are followed). Without `-L`, `find` silently skips symlinked directories, so `.zwc` files under `opt/<formula>/` paths (which are all symlinks into `Cellar/`) were never deleted. A stale `antidote.zsh.zwc` could therefore persist across brew upgrades, causing antidote's `ZSH_EVAL_CONTEXT` source-detection check to fail and `exit 1` to fire on every interactive shell startup.
* *[.zlogin]* Ensured `antidote.zsh` is never compiled to `.zwc` — antidote 2.1.0's source-detection check uses `*:file:*` against `ZSH_EVAL_CONTEXT`, but zsh sets that token to `filecode` (not `file`) when loading from `.zwc` bytecode. The CLI branch fires, calls `exit 1`, and crashes every interactive shell. antidote.zsh must always be loaded from raw source.
* *[zsh-startup.instructions.md]* Added "Do NOT compile `antidote.zsh` to `.zwc`" section documenting the `filecode` bug and the fix applied to `delete_caches`.

#### Document two-phase preference architecture and no-hardcoded-paths rule

* *[TechnicalDeepDive.md]* Added § 12 — Two-Phase Preference Architecture: explains why `osx-defaults.sh -s` (baseline seed) must run before `capture-prefs.sh -i` (UI-configured overrides), and the decision rule for where new preference code belongs.
* *[Extras.md, GettingStarted.md]* Added adopter-facing summaries of the two-phase architecture with links to § 12.
* *[copilot-instructions.md]* Added Two-Phase Preference Architecture section (decision rule + ordering constraint) and cross-referenced `shell-scripting.instructions.md` § No Hardcoded User-Specific Paths.
* *[shell-scripting.instructions.md, copilot-instructions.md]* Added `## No Hardcoded User-Specific Paths` rule: substitution table of all derived `${HOME}` paths and their canonical env var equivalents, plus a scan rule for auditing existing files.
* *[copilot-instructions.md]* Documentation Update Routine: added mandatory cross-reference analysis step — after editing any doc file, scan all adopter-facing docs for mentions of the same concept and add or update links to the canonical deep-dive section.

#### Fix `delete_caches` post-deletion `is_debug` error and harden `capture-prefs` key stripping

* *[.aliases]* `delete_caches`: added `source "${ZDOTDIR}/.zlogin"` at the end so all `.zwc` caches are rebuilt immediately in the current shell. Without this, the first new terminal after `delete_caches` starts with no compiled bytecode; raw-source startup leaves the function table in a state where helper functions (e.g. `is_debug`) are not visible to `.zlogin`'s background recompile subshell, producing "command not found: is_debug". Also converted the trailing `&&` guard for `XDG_CACHE_HOME` removal to an explicit `if` to be safe under `set -e` / ERR trap patterns.
* *[capture-prefs.sh]* `_strip_excluded_keys`: rewrote as a single Ruby/REXML pass (replacing the prior Ruby-enumerate + PlistBuddy-delete approach) using `/usr/bin/ruby` — eliminates the only Homebrew-Python dependency in the codebase. PlistBuddy treats `:` as a path separator in its key-path syntax, so keys whose names contain `:` (e.g. `_DKThrottledActivityLast_...:/app/mediaUsageActivityDate`) were misinterpreted as nested dict paths and silently not deleted. `File.fnmatch` without `FNM_PATHNAME` allows `*` to match `/` and `:`, matching zsh's `[[ == ]]` glob behaviour. Also switched `capture-prefs.sh` to source `${ZDOTDIR}/.aliases` instead of `.shellrc` so the shared macOS prefs helpers (§ 3n) are available.
* *[capture-prefs-excluded-keys.txt]* New file: per-domain key exclusion patterns for `capture-prefs.sh`. Added global date/timestamp patterns (`*|*Date`, `*|*date`, `*|*Timestamp`, `*|*timestamp`) to strip ephemeral watermark keys from every domain.
* *[capture-prefs-allowed-list.txt, capture-prefs-denied-list.txt]* Moved `com.apple.xpc.activity2` from allowed to denied (contains only background-task scheduling timestamps and OS version stamps — no portable user preferences). Removed `Apple Global Domain` and `screencapture` from the allowed list — these domains accumulate too many system-managed non-portable keys to be safely captured wholesale.

#### Unify script logging decoration across shell and Ruby (remaining call sites)

* *[capture-prefs.sh, osx-defaults.sh, setup-login-item.sh]* Removed the now-redundant `"${_SCRIPT_NAME}"` argument from remaining `print_script_summary` call sites.

#### Gate all script banners on outermost-script depth (remaining scripts)

* *[capture-prefs.sh, osx-defaults.sh, setup-login-item.sh]* Each script now decrements `_DOTFILES_SCRIPT_DEPTH` on exit (clean or error) via `_decrement_script_depth`.
* *[TechnicalDeepDive.md]* Added section on the nesting depth counter, `is_outermost_script` / `outermost_script?` guard, and why subprocess scripts still decrement even though only the outermost script prints output.

#### Harden shell utility infrastructure (remaining changes)

* *[capture-prefs.sh, .zshrc, .zlogin]* Eliminated inline `(N)` glob qualifiers — replaced with `setopt localoptions NULL_GLOB` inside anonymous functions `()`.
* *[.aliases, capture-prefs.sh]* Replaced remaining raw POSIX test switch (`-d`) usages and unsafe `&&`-as-conditional guards with named utility functions and explicit `if` statements.

#### Fix cron-safety issues (remaining changes)

* *[capture-prefs.sh]* Scoped `kill_login_item_apps` and `restart_login_item_apps` to import-only or interactive (TTY) export — cron export no longer kills running apps mid-session.

#### Harden git alias safety and portability

* *[.gitconfig]* Added `git pull-safe`: fetches all remotes unconditionally, then rebases onto `@{u}` only if the working tree is clean.
* *[.gitconfig]* Updated `git upreb`: guards the entire rebase + push workflow behind a dirty-tree check before touching anything.
* *[.gitconfig]* Refactored all `!`-prefixed aliases to accept an optional `[<dir>]` as their first argument via `git -C "${1:-.}"`, enabling `git <alias> /path/to/repo` as an alternative to `git -C /path/to/repo <alias>`.
* *[.gitconfig]* Fixed `git next-version` to account for commits already made since the last tag.
* *[software-updates-cron.sh]* Replaced `git pull` with `git pull-safe` and `git upreb` (which now have the dirty-tree guard built in); changed the outer failure handling from `_record_error` to `_record_warning` — a dirty skip during cron is an expected state.

#### Establish "do not combine both forms" rule for git aliases

* *[.gitconfig, git-config.instructions.md, copilot-instructions.md]* Documented that `git -C <path1> alias <path2>` is undefined behaviour — the explicit arg wins and `-C` is silently ignored.

#### Extract shared macOS prefs helpers into `.aliases § 3n`

* *[.aliases]* Extracted `kill_login_item_apps`, `restart_login_item_apps`, and `reload_macos_prefs` into a new `§ 3n. macOS prefs helpers` section, along with the canonical `_MACOS_LOGIN_ITEM_APPS` array.
* *[.aliases]* Added `suspend_softwareupdate_schedule` and `resume_softwareupdate_schedule` to `§ 3n`.
* *[osx-defaults.sh, capture-prefs.sh]* Moved `softwareupdate --schedule` management into the shared helpers; wired `resume_softwareupdate_schedule` into the EXIT trap.

#### Expand `osx-defaults.sh`

* *[osx-defaults.sh]* Added sections for new apps: Clocker, DBeaver, DockDoor, Drawio, Firefox, Keybase, KeyCastr, KeyClu, OnlyOffice, Rancher Desktop, Shortcat, Stats, Thaw, Zen Browser.
* *[osx-defaults.sh]* Replaced inline kill/restart arrays with calls to `kill_login_item_apps` and `trap 'restart_login_item_apps' EXIT`.
* *[osx-defaults.sh]* Removed stale Dock/Dashboard keys no longer present in macOS Catalina+.

#### Add technical deep-dive documentation and restructure adopter docs

* *[TechnicalDeepDive.md]* New document covering internal architecture for adopters.
* *[README.md, Extras.md, GettingStarted.md, Prerequisites.md]* Added links and callouts to TechnicalDeepDive.md; improved prose clarity on idempotency and the Brewfile first-install model.
* *[GettingStarted.md]* Rewrote the post-install checklist; replaced external gist links with local template files.
* *[templates/gitconfig-inc.template, templates/ssh-config.template]* New template files for per-context git config and SSH config.

#### Fix shell and startup infrastructure

* *[.gitconfig]* Fixed delta whole-line diff rendering: `minus-style`/`plus-style` now use `"syntax <bg-color>"` to preserve syntax highlighting on whole-line diffs; added `line-fill-method = ansi`.
* *[.zshrc, .zlogin]* Fixed trailing `[[ ]] && ...` conditionals that caused `source` to return exit code 1 on normal runs.
* *[.zshrc]* Added Option+arrow key bindings for Terminal.app word navigation — Terminal.app's "Use Option as Meta key" covers Option+B/F but not arrow keys; `\033[1;9D/C` mapped to ZLE word-motion (inert in iTerm2, which remaps these at the terminal level).
* *[.zshrc]* Commented out `setopt null_glob` — the option causes commands that receive zero arguments silently rather than producing a clear "no matches found" error; `setopt localoptions NULL_GLOB` inside an anonymous function is the correct scoped alternative.
* *[.aliases, capture-prefs.sh]* Fixed remaining unsafe `&&`-as-conditional patterns.
* *[.editorconfig, custom.gitattributes, .shfmtignore]* Removed `*.defaults` binary/charset entries (leftover from the 3.1.1 `.defaults` → `.plist` format migration); added `capture-prefs.sh` to `.shfmtignore` (uses `${~pattern}` zsh glob matching that shfmt cannot parse).
* *[fresh-install-of-osx.sh]* Removed trailing manual `user_action` prompts from `main()` — the deferred-collection summary (introduced in 3.1.1) already surfaces all follow-up actions.

#### Update documentation

* *[shell-scripting.instructions.md]* Added NULL_GLOB scoping rules: `setopt localoptions NULL_GLOB` inside an anonymous function is the only permitted form; banned bare `setopt NULL_GLOB`, `unsetopt NULL_GLOB`, and inline `(N)` qualifiers.
* *[copilot-instructions.md, shell-scripting.instructions.md]* Documented the `_MACOS_LOGIN_ITEM_APPS` file-scope constant array exception to the global-state variable naming convention.
* *[git-config.instructions.md]* Added working directory argument convention, dirty-tree guard pattern, and `## [delta] — Diff Rendering` section.
* *[.opencode/skills/dotfiles-domain/SKILL.md]* Updated opencode dotfiles skill with key rules, file reference tables, and documentation update routine.

#### Adopting these changes

* Rebase from upstream, resolve conflicts, and then run in any open terminal:

  ```zsh
  install-dotfiles.rb
  unfunction is_shellrc_sourced; source ~/.shellrc    # to pick up new functions and bug fixes
  unfunction is_aliases_sourced; source ${ZDOTDIR}/.aliases    # to pick up new functions and bug fixes
  rm -rfv  /opt/homebrew/opt/antidote/share/antidote/antidote.zsh.zwc*
  delete_caches                                       # clear any stale .zwc bytecode and cached shell environment files.
  _create_crontab "${PERSONAL_CONFIGS_DIR}/crontab.txt" # re-generate the cron file with correct settings
  recron                                              # to pick up the simplified crontab entry
  ```

* Quit and restart the Terminal application (to guarantee that the latest versions of the zsh autoload scripts are loaded).
* On macOS 26: if any app is missing from Login Items, re-run `setup-login-item.sh -a '<AppName>'` for each, or re-run `brew bundle install` to trigger the `postinstall` hooks.

---

### 3.1.1

#### Introduce deferred error/warning collection

* *[.shellrc]* Added `user_action()` logging function (bold yellow, `➡️` prefix) for manual-step messages — distinct from `warn` (unexpected problem) and `info` (informational). Suppressed in direnv subshells.
* *[.shellrc]* Extracted `_record_warning`, `_record_error`, and `print_script_summary` as shared helpers using zsh dynamic scoping; `print_script_summary` fires a macOS notification when errors or warnings were collected.
* *[add-upstream-git-config.sh, capture-prefs.sh, cleanup-browser-profiles.sh, osx-defaults.sh, recreate-repo.sh, run-all.sh, setup-login-item.sh]* Applied the deferred collection pattern — operation failures use `_record_warning`/`_record_error`; `print_script_summary` called at end of `main()`.
* *[fresh-install-of-osx.sh]* Two-level collection: `_step_warnings` for recoverable issues, `_step_errors` for significant failures; `_cleanup_and_exit` calls `print_script_summary` before the fatal crash message.
* *[software-updates-cron.sh]* Two-level collection for update and infrastructure failures; escalated `_title_icon` to `⚠️` when outdated packages need manual update.

#### Gate all script banners on outermost-script depth

* *[.shellrc]* Added `is_outermost_script` (`_DOTFILES_SCRIPT_DEPTH <= 1`) and `_decrement_script_depth`; `print_script_start`, `print_script_duration`, and `print_script_summary` now guard on `is_outermost_script || return 0`.
* *[logging.rb]* Added `outermost_script?`, `increment_script_depth` (registers `at_exit` decrement), and `decrement_script_depth`; all three print helpers guard on `outermost_script?` — mirrors shell behaviour.
* *[.shellrc, logging.rb]* `print_script_duration` now prefixes output with the script name, eliminating ambiguity in multi-script cron logs.
* *[add-upstream-git-config.sh, cleanup-browser-profiles.sh, fresh-install-of-osx.sh, recreate-repo.sh, run-all.sh, software-updates-cron.sh]* Each now decrements `_DOTFILES_SCRIPT_DEPTH` on exit via `_decrement_script_depth`.
* *[resurrect-repositories.rb]* Calls `Logging.increment_script_depth` before `print_script_start`; `at_exit` hook handles the decrement.
* *[ruby-scripting.instructions.md]* Documented depth counter, `is_outermost_script` / `outermost_script?` guard, and why subprocess scripts still decrement.

#### Expand Ruby logging.rb with deferred collection and timing

* *[logging.rb]* Added `record_warning`, `record_error`, `current_section=`, and `print_script_summary` — Ruby mirrors of the shell deferred-collection pattern. `section_header` now sets `@current_section` as a side effect.
* *[logging.rb]* `print_script_start` returns the Unix epoch it logs — eliminates the two-call pattern; displayed timestamp and in-memory start time are always identical.
* *[logging.rb]* `print_script_summary(start_time = nil)` calls `print_script_duration` internally when provided — no separate call needed.
* *[logging.rb]* Added `Logging.user_action` to mirror the shell `user_action()` function.
* *[resurrect-repositories.rb]* Converted to `record_warning`/`record_error`; added `section_header` calls per phase; updated to `script_start_time = print_script_start` / `print_script_summary(script_start_time)` pattern.
* *[ruby-scripting.instructions.md]* Documented the deferred-collection pattern, two shell-version deviations (`print_script_start` return value; `print_script_summary` start-time argument), and `_SCRIPT_NAME` dynamic-scoping behaviour.

#### Unify script logging decoration across shell and Ruby

* *[.shellrc]* `print_script_start` prefixes banner with `_SCRIPT_NAME`; `_record_warning`/`_record_error` prefix entries with `[_SCRIPT_NAME][_current_section]`; `print_script_summary` reads `_SCRIPT_NAME` via dynamic scoping — no argument needed.
* *[add-upstream-git-config.sh, cleanup-browser-profiles.sh, recreate-repo.sh, run-all.sh]* Removed the now-redundant `"${_SCRIPT_NAME}"` argument from all `print_script_summary` call sites.

#### Harden shell utility infrastructure

* *[.shellrc]* Added `user_action()` — see "Introduce deferred error/warning collection" above.
* *[.shellrc]* Extracted `has_sudo_credentials` into § 1e; replaced all raw `sudo -n true 2>/dev/null` checks.
* *[.shellrc]* Fixed `is_zsh` from `[[ "${0}" =~ 'zsh' ]]` to `[[ -n "${ZSH_VERSION-}" ]]`.
* *[.shellrc]* Added `is_debug` and `is_first_install` predicates; replaced all raw inline forms.
* *[.shellrc, .aliases]* User-controlled boolean flags (`DEBUG`, `FIRST_INSTALL`) now use `:-`; shell-provided vars (`ZSH_VERSION`) keep `-`.
* *[.shellrc]* Added `debug` logging to `load_zsh_configs`.
* *[.aliases]* `require_env_var`: replaced raw `-z` test with `is_zero_string` and `warn`.
* *[.shellrc, .aliases]* Log-level reclassifications: idempotency guards → `info`; expected-absent tools → `debug`; action items → `user_action`; "Successfully sourced ~/.shellrc" → `success`.
* *[6 scripts]* Fixed unsafe `&&`-as-conditional patterns in `software-updates-cron.sh`, `recreate-repo.sh`, `capture-prefs.sh`, `run-all.sh`, `fresh-install-of-osx.sh` (×2) — converted to explicit `if` blocks.

#### Fix cron-safety issues in `.shellrc`

* *[.shellrc]* Added `${COLUMNS:-80}` fallback in `_section_header_impl` and `print_chars_for_length` — zsh sets `COLUMNS` to `0` with no terminal.

#### Align startup files and autoload functions to established conventions

* *[files/--ZDOTDIR--/.zshenv]* Changed `${DEBUG+1}` → `${DEBUG:-}`.
* *[files/--ZDOTDIR--/.zshrc]* Changed `${DEBUG+1}` → `${DEBUG:-}` and `${ZSH_PROFILE_RC+1}` → `${ZSH_PROFILE:-}`; renamed `ZSH_PROFILE_RC` → `ZSH_PROFILE`; converted final `[[ ]] &&` one-liner to `if/fi`.
* *[files/--ZDOTDIR--/.zlogin]* Changed three `${DEBUG+1}` → `${DEBUG:-}`; added `|| true` to `rm -f`/`zrecompile` calls; converted final `[[ ]] && echo` to `if/fi`.
* *[files/--XDG_CONFIG_HOME--/zsh/{cc,count,pull,push,st,status_all_repos,update_all_repos,upreb}]* Changed compdef guard to `is_zsh && (($+functions[compdef]))` — guards zsh-only syntax from bash; updated inline comment.

#### Expand shell-scripting documentation

* *[shell-scripting.instructions.md]* Documented `_SCRIPT_NAME` at script scope (not `local`) for dynamic-scoping availability; added `${_SCRIPT_NAME:-<interactive>}` fallback.
* *[shell-scripting.instructions.md]* Updated "Always Quote Variables" example to use `is_file` instead of `[[ -f ]]`.
* *[shell-scripting.instructions.md]* Added double-quotes exception for strings containing single quotes.
* *[shell-scripting.instructions.md]* Added `## Parameter Expansion Operators — \`:-\` vs \`-\`` section with scan rule.
* *[shell-scripting.instructions.md]* Fixed `DIRENV_IN_ENVRC` variable name (was `DIRENV_DIR`).
* *[shell-scripting.instructions.md]* Rewrote cron section: `load_zsh_configs` now conditional; added `sudo`, `is_running_in_tty`, and `COLUMNS` subsections.
* *[shell-scripting.instructions.md]* Updated autoload template and `compdef` guard to use `is_zsh`.
* *[shell-scripting.instructions.md]* Added `## _DOTFILES_SCRIPT_DEPTH — Increment and Decrement` section.
* *[shell-scripting.instructions.md]* Updated `shfmtignore` example to use `has_sudo_credentials`.
* *[zsh-startup.instructions.md]* Updated profiling example to use `ZSH_PROFILE`.
* *[shell-scripting.instructions.md, ruby-scripting.instructions.md]* Added unified `## Logging — Level Usage` classification table.
* *[shell-scripting.instructions.md]* Added `## '&&' as Conditional — Safety Under 'set -e' / ERR Trap` section.
* *[all shell scripts]* Ran `shfmt` across all non-ignored scripts.

#### Expand copilot-instructions documentation

* *[copilot-instructions.md]* Added `## Four-Context Validation` section.
* *[copilot-instructions.md]* Fixed `is_running_in_tty` table entry (stdin, `[[ -t 0 ]]`).
* *[copilot-instructions.md]* Updated deferred-collection pattern description: depth counter, decrement trap, Ruby equivalent.
* *[copilot-instructions.md]* Removed `"${_SCRIPT_NAME}"` from `print_script_summary` example.
* *[copilot-instructions.md]* Added `load_zsh_configs` ZDOTDIR safety note, conditional-cron guidance, `has_sudo_credentials` guard, `is_running_in_tty` gate, and `COLUMNS` fallback bullets.
* *[GettingStarted.md]* Updated bootstrap `curl` command to pipe through `tee "${HOME}/Downloads/fresh-install-of-osx.log"`.

#### Adopting these changes

* Rebase from upstream, resolve conflicts, and then run in any open terminal:

  ```zsh
  install-dotfiles.rb
  unfunction is_shellrc_sourced; source ~/.shellrc   # to pick up new functions and bug fixes
  unfunction is_aliases_sourced; source ${ZDOTDIR}/.aliases   # to pick up new functions and bug fixes
  delete_caches   # clear any stale .zwc bytecode and cached shell environment files.
  ```

* Quit and restart the Terminal application (to guarantee that the latest versions of the zsh autoload scripts are loaded).

---

### 3.0-19

* *[.shellrc]* Eliminated subprocess forks on every shell start: `$(whoami)` → `${USER}` (PAM builtin); `$(uname -m)` → `${${MACHTYPE%%-*}/#arm/arm64}` (zsh builtin, correctly maps `arm` → `arm64` on Apple Silicon); 16× `$(colorize ...)` calls for color variable initialisation → `$'\e[...'` ANSI escape literals; `$(tput cols)` in `print_chars_for_length` and `_section_header_impl` → `${COLUMNS}` (zsh special variable, no external process).
* *[.shellrc]* `replace_home_with_tilde` rewritten as pure-zsh parameter expansion `${1//${HOME}/~}`, eliminating two subprocess forks (`echo` + `sed`) on every call.
* *[.zshrc]* `brew shellenv` cache block: renamed internal variable `cache_file` → `brew_shellenv_cache` for clarity; added `is_executable "${brew_bin}"` guard so the block is skipped on a vanilla OS before Homebrew is installed.
* *[.zshrc]* Added `iterm2_hostname="${HOST}"` before the antidote bundle is sourced — pre-empts the iterm2 shell-integration `precmd` hook which forks `hostname -f` (~4ms) when this variable is unset.
* *[starship.toml]* Git operation state indicators changed from plain-space padding (e.g. `' MERGING '`) to `>> LABEL <<` delimiters (e.g. `'>> MERGING <<'`) for better visibility in the prompt during rebase/merge/cherry-pick/revert/bisect operations.
* *[.aliases]* Dynamic per-project `run-all.sh` aliases extracted into `_generate_repo_aliases` and cached to `${XDG_CACHE_HOME}/repo-aliases.zsh`. Cache is regenerated only when `PROJECTS_BASE_DIR` is newer than the cache or the cache is missing. Public `regenerate_repo_aliases` function added for manual refresh.
* *[.aliases]* `$(extract_first_word "${EDITOR}")` at two startup-path callsites (editor existence check and `edit` alias definition) replaced with `${EDITOR%% *}` (no subshell).
* *[.aliases]* `$(pwd)` default in `folder_size` replaced with `${PWD}` (zsh builtin).
* *[.zlogin]* `find_in_folder_and_recompile` now uses a per-directory mtime sentinel file in `${XDG_CACHE_HOME}` — subsequent login shells skip the `find` scan entirely if the directory has not changed since the last recompilation, eliminating redundant work on every login.
* *[.zlogin]* The five large directory recompilation scans (`DOTFILES_DIR`, `PERSONAL_BIN_DIR`, `PROJECTS_BASE_DIR`, `/opt/homebrew`, `/usr/local`) are now run in a disowned background job (`&!`) so they do not block the first prompt on login shells. Sentinel guards ensure they are no-ops when nothing has changed.
* *[.zlogin]* Added `recompile_zsh_autoload_dir` to compile extensionless autoload function files under `${XDG_CONFIG_HOME}/zsh/` (e.g. `cc`, `count`, `pull`, `push`, `st`, etc.) which `find_in_folder_and_recompile` would silently skip due to its `*.sh`/`*.zsh` pattern filter. Cache files under `${XDG_CACHE_HOME}` are also compiled via `find_in_folder_and_recompile`.
* *[all zsh scripts + autoload functions]* `type is_shellrc_sourced &>/dev/null` guard replaced with `(( $+functions[is_shellrc_sourced] ))` — pure zsh builtin check, no subshell.
* *[.shellrc, .aliases]* Centralised the re-source guard inside each file itself — all call sites now source unconditionally (no more per-call `(( $+functions[...] )) ||` guards). All custom zsh git commands (`cc`, `count`, `pull`, `push`, `st`, `status_all_repos`, `update_all_repos`, `upreb`) updated accordingly. Sourcing of these 2 files is now refined/tightened without duplication.
* *[all shell scripts]* Added `# Usage:` lines to all functions that accept arguments; added prose doc comments to all previously undocumented functions; converted `# ==` GROUP banners to `# ---` section dividers throughout both files. Fixed file-header banner width (was 81 chars, now exactly 80); split two combined `local var="$(…)"` declarations into separate declaration + assignment lines.
* *[custom.gitattributes]* Added `*.defaults binary` so Apple binary plist captures are never diffed or line-ending-normalised by git.
* *[.editorconfig (both repo root and HOME)]* Full idiom audit: removed incorrect `insert_final_newline = false` overrides for `*.json` and `*.md`; added `indent_style = tab` for `*.{cmd,bat}`; added `charset = unset` + `insert_final_newline = false` for `*.zwc`, `*.zwc.old`, `*.defaults`; added `[*.sql]` and `[*.{xml,plist}]` with `indent_size = 4`; added `[*.envrc]` shfmt block; added `[{custom.gitattributes,…}] indent_size = unset`; set `max_line_length = off` globally.
* *[.gitconfig]* Added `git pull-unshallow` and `git fetch-unshallow` aliases (auto-unshallow shallow repos before pulling/fetching). `git pullsub` now delegates to `pull-unshallow`. Fixed `git upreb` to use `grep -x upstream` (exact match). Simplified `git size` to avoid a nested subshell. Removed redundant `git prune` from `git cc`. Fixed `git mn` to pass `--no-ff` (required when `merge.ff=only` is set globally). Changed `help.autoCorrect` from `10` (100ms delay) to `prompt`.
* *[zsh git commands: cc, count, pull, push, st]* Replaced inline argument-parsing loop with `parse_folder_and_switches`; replaced inline `dispatch_or_fallback` expansion with the shared helper call.
* *[scripts/]* Fixed stale source comments across all scripts (`add-upstream-git-config.sh`, `capture-prefs.sh`, `capture-raycast-configs.sh`, `cleanup-browser-profiles.sh`, `post-brew-install.sh`, `recreate-repo.sh`, `run-all.sh`, `setup-login-item.sh`, `software-updates-cron.sh`); added missing function doc comments; added `warn` in place of `echo` where `.shellrc` helpers are available.
* *[scripts/osx-defaults.sh]* Structural refactor: `ask()` moved from nested (inside `main()`) to top-level; `auto` promoted to a script-level variable; sourcing changed from `.shellrc` to `${ZDOTDIR}/.aliases`; `usage()` added with `print_usage`; `getopts ':s'` (colon-prefixed for error handling) replaces bare `getopts 's'`.
* *[scripts/run-all.sh]* Refactored: `source "${HOME}/.shellrc"` replaced with `${ZDOTDIR}/.aliases`; all global `MINDEPTH`/`MAXDEPTH`/`FOLDER`/`FILTER` vars replaced with locals; `find … | grep | sort -u` pipeline replaced with a zsh-native dedup loop using `:h` and an associative array; `$(date +%s)` → `${EPOCHSECONDS}` (no fork); `usage()` rewritten with `print_usage`.
* *[scripts/resurrect-repositories.rb]* Major refactor: all public functions renamed to private (`_find_git_repos_from_disk`, `_apply_filter`, `_generate_each`, etc.); `CliParser` integrated in place of inline `OptionParser`; `section_header`/`print_script_start`/`print_script_duration` calls added; `_verify_all` gains summary statistics (`discovered_count`/`common_repos`); resurrection loop gains per-repo `begin/rescue` error isolation with `successful_repos`/`failed_repos` tracking — failures are now reported rather than aborting the loop.
* *[.shellrc]* Fixed `${(j.:.)RUBYLIB_PATHS}` bad substitution error when sourced by non-zsh runtimes (e.g. direnv). Wrapped the `RUBYLIB` block in `is_zsh` guard; updated comment to explain the direnv/bash incompatibility.
* *[.shellrc]* Added `RUBYLIB` setup to point to `scripts/utilities/` so Ruby scripts can `require` shared utilities by name without `require_relative`.
* *[.aliases]* Refactored `regenerate_repo_aliases` into a single public function (removed separate `_generate_repo_aliases`): accepts optional `-f` flag to force-rebuild; always sources the cache at the end; prints progress only when `-f` is given. Renamed cache file from `repo-aliases.zsh` to `repo-aliases-cache.zsh` for consistency with other cache files.
* *[.aliases]* `resurrect_tracked_repos`: collect repo ancestor dirs once via `_collect_repo_ancestor_dirs` and share via `_SHARED_REPO_DIRS` across both `allow_all_direnv_configs` and `install_mise_versions` calls (avoids running the expensive `find` traversal twice, but otherwise fall back to `_collect_repo_ancestor_dirs` if that's not set.); call `regenerate_repo_aliases` at the end; unset `_SHARED_REPO_DIRS` when done.
* *[.aliases]* Moved `is_aliases_sourced` function definition to immediately after the re-source guard (before `source "${HOME}/.shellrc"`), mirroring the `is_shellrc_sourced` placement in `.shellrc`.
* *[.aliases]* Added GROUP 3 header clarification: `(Groups 1 and 2 are defined in .shellrc — bootstrap utilities and core predicates.)`.
* *[scripts/install-dotfiles.rb, scripts/resurrect-repositories.rb]* Added `$LOAD_PATH.unshift(File.join(__dir__, 'utilities'))` to both scripts — ensures shared utilities are loadable regardless of whether `RUBYLIB` is set (necessary during `FIRST_INSTALL` where the dotfiles repo is cloned after `.shellrc` is first sourced). Switched `require_relative 'utilities/logging'` → `require 'logging'` in both scripts.
* *[scripts/install-dotfiles.rb]* Replaced inline `OptionParser` block with `CliParser.parse` from the new shared `cli_parser` utility.
* *[scripts/utilities/cli_parser.rb, scripts/utilities/hash_ext.rb, scripts/utilities/path_utils.rb]* New shared Ruby utilities. `cli_parser` wraps `OptionParser` with standard error handling and `--help`; `hash_ext` extends `Hash` with `deep_sort`; `path_utils` exposes `extract_path_segment_at(folder, index)` extracts a path component by index (no subprocess fork).
* *[scripts/utilities/logging.rb]* Refactored `terminal_width` to avoid `||= begin...end` pattern (rufo formatter instability); updated usage comment from `require_relative` to `require`.
* *[scripts/utilities/string.rb]* `colorize` now suppresses color output when `$stdout` is not a TTY; tilde substitution applied inside `colorize` automatically (callers no longer pre-substitute). Color codes changed from plain integers (e.g. `31`) to composite SGR strings (e.g. `'0;31'`) to support bold/dim variants. Eight new color methods added; `pink` renamed to `purple`.
* *[scripts/utilities/file.rb]* Deleted — the `File.append` method it provided is no longer used anywhere in the codebase.
* *[scripts/software-updates-cron.sh]* Renamed `perform_update` → `_perform_update` (private convention). Replaced `[[ ${#array[@]} -gt 0 ]]` with `is_non_empty_array` in two places. Fixed stale `unset cutoff_epoch` → `unset cutoff_date`. Added `git restore-mtime`, `git maintenance register`, and `git maintenance start` steps for all tracked repos. Added `bat cache --build` step to keep the bat cache current after plugin changes. Removed the `ollama pull` block. Uses `_collect_repo_ancestor_dirs` / `_SHARED_REPO_DIRS` pattern to avoid duplicate `find` traversals. Sources `update_all_repos` and `status_all_repos` autoload scripts directly. Replace `home pull`, `oss upreb`, and `bcg` alias calls with direct equivalents (`run-all.sh`, `brew outdated --greedy`) — aliases are not expanded in non-interactive shells (cron).
* *[scripts/setup-login-item.sh]* Replaced `osascript | \grep -i` pipeline with zsh glob pattern match `${${(M)${(f)all_login_items}:#(#i)*${app_name}*}[1]}`.
* *[Brewfile]* Uncommented `shfmt` — now an explicit dependency.
* *[all eligible shell and Ruby scripts]* Reformatted using `shfmt` (shell/zsh) and `rufo` (Ruby) per `.editorconfig` rules.
* *[.shfmtignore]* New file. Excludes `.zshrc` and `cleanup-browser-profiles.sh` (unparseable zsh-only syntax), and `.shellrc` and `${ZDOTDIR}/.aliases` (`keep_padding` expands intentional one-liners).
* *[.shellrc]* In the `info/error/debug/warn` functions, do not print anything if its being called from within `direnv`. This is to suppress the noisy logs when cd'ing to different directories.
* *[scripts/install-dotfiles.rb]* `custom.git*` files now use mtime-based conflict resolution instead of always treating the destination as authoritative. On `FIRST_INSTALL` (env var set) the destination always wins (moved into repo, copied back). On subsequent runs, the newer file wins; source wins on a tie. `--force` bypasses mtime and always overwrites.
* *[files/--HOME--/.gitconfig]* Made all aliases scripts POSIX-compatible.
* *[files/--HOME--/custom.gitignore, files/--HOME--/custom.gitattributes, files/--PERSONAL_PROFILES_DIR--/custom.gitignore]* Header comments updated to document the mtime-based resolution rules and FIRST_INSTALL behaviour.
* *[.shellrc → .aliases]* Moved 8 functions out of `.shellrc` into `${ZDOTDIR}/.aliases` — reducing `.shellrc`'s curl-download payload and startup cost on a vanilla OS install.
* *[.shellrc]* `set_ssh_folder_permissions`: updated comment to document both reasons it stays in `.shellrc` — (1) vanilla OS pre-`install-dotfiles.rb` bootstrap; (2) bash-compat: called from `.envrc` files evaluated by direnv in a bash subshell (`${ZDOTDIR}/.aliases` cannot be sourced in bash).
* *[scripts/software-updates-cron.sh]* Added ERR trap: calls `error()` (which triggers `notify`) on unexpected failure. Added profiles repo size check to notify if 2 GB threshold is breached.
* *[files/--HOME--/.envrc, files/--PERSONAL_PROFILES_DIR--/.envrc]* Added ERR trap to both `.envrc` files. On any unexpected failure, `notify()` fires an osascript notification with the filename and line number — visible even when the terminal is not in focus.
* *[scripts/data/capture-prefs-denied-list.txt]* New file listing 44 domains that must never be exported/imported: device identity UUIDs, MDM enrollment tokens, Apple ID credentials, AirTag beacon MACs, CloudKit cache blobs, printer presets keyed to IP addresses, and ephemeral UI/OS-version state. This script now loads the denied-list into an associative array at startup; skips any allowed-listed domain that also appears in the denied-list with a `warn` message instead of silently exporting/importing machine-specific data.
* *[scripts/data/capture-prefs-allowed-list.txt]* Removed all 44 denied-listed domains from the allowed-list.
* *[files/--HOME--/.aliases]* `find_and_append_prefs`: checks each discovered domain against the denied-list before appending to the allowed-list; prints a `warn` and skips rather than adding a denied-listed domain.
* *[files/--HOME--/.aliases]* `recron` now reads from the existing `${PERSONAL_CONFIGS_DIR}/crontab.txt` instead of regenerating it from a hardcoded template every time. `_create_crontab` is now a bootstrap-only seed — called only when `crontab.txt` does not exist yet (vanilla OS scenario).
* *[files/--HOME--/.shellrc]* `notify` now strips ANSI escape codes from the message before passing to `osascript`, preventing raw escape sequences from appearing as literal characters in macOS notifications. Uses inline zsh parameter expansion (`(S)` flag + extendedglob) instead of a `sed` subshell — avoids ERR trap inheritance into `$(...)` subshells where shell functions like `current_timestamp` are unavailable. Uses `setopt local_options extendedglob` to ensure `##` works correctly in non-interactive shells (cron) where `extendedglob` is off by default.
* *[files/--HOME--/.gitconfig]* `git cc`: accept `--expire=<when>` to override the reflog expiry (default remains `1.week.ago`). Uses `--expire=` flag style (matching `git reflog expire`'s own interface) so the zsh autoload passes it through `switches` with zero extra code. Examples: `git cc --expire=now`, `git cc --expire=3.days.ago`.
* *[files/--HOME--/.gitconfig]* `git rfc`: rewrote as a `!f()` shell function; uses `git for-each-ref` to enumerate `refs/heads`, `refs/remotes` explicitly instead of `--all`, so `refs/stash` is never expired and stashes are preserved. `refs/tags` excluded — tags have no reflogs.
* *[files/--HOME--/.gitconfig]* `git cc`: replaced `--all` in `reflog expire` with an explicit `git for-each-ref` enumeration of `refs/heads`, `refs/remotes` only — stashes preserved, tags excluded to avoid "reflog could not be found" errors on shallow clones.
* *[files/--HOME--/.gitconfig]* `git sci`: replaced locale-dependent `grep "to unstage"` staging detection with `git diff --cached --quiet` — robust across all git locales.
* *[files/--HOME--/.gitconfig]* `git relative-path`: fixed broken `git root` reference (alias never existed) and corrected path resolution to use `realpath` + `git rev-parse --show-toplevel` with proper absolute-path stripping. The old implementation was silently producing wrong output.
* *[files/--HOME--/.gitconfig]* `git fo`: removed redundant `--all` and `--tags` flags — `fetch.all=true`, `fetch.prune=true`, and `fetch.pruneTags=true` in config make plain `git fetch` equivalent.
* *[files/--HOME--/.gitconfig]* `git se`: added `-z`/`-0` to `rev-list`/`xargs` pipeline for null-safe handling of filenames containing spaces.
* *[files/--HOME--/.gitconfig]* `git standup`: now defaults author to `git config user.name` when called with no argument.
* *[files/--HOME--/.gitconfig]* `git rpo`: added comment noting it is a no-op after any fetch due to `fetch.prune=true`, but remains useful as an explicit one-shot command.
* *[files/--XDG_CONFIG_HOME--/zsh/cc]* Updated header documentation to reflect `--expire` flag, default behaviour, `--stale-fix`, and `--dry-run` example.
* *[.github/instructions/shell-scripting.instructions.md, .github/copilot-instructions.md]* Sharpened `shfmt` formatting rules: added explicit "check `.shfmtignore` first" directive, concrete before/after example of the `while true; do ...; done` one-liner corruption bug, and explanation that running `shfmt` on an excluded file corrupts intentional one-liners with no inline suppression escape.
* *[.shellrc]* `info` and `success` are now suppressed when `DIRENV_DIR` is set (i.e. running inside a direnv subshell evaluating an `.envrc`). `warn` and `error` always print. Cron jobs, CI, and interactive shells are unaffected. This silences routine `.envrc` log output from direnv without losing actionable messages.
* *[scripts/fresh-install-of-osx.sh]* Added `set -E` immediately after `set -euo pipefail` so the existing `_cleanup_and_exit` ERR trap is inherited by all helper functions defined in the file — previously a failure inside a helper would not trigger the trap.
* *[scripts/fresh-install-of-osx.sh]* Fixed dead `$?` check after `brew bundle`. Uncommented `resurrect_tracked_repos` (now runs automatically, synchronously, before `allow_all_direnv_configs` and `install_mise_versions` so repos exist before those sweep). DNS fallback changed from `8.8.8.8` to `1.1.1.1`.
* *[.github/copilot-instructions.md]* `custom.git*` exception block rewritten with FIRST_INSTALL / mtime resolution rules. `.shellrc` vs `${ZDOTDIR}/.aliases` decision rule rewritten: clarifies the `install-dotfiles.rb` boundary, bash-compat reason for `.shellrc` retention, and lists zsh-autoload functions as `${ZDOTDIR}/.aliases` candidates.
* *[.github/instructions/git-config.instructions.md, Extras.md]* `custom.git*` handling descriptions updated to reflect mtime-based resolution rules.
* *[files/--ZDOTDIR--/.zsh_plugins.txt, files/--ZDOTDIR--/.zsh_plugins.zsh]* Un-deferred `fast-syntax-highlighting`, `zsh-autosuggestions`, and `zsh-history-substring-search`. `kind:defer` uses `zle -F` but reschedules itself when `PENDING > 0` (bytes already in the TTY buffer) — a fast typist beats the idle window and gets no highlighting, no suggestions, and non-functional Up/Down arrow on their first command. These three plugins directly affect the live typing experience and must be synchronous. Alias-only and cosmetic plugins (`eza`, `git`, `termsupport`, `iterm2`, `sudo`, `zbell`) remain deferred. Updated deferral policy comment to document the `PENDING` race condition and the deliberate tradeoff.
* *[files/--XDG_CONFIG_HOME--/zsh/update_all_repos, status_all_repos, st, pull, push, upreb, count, cc]* Fixed `zsh_eval_context` self-invocation guard from `*:file*` to `*file*`. When sourced in a `zsh -c` context (as in the cron script), `zsh_eval_context` is `cmdarg file` (space-separated, not colon-separated), so `*:file*` did not match — causing the function to auto-execute on `source`, then execute again on the explicit call (double-run). `*file*` matches both `toplevel:shfunc:file` (sourced from a script) and `cmdarg file` (sourced in `zsh -c`).
* *[files/--HOME--/.shellrc]* Renamed `notify` → `_dotfiles_notify` to avoid collision with system/plugin commands (e.g. mise's `command_not_found_handler`) that return 127 and trigger the ERR trap in cron. Updated all call sites in `.shellrc`, `.envrc` files, and `software-updates-cron.sh`.
* *[files/--HOME--/.shellrc]* `success`, `info`, `warn`, `debug`: replaced `is_non_zero_string ... || echo` with `if ! is_non_zero_string ...; then echo; fi` — the bare `||` pattern caused `is_non_zero_string` returning 1 (outside direnv) to fire the ERR trap in any caller running under `set -e`.
* *[files/--XDG_CONFIG_HOME--/zsh/st, update_all_repos, status_all_repos, pull, push, upreb, count, cc]* Added `|| true` to the `compdef` registration guard in all autoload scripts. `(($+functions[compdef]))` exits 1 when `compdef` is not yet defined (non-interactive shells, cron, pre-`compinit`), firing the ERR trap in any script that sources these files.
* *[files/--HOME--/.shellrc]* `_dotfiles_notify`: use `[[ -x '/usr/bin/osascript' ]]` instead of `command_exists` — more precise (won't match a function/alias named `osascript`) and correct for a fixed system binary path.
* *[files/--ZDOTDIR--/.zshrc, files/--HOME--/.aliases, scripts/wait-editor]* Fixed `crontab -e` (and tools like `visudo`, `fc`) not blocking for GUI editors. `EDITOR` is always `'wait-editor'` — a thin wrapper that re-execs `${GIT_EDITOR}` via POSIX word-splitting so `--wait` flags are passed correctly. `GIT_EDITOR` holds the full editor invocation (e.g. `'zed --wait'`, or `'vi'` for SSH). The SSH/local if-else in `.zshrc` collapsed into a single loop with a per-context preferred-editors list. `VISUAL` is not set — legacy concept, every modern tool falls back to `EDITOR`. Removed now-redundant `${EDITOR%% *}` stripping in `${ZDOTDIR}/.aliases`.
* *[files/--ZDOTDIR--/.zshrc]* Added `ZSH_AUTOSUGGEST_USE_ASYNC=1`, `ZSH_AUTOSUGGEST_MANUAL_REBIND=1`, `ZSH_AUTOSUGGEST_BUFFER_MAX_SIZE=20` before the antidote bundle load. Async mode fetches suggestions in a background process so ZLE never blocks on history lookups. Manual rebind skips the full ZLE widget re-wrap that autosuggestions performs on every `precmd` (~10–20ms per prompt). Buffer max size skips suggestion lookups for long command lines.
* *[files/--ZDOTDIR--/.zshrc]* Changed `ZSH_AUTOSUGGEST_STRATEGY` from `(history completion)` to `(history)` and added `ZSH_AUTOSUGGEST_HISTORY_IGNORE="?(#c100,)"`. The `completion` strategy spawns a `zpty` on every suggestion request (~10–30ms overhead); history alone covers the vast majority of useful suggestions. The ignore pattern skips history entries >100 chars, reducing regex matching cost on large history files.
* *[files/--HOME--/.gitconfig]* `git cc` and `git rfc`: removed `refs/tags` from `git for-each-ref` enumeration passed to `git reflog expire`. Tags have no reflogs (especially in shallow clones such as antidote cache repos), causing "reflog could not be found" errors for every tag. Only `refs/heads` and `refs/remotes` are valid reflog targets.
* *[files/--ZDOTDIR--/.zshrc]* Fixed silent bug: `list-suffixeszstyle` on one line (missing newline typo) meant both `list-suffixes` and `expand prefix suffix` completion styles were never set. Split into two separate `zstyle` calls.
* *[files/--ZDOTDIR--/.zshrc]* Removed three `compctl` (old pre-compsys zsh 2.x) calls and the `man_glob()` helper they depended on. `compctl -k hosts` referenced an undefined `${hosts}` array; all three calls conflicted silently with compsys `_ssh`/`_man` completers from `zsh-completions`.
* *[files/--ZDOTDIR--/.zsh_plugins.txt, files/--ZDOTDIR--/.zsh_plugins.zsh]* Deferred 6 additional plugins via `kind:defer` to reduce synchronous startup work: `lib/termsupport.zsh` (terminal title/CWD hooks — cosmetic), `plugins/eza` (aliases only), `plugins/git` (heaviest plugin at 431 lines, aliases only), `plugins/iterm2` (shell integration hooks — cosmetic), `plugins/sudo` (ESC-ESC key binding), `plugins/zbell` (long-command bell hooks). Cannot defer: `lib/functions.zsh`, `lib/completion.zsh`, `lib/correction.zsh`, `lib/key-bindings.zsh`, `lib/misc.zsh`, `zsh-completions`, `plugins/direnv`.
* *[files/--ZDOTDIR--/.zshrc]* Added `ensure_dir_exists "${XDG_CACHE_HOME}"` before the first cache write. When `delete_caches` removes `~/.cache`, all subsequent `>|` cache-write redirections failed silently — the `brew shellenv` cache was never written, so `fpath` never received `${HOMEBREW_PREFIX}/share/zsh/site-functions`, breaking brew completions and antidote plugins on the next shell start.
* *[files/--ZDOTDIR--/.zlogin]* Moved `find_in_folder_and_recompile "${XDG_CACHE_HOME}"` into the disowned background block. The mtime sentinel never actually prevented the `find` scan: `.zshrc` always writes cache files before `.zlogin` runs, so the sentinel's `-nt` check always failed and `find` ran synchronously on every login shell.
* *[personal/dev/configs/crontab.txt, files/--HOME--/.aliases]* Expanded crontab `PATH` to include `/usr/local/bin`, `/usr/sbin`, `/sbin`, `${PERSONAL_BIN_DIR}`, and `${DOTFILES_DIR}/scripts` — previously only `/opt/homebrew/bin:/usr/bin:/bin`, causing `run-all.sh`, `capture-prefs.sh`, `regenerate_repo_aliases`, and standard utilities to be not found in cron.
* *[personal/dev/configs/crontab.txt, files/--HOME--/.aliases]* Fixed `run-all.sh` and `capture-prefs.sh` not found in cron despite correct PATH. Crontab treats `#` as part of a value on assignment lines, so an inline comment was appended to the last PATH directory name, making it invalid. Moved the explanation to a standalone comment line above the `PATH=` assignment.
* *[scripts/software-updates-cron.sh]* Removed `load_zsh_configs` call — it sourced `.zshrc` which activated mise and installed `command_not_found_handler`. That handler returned 127 in the non-interactive cron environment, firing the ERR trap. The script only needs `${ZDOTDIR}/.aliases`.
* *[personal/dev/configs/crontab.txt, files/--HOME--/.aliases]* Fixed cron invocation: changed from `chronic /opt/homebrew/bin/zsh script.sh 2>&1 | tee` (tee outside chronic's scope — log never written on success) to `chronic /opt/homebrew/bin/zsh -c 'zsh script.sh 2>&1 | tee'` so chronic wraps the full pipeline.
* *[scripts/software-updates-cron.sh]* Added `setopt LOCAL_TRAPS` inside `main()` and moved ERR trap setup there, so the trap is scoped to `main` and not inherited into called functions.
* *[scripts/software-updates-cron.sh]* Consolidated macOS notifications: removed the mid-run outdated notification (immediately replaced by the final "done" notification). The final notification now includes the comma-separated outdated package list when present.
* *[.github/instructions/shell-scripting.instructions.md, .github/copilot-instructions.md, .github/instructions/git-config.instructions.md]* Updated docs: `zsh_eval_context` guard (`*file*`), `compdef` `|| true` guard, and `git cc`/`git rfc` `refs/tags` exclusion rule.
* *[all shell script]* Removed all redundant `unset` calls on `local` variables — `local` variables auto-clean on function return, so `unset` inside the same function is always a no-op.

#### Adopting these changes

* Rebase from upstream, resolve conflicts, and then run in any open terminal:

  ```zsh
  cp ${DOTFILES_DIR}/files/--HOME--/custom.gitattributes ${HOME}/.gitattributes
  cp ${DOTFILES_DIR}/files/--HOME--/custom.gitignore ${HOME}/.gitignore
  install-dotfiles.rb
  ```

* Run `delete_caches` to clear any stale `.zwc` bytecode and cached shell environment files.
* Quit and restart the Terminal application.

---

### 3.0-18

* *[.zshrc]* Replaced **Oh My Zsh** with **antidote** as the plugin manager. A pre-generated static bundle (`${ZDOTDIR}/.zsh_plugins.zsh`) is checked into the home repo and sourced directly — antidote itself does not need to be installed for the shell to start. The antidote formula (installed via `brew`) and sourced at shell startup is only required for `antidote update` / `antidote bundle` to refresh plugin sources.
* *[.zshrc]* Removed all Oh My Zsh bootstrap variables (`ZSH`, `ZSH_CUSTOM`, `ZSH_THEME`, `ZSH_DISABLE_COMPFIX`, `zstyle ':omz:update' ...`, `plugins=(...)`) and the `source "${ZSH}/oh-my-zsh.sh"` call. `compinit -C` is now called explicitly (no longer delegated to OMZ). Stale alias/comment block referencing OMZ examples removed.
* *[.zshrc]* `mise activate zsh` is now cached — output written to `${XDG_CACHE_HOME}/mise-activate-cache.zsh` keyed on the mise binary mtime, regenerated only when mise itself is updated. The OMZ `mise` plugin was removed because it referenced `${ZSH_CACHE_DIR}` (undefined without OMZ), which caused a "no such file or directory: /completions/_mise" error on every shell start.
* *[.zshrc]* Added `typeset +x FPATH fpath cdpath CDPATH` after the dedup pass — `FPATH` and `CDPATH` must never be exported. Both are zsh-internal variables (autoload search path and `cd` search path respectively). Exporting them causes their contents to leak into the macOS launchd user-session environment, where they persist across iTerm2 restarts and are inherited by every new shell before any rc file runs. Symptoms: `zsh -f -c 'echo ${FPATH}'` showed stale `~/.oh-my-zsh/...` paths even after `~/.oh-my-zsh` was deleted. All other `*path` vars on that line (`PATH`, `MANPATH`, `INFOPATH`, `CPPFLAGS`, `LDFLAGS`, `PKG_CONFIG_PATH`) are intentionally exported — child processes need them.
* *[.zshrc]* `compinit` refactored to use `-C` (skip `compaudit` scan) when the dump file already exists, saving ~11ms per startup. Wrapped in an anonymous function so `autoload -Uz compinit` does not pollute the global function table. `ZSH_COMPDUMP` moved to `${XDG_CACHE_HOME}/zcompdump` to keep `${HOME}` clean.
* *[.zshrc]* Starship prompt initialisation cached to `${XDG_CACHE_HOME}/starship-init-cache.zsh`, keyed on the starship binary mtime — avoids forking `starship init zsh` on every shell start. `${commands[starship]}` used instead of `$(command -v starship)` (O(1) zsh hash lookup, no fork). Note: sourcing via a `precmd` hook was attempted but causes `setopt promptsubst` (emitted by starship's init) to be scoped to the hook function, leaving `PROMPT` as an unexpanded literal after the first command — the cache is therefore sourced directly at startup.
* *[.zshrc]* `autoload -Uz colors && colors` removed — none of the active plugins use `${fg}`/`${bg}`/`${color}` from the zsh `colors` function; own color variables are defined as `$'\e[...'` literals in `.shellrc`.
* *[.zshrc]* `$(extract_first_word "${editor}")` in the preferred-editor detection loop replaced with `${editor%% *}` (inline parameter expansion, no subshell).
* *[.zshrc]* Fixed bug in autoload loop: `autoload -Uz "${func_file}"` → `autoload -Uz "${func_file:t}"`. Without `:t` (basename), `autoload` registers the function under its full path (e.g. `/path/to/myfunc`) which can never be invoked by short name.
* *[.zlogin]* `recompile_zsh_scripts` now removes `.zwc.old` before and after calling `zrecompile -pq` — `zrecompile` moves the existing `.zwc` to `.zwc.old` before writing the new one; if `zcompile` fails mid-write the backup is left behind indefinitely. Cleanup is unconditional so stale backups never accumulate.
* *[.shellrc]* Added `export ANTIDOTE_HOME`, `ANTIDOTE_ZSH`, and `ANTIDOTE_PLUGIN_ZSH` — set early (before `antidote.zsh` is sourced) so they are available in `.zlogin` and other contexts. `ANTIDOTE_HOME` mirrors antidote's own platform defaults: `~/Library/Caches/antidote` on macOS, `${XDG_CACHE_HOME}/antidote` on Linux.
* *[.zsh_plugins.txt]* **New file** — canonical antidote plugin list, replacing the old `plugins=(...)` array in `.zshrc`. Loads selected OMZ lib files, OMZ plugins and third-party plugins.
* *[Brewfile]* Added `antidote` to the base-configs section (installed on every machine, including `FIRST_INSTALL`). Replaced `diff-so-fancy` with `delta` as the diff/pager tool. Replaced `jq` with `jaq` (a faster Rust reimplementation). Commented out `codeql` cask.
* *[scripts/fresh-install-of-osx.sh]* Replaced `install_oh_my_zsh_and_custom_plugins` (curl install + three `git clone` calls for custom plugins) with a call to `update_antidote_and_regenerate_plugin_bundle` placed after `homebrew` is installed.
* *[scripts/post-brew-install.sh]* Added antidote update and bundle regeneration step by invoking `update_antidote_and_regenerate_plugin_bundle` on every `brew bundle` / `bupc` run, keeping the bundle in sync after antidote itself is installed or upgraded.
* *[scripts/software-updates-cron.sh]* Replaced `omz update` with the equivalent antidote update function `update_antidote_and_regenerate_plugin_bundle`.

#### Adopting these changes

* Rebase from upstream, resolve conflicts, and then proceed with the following steps in any open terminal:

   ```zsh
   cp ${DOTFILES_DIR}/files/--HOME--/custom.gitignore ${HOME}/.gitignore
   rm -rf "${HOME}/.oh-my-zsh"
   install-dotfiles.rb                                                              # Symlink .zsh_plugins.txt and .zsh_plugins.zsh into ${ZDOTDIR}
   brew install antidote                                                            # Install antidote (a zsh script, not a binary)
   source "${HOMEBREW_PREFIX}/opt/antidote/share/antidote/antidote.zsh"             # Load the antidote function into the current shell
   antidote bundle < "${ZDOTDIR}/.zsh_plugins.txt" > "${ZDOTDIR}/.zsh_plugins.zsh"  # Generate the static plugin bundle
   launchctl unsetenv FPATH                                                         # One-time flush of the stale FPATH from the launchd user environment
   delete_caches                                                                    # Clear stale .zwc bytecode and all generated cache files to pick up the typeset +x change
   ```

* Quit and restart the Terminal application (a full restart is required — sourcing in-place leaves old OMZ functions in memory).

---

### 3.0-17

* *[files/--HOME--/.p10k.zsh (deleted), files/--XDG_CONFIG_HOME--/starship.toml (new), files/--HOME--/Brewfile, files/--ZDOTDIR--/.zshrc]* Replaced **powerlevel10k** with **Starship** as the prompt engine. Deleted `.p10k.zsh` and the OMZ p10k instant-prompt setup from `.zshrc`; added `starship.toml`; replaced `tap 'romkatv/powerlevel10k'` and `brew 'powerlevel10k'` with `brew 'starship'` in the Brewfile.

#### Adopting these changes

* Rebase from upstream, resolve conflicts, and then run in any open terminal:

  ```zsh
  cp ${DOTFILES_DIR}/files/--HOME--/custom.gitignore ${HOME}/.gitignore
  install-dotfiles.rb
  rm -f "${HOME}/.p10k.zsh"      # remove dangling symlink — source deleted from repo
  brew install starship
  delete_caches
  ```

* Quit and restart the Terminal application.

---

### 3.0.16

* *[fresh-install-of-osx.sh]* Fixed issue where this script was failing silently on the first run on a vanilla OS (root cause: curl timeout within homebrew while downloading installables). Replaced the `HOMEBREW_BASE_INSTALL` variable with `FIRST_INSTALL` and added a guard which disables the ERR trap during brew operations, forces re-download of `.shellrc`, sets a long curl timeout (`--max-time 3600`), splits `brew bundle` into separate tap/formula/cask passes for better isolation and resilience, and restores the trap + unsets the extra curl args afterwards.
* *[Brewfile]* Renamed the early-exit guard from `HOMEBREW_BASE_INSTALL` to `FIRST_INSTALL` for consistency.
* *[software-updates-cron.sh]* Prune Zen session-backup files older than 7 days from the browser-profiles repo (works with both macOS BSD and GNU `date`).
* *[.shellrc]* Added TODO comments in `clone_repo_into` for future reftable support once p10k resolves the `vcs_info` incompatibility, including a HEAD-fixup snippet for post-move repos.
* *[.gitconfig, custom.gitignore, custom.gitattributes, recreate-repo.sh]* Git performance tuning and ignore/attribute reorganisation.
* *[.gitconfig]* Tuned git performance settings: set `core.autocrlf=false`, increased `core.compression` and `pack.compression` to 9, raised `pack.deltaCacheSize` to 2047m and `pack.windowMemory` to 1g, enabled `pack.useDeltaBaseOffset`, added `fetch.negotiationAlgorithm=skipping`, `http.version=HTTP/2`, `protocol.version=2`, and `repack.packKeptObjects=false` / `repack.useDeltaBaseOffset=true` for faster and smaller pack operations.
* *[.gitconfig]* Added `init.defaultRefFormat=reftable` as a commented-out TODO pending p10k support.
* *[custom.gitattributes]* Added explicit `eol=lf` enforcement via `* text=auto`; added binary markers for common image, font, and byte-compiled extensions (`*.png`, `*.jpg`, `*.woff*`, `*.ttf`, `*.pyc`, `*.zwc*`, etc.) so git never mangles them.
* *[custom.gitignore (home)]* Major reorganisation: grouped all ignore rules under labelled section headers (OS, shell history, caches, build tools, IDE, AI tools, XDG config, SSH, home directories, dev workspace, misc app data, symlinked dotfiles, negations); added new entries for opencode auto-generated files, Zed conversations/themes, GitHub Copilot, Gemini/Qwen/Safety AI tools, and various other tools.
* *[custom.gitignore (profiles)]* Full rewrite with labelled sections; consolidated browser-profile ignore rules across all `*Profile` dirs (lock files, caches, crash artefacts, telemetry, security state, network/SW state, runtime DBs); added detailed per-browser sections for Firefox, Zen, Thunderbird, and Chrome Beta with explicit comments on what is intentionally tracked.
* *[.shellrc]* Added TODO comments in `clone_repo_into` for future reftable support; added logic to fix the `.git/HEAD` file after reftable clone-via-move.
* *[recreate-repo.sh]* Added TODO comment for future `git init --ref-format=reftable` support.
* *[software-updates-cron.sh]* Added a new step to prune tracked Zen session backup files older than 7 days from the browser-profiles repo (compatible with both macOS BSD and GNU `date`).
* *[.shellrc]* Added `step_start`, `step_end`, and `step_timing_init` helper functions for per-step and total elapsed time reporting in scripts.
* *[fresh-install-of-osx.sh, software-updates-cron.sh]* Instrumented all major steps with `step_start`/`step_end` calls for granular timing output. Also initialise `_SCRIPT_START_TIME` explicitly so timing is accurate before `.shellrc` is sourced.
* *[Brewfile]* Enabled `cairo`, `gnu-tar`, `mercurial`, and `sccache` (previously commented out) for zen-browser development.
* *[.zshrc]* Added `gnu-tar` to the list of keg-only Homebrew packages that override macOS defaults. Removed the `git_scripts` path addition.
* *[.envrc (profiles)]* Temporarily disabled natsumi-browser cloning as a trial. Removed `timeout` wrapper from `add-upstream-git-config.sh` call.
* *[software-updates-cron.sh]* Temporarily disabled natsumi codebase update block as a trial.
* *[Brewfile]* Added `Mechvibes` since Haptyk turned out to be payware after some days. Removed `Haptyk` from `capture-prefs-domains.txt` and added `Mechvibes`.
* *[GettingStarted.md]* Updated bootstrap one-liner to use `FIRST_INSTALL` instead of the old `HOMEBREW_BASE_INSTALL` variable name.
* *[.shellrc]* Added `ServerAliveInterval=10` and `ServerAliveCountMax=3` SSH options to the `submodule update` call in `clone_repo_into` to prevent silent hangs on flaky connections.
* *[.aliases]* Updated `grep`/`fgrep`/`egrep` aliases: removed VCS dirs from `--exclude-dir` (since Homebrew `grep` handles them natively) and added `*.zwc*` / `.*.zwc*` to `--exclude` patterns. Removed `--all` flag from `bupc`'s `brew bundle` call. Added `allow_all_direnv_configs` and `install_mise_versions` calls inside `resurrect_tracked_repos`.
* *[.zshrc]* Refactored `use_homebrew_installation_for` to accept a package name (e.g. `curl`) instead of a full path; the function now derives the path internally via `${HOMEBREW_PREFIX}/opt/${1}`. Added `grep` to the keg-only packages loop. Added explicit `prepend_to_path_if_dir_exists` calls for `${HOMEBREW_PREFIX}/bin` and `${HOMEBREW_PREFIX}/sbin`.
* *[mise/config.toml]* Enabled `experimental = true` for mise.
* *[zed/settings.json]* Enabled thinking mode (`enable_thinking = true`) and set `effort = "high"` for the default Zed AI model.

#### Adopting these changes

* Rebase from upstream, resolve conflicts, and then proceed with the following steps:

  ```zsh
  cp "${DOTFILES_DIR}/files/--HOME--/custom.gitattributes" "${HOME}/.gitattributes"
  cp "${DOTFILES_DIR}/files/--HOME--/custom.gitignore" "${HOME}/.gitignore"
  "${DOTFILES_DIR}/scripts/install-dotfiles.rb"
  ```

* Quit and restart the Terminal application.

---

### 3.0.15

* *[scripts]* AI-based refactoring of shell scripts and ruby scripts to remove redundant scripting issues like unnecessary `local`/`unset` declarations.
* *[.curlrc, .envrc, .gitconfig, .iex.exs, .profile, .zlogin, .zshrc]* General cleanup and minor improvements across dotfiles.
* *[zsh scripts]* Refactored `cc`, `count`, `pull`, `push`, `st`, `status_all_repos`, `update_all_repos`, and `upreb` scripts.
* *[.eclintignore, .editorconfig]* Added editor config and eclint ignore files for consistent code style enforcement.
* *[add-upstream-git-config.sh, .shellrc] Potential fix for `direnv allow` hanging when run in the `${PERSONAL_PROFILES_DIR}` folder by ensuring that the git config is properly set up for that folder.
* *[.gitconfig]* Added new alias `default-branch` to get the default branch of a git repository.

#### Adopting these changes

* Rebase from upstream, resolve conflicts, and then proceed with the following steps:

  ```zsh
  cp "${DOTFILES_DIR}/files/--HOME--/custom.gitignore" "${HOME}/.gitignore"
  "${DOTFILES_DIR}/scripts/install-dotfiles.rb"
  ```

* Quit and restart the Terminal application.

---

### 3.0.14

* *[Brewfile]* Replaced `Ice` with `Thaw`.

---

### 3.0.13

* *[Brewfile]* Added `Dockdoor`, `flux-markdown`, `dbeaver` and `codeql` to the Brewfile and captured their preferences for backup.
* *[.aliases]* The dynamically generated aliases for the git repositories found under the `${PROJECTS_BASE_DIR}` will now enable more fine-grained control. To find out what all aliases have been setup on your machine, you can run `alias | \grep rug`.

#### Adopting these changes

* Rebase from upstream, resolve conflicts, and then proceed with the following steps:

  ```zsh
  cp "${DOTFILES_DIR}/files/--HOME--/custom.gitignore" "${HOME}/.gitignore"
  source "${ZDOTDIR}/.aliases"
  "${DOTFILES_DIR}/scripts/install-dotfiles.rb"
  ```

* Quit and restart the Terminal application.

---

### 3.0.12

* *[.aliases]* New alias for `mkdir` that will create the directory and its parent directories if they don't exist.

---

### 3.0.11

* *[.aliases]* `recron` will now generate the default crontab file and then register it with the system's `crontab` command.
* *[Brewfile]* Added `mole` instead of `pearcleaner` for a cli-based tool to clean disk space.
* Custom git-related zsh scripts in `${XDG_CONFIG_HOME}/zsh/` now properly handle git switches passed to them.
* Added `direnv` configuration file.

#### Adopting these changes

* Rebase from upstream, resolve conflicts, and then proceed with the following steps:

  ```zsh
  cp "${DOTFILES_DIR}/files/--HOME--/custom.gitignore" "${HOME}/.gitignore"
  source "${HOME}/.shellrc"
  source "${ZDOTDIR}/.aliases"
  "${DOTFILES_DIR}/scripts/install-dotfiles.rb"
  recron
  crontab -l # should now show the crontab with the software updates cron job
  ```

* Quit and restart the Terminal application.

---

### 3.0.10

* *[install-dotfiles.rb]* Now handles the case where there's no env var substitution needed in the file's relative path, in which case, the file is treated as needing to be processed from the machine's root directory.
* Use `git restore` instead of `git checkout` to restore files.

---

### 3.0.9

* Fixed issues when running `install-dotfiles.rb` script on a vanilla macos with ruby 2.6 and optimized it for better performance.
* Fixed all shell scripts using claude-sonnet for better readability and maintainability.

#### Adopting these changes

* Rebase from upstream, resolve conflicts, and then proceed with the following steps:

  ```zsh
  rm -rf "${XDG_CONFIG_HOME}/zsh"
  "${DOTFILES_DIR}/scripts/install-dotfiles.rb"
  ```
* Quit and restart the Terminal application.

---

### 3.0.8

* *[Brewfile]* Added opencode for terminal-based free/OSS AI assistant.
* *[Brewfile]* Removed AlDente since its built into Tahoe now.
* *[Brewfile]* Removed Brave browser since I will use Chrome if needed.
* *[install-dotfiles.rb]* Use `SSH_CONFIGS_DIR` environment variable for ssh config directory.

---

### 3.0.7

* Moved `files/--HOME--/.ssh/global_config` file to `files/--SSH_CONFIGS_DIR--/` to make use of the correct ssh folder location if it was customized.
* mise will default to using pre-compiled ruby binaries if available.
* *[Brewfile]* Install `keyclu` and `drawio` apps and captured their preferences for backup.

---

### 3.0.6

* *[osx-defaults.sh]* Fix syntax issue.
* Remove redundant lines in multiple shell scripts.
* *[Brewfile]* Remove `unquarantine` flag in Brewfile since its no longer supported.

---

### 3.0.5

* *[install-dotfiles.rb]* and *[run-all.sh]* Added support for running in 'dry-run' mode and printing the summary.
* *[software-updates-cron.sh]* Removed pruning of mise-installed software since that doesn't work with the latest version of mise.

---

### 3.0.4

* *[Brewfile]* Replaced 'Raycast' with 'Sol' (https://github.com/ospfranco/sol) - lightweight, FOSS, faster.
* *[Brewfile]* Added 'Shortcat' (https://github.com/shortcatapp/shortcat) for faster and more efficient keyboard shortcuts.
* *[resurrect-repositories.rb]* Support for ruby 2.6 (default ruby in macos 26 Tahoe): added 'pathname' to require list.

---

### 3.0.3

* Revamped the documentations to improve clarity, readability and adoptability.

---

### 3.0.2

* *[run-all.sh]* Renamed the script to follow the naming convention (using hyphen instead of underscore) for all shell scripts.
* Replaced the `HOME` env var with the tilde (~) to represent the home directory when printing so as to reduce the amount of text being displayed on the console.

#### Adopting these changes

* Rebase from upstream, resolve conflicts, and then proceed with the following steps:

  ```zsh
  cp "${DOTFILES_DIR}/files/--HOME--/custom.gitignore" "${HOME}/.gitignore"
  source "${HOME}/.shellrc"
  source "${ZDOTDIR}/.aliases"
  "${DOTFILES_DIR}/scripts/install-dotfiles.rb"
  ```
* Quit and restart the Terminal application.

---

### 3.0.1

* *[install-dotfiles.rb]* Optimized the installation script for performance.
* Introduced `qwen-code` and `claude-code`. (settled on qwen-code)

---

### 3.0.0

* Squashed all commits into a single commit.
* Tested on a fresh vanilla macos (26.2) machine.

#### Adopting these changes

* Quit all browsers completely
* Rebase from upstream, resolve conflicts, and then proceed with the following steps:

  ```zsh
  git tag -d 1.0
  git tag -d 2.0
  mv "${HOME}/.dotfiles" "${XDG_CONFIG_HOME}/dotfiles"
  mv "${HOME}/personal/${USERNAME}/profiles" "${HOME}/personal/${USERNAME}/browser-profiles"
  source "${XDG_CONFIG_HOME}/dotfiles/files/--HOME--/.shellrc"
  cp "${XDG_CONFIG_HOME}/dotfiles/files/--HOME--/custom.gitignore" "${HOME}/.gitignore"
  "${XDG_CONFIG_HOME}/dotfiles/scripts/install-dotfiles.rb"
  allow_all_direnv_configs
  ```

* Quit and restart the Terminal application.

---

### 2.0.47

* *[.aliases] Extract `restore_cron` function to remove some duplication.
* *[fresh-install-of-osx.sh]* Removed resurrecting all tracked repos to save time while re-imaging/setting up the laptop.
* *[osx-defaults.sh]* Turned off spotlight indexing for all volumes.

#### Adopting these changes

* Rebase from upstream, resolve conflicts.
* *Quit and restart your Terminal application* for these changes to take effect.

---

### 2.0.46

* Moved processing of the natsumi browser extension into the `.envrc` file so that `direnv` will take care of it automatically. This also handles cases where a new browser is installed after the first time setup.
* Moved resurrecting of tracked repos to the end after the import of preferences and setting up the cron job since it takes a long time and should not block the import process.

---

### 2.0.45

* Added a new script `run-all.sh` to run any unix command in matched git repos.
* *[fresh-install-of-osx.sh]* Removed cloning of the `git_scripts` repo since the `run-all.sh` script has now been moved into this repo.
* *[.shellrc]* Replaced function `dir_has_children` with `is_dir_empty` which checks if a directory is empty.
* *[.zlogin]* Recompile scripts in the foreground since running in the background results in silent failures.
* *[.aliases]* Added a new alias `resurrect_tracked_repos` to resurrect all tracked repositories.
* Renamed `FIRST_INSTALL` to `DEBUG` to better reflect the functionality.

---

### 2.0.44

* Updated documentation to include the setup of the cronjobs.

---

### 2.0.43

* Added a new function `is_shellrc_sourced` to check if the shellrc file is sourced.
* Changed all shell scripts to use single quotes where possible to ensure that we don't accidentally expand variables or execute commands.
* *[osx-defaults.sh]* Converted to a zsh script.

---

### 2.0.42

* Changed all shell scripts to use switches instead of positional arguments for more intuitive usage.
* Removed the use of colors if there's no terminal (for eg for cron jobs).
* Removed `boring-notch` cask since it was causing issues when installing on a fresh vanilla os.

---

### 2.0.41

* Adopted Zed as the default editor and removed VSCodium.
* Miscellaneous fixes and improvements to shell scripts.
* Cleanup documentation.

#### Adopting these changes

* Rebase from upstream, resolve conflicts, and then proceed with the following steps:

  ```zsh
  bupc
  cp "${DOTFILES_DIR}/files/--HOME--/custom.gitignore" "${HOME}/.gitignore"
  install-dotfiles.rb
  ```


* *Quit and restart your Terminal application* for these changes to take effect.

---

### 2.0.40

* *[resurrect-repositories.rb]* Fixed an issue while cloning git repos where the script was silently proceeding further.

---

### 2.0.39

* *[Brewfile]* Added common & essential OSS packages that are typically behind in macos (typically due to license issues).
* *[.zshrc]* Fixed issue with `RUBY_CONFIGURE_OPTS` not being set correctly when `openssl` is installed.

---

### 2.0.38

* *[resurrect-repositories.rb]* Changed the repo-resurrection generation logic to reduce manual edits to the generated yaml structure. This now handles generating the yaml with references to the `PROJECTS_BASE_DIR` and `HOME` env variables to make it generic and not hardcode the user's login name/home folder.

---

### 2.0.37

* *[.shellrc]* Restructured the env var's section to be more explicit as to what section/vars need to be changed, and which ones can be optionally changed.
* *[.shellrc]* Extracted usages of `${HOME}/.ssh` into a new env var defined in `.shellrc` so that custom locations can be easily changed in a single place.

#### Adopting these changes

* Rebase from upstream, resolve conflicts.
* *Quit and restart your Terminal application* for these changes to take effect.
* Run `install-dotfiles.rb` in the new shell.
* Manually edit `${HOME}/.ssh/config` to replace the reference to `~/.ssh/global_config` towards the last line with `./global_config`. If this results in a duplicate line, remove the duplicate line.
* Verify the above changes in the `${HOME}/.ssh/config` file by running `git pull` in one of the cloned repos on your local machine.

---

### 2.0.36

* All `git push` invocations now have the explicit `--progress` flag.
* *[.shellrc]* `error` function will no longer exit the process. It just returns a non-zero code which needs to be handled by the caller.
* *[.aliases]* `kbgc` alias has been changed to a function, which now accepts parameters as to which repo to process.

#### Adopting these changes

* Rebase from upstream, resolve conflicts.
* Quit and restart your Terminal application for these changes to take effect.

---

### 2.0.35

* Make handling of stdout and stderr consistent across all usages.
* Handle immediate exit from shell scripts with appropriate error messages.
* **IMPORTANT:** The `post-brew-install.sh` script was not being invoked when running `brew bundle` command due to a path issue. Even if the path was hardcoded into the `Brewfile`, another issue (relating to that block being evaluated when the `Brewfile` was being read itself) is present. So, this invocation has been turned off.

#### Adopting these changes

* Quit and restart your Terminal application for these changes to take effect.

---

### 2.0.34

* *[fresh-install-of-osx.sh]* Move the custom handling of the `direnv` for the home and profiles folders into `allow_all_direnv_configs`.
* *[cleanup-browser-profiles.sh]* Remove parallelization since the code seems cleaner.
* General cleanup for maintainability and removing duplicate code.

#### Adopting these changes

* Rebase from upstream, resolve conflicts, and then proceed with the following steps:

  ```zsh
  cp "${DOTFILES_DIR}/files/--HOME--/custom.gitignore" "${HOME}/.gitignore"
  install-dotfiles.rb
  ```

* Quit and restart your Terminal application for these changes to take effect.

---

### 2.0.33

* Show the git repo size in the p10k prompt.

---

### 2.0.32

* Minor fixes for using `ZSH` env variable instead of hardcoding `${HOME}/.oh-my-zsh` in multiple places.

---

### 2.0.31

* Unignore `${HOME}/.ssh/known_hosts` so that the repository resurrection process is done without user interaction.
* When using the `error` function, a visual notification is also raised in the Notifications area so that the user need not monitor the `mail` command if there are any outdated GUI apps that need upgrading using `bcug`.

#### Adopting these changes

* Rebase from upstream, resolve conflicts, and then proceed with the following steps:

  ```zsh
  cp "${DOTFILES_DIR}/files/--HOME--/custom.gitignore" "${HOME}/.gitignore"
  install-dotfiles.rb
  ```

---

### 2.0.30

* Updated documentation to clearly call out where references to my username (`vraravam`) should NOT be changed when forking for your usage.
* *[.aliases]* Renamed `delete_zsh_compilations` to `delete_caches`.

---

### 2.0.29

* Added Tor Browser.
* Updated instructions for exporting/importing Raycast configurations.

---

### 2.0.28

* Fixed issue with `upreb` and `cc` scripts since they were not evaluating the current working directory at the time of invocation. Instead, they were evaluating at the time of shell startup.
* *[Brewfile]* Added `dua-cli` for disk usage measurement from the cli.

---

### 2.0.27

* *[.aliases]* Removed `upreb_me` alias and `upreb-universal.sh` and combined both into a single zsh autoloaded script. This also allows to override it with a folder-specific implementation that can handle pre- and post- (or full override) steps as needed.
* *[.shellrc]* Reduce line length when invoking the `section_header` function by replacing the value of `HOME` env var with `~`.
* Introduced `.terraformrc` file for configuring terraform.

#### Adopting these changes

* Rebase from upstream, resolve conflicts, and then proceed with the following steps:

  ```zsh
  install-dotfiles.rb
  ```

  After running the above script, there might be changes that show up in the dotfiles repo, which again need to be reconciled. While doing so, please keep in mind how this will need to work when running on a vanilla OS (even in cases where the prior machine is not working/accessible). So, ensure that any logic that you add should work in that scenario.

* Quit and restart your Terminal application for these changes to take effect.

---

### 2.0.26

* Fixed an issue where running `fresh-install-of-osx.sh` caused the whole terminal app to quit at the end.

---

### 2.0.25

* *[Brewfile]* Removed `ghostty` since there are some features that make iTerm better suited for my usecase.

---

### 2.0.24

* *[Brewfile]* Introduce `ghostty` and capture its configuration.

#### Adopting these changes

* Rebase from upstream, resolve conflicts, and then proceed with the following steps:

  ```zsh
  cp "${DOTFILES_DIR}/files/--HOME--/custom.gitignore" "${HOME}/.gitignore"
  install-dotfiles.rb
  ```

---

### 2.0.23

* De-duplicate `upreb` script to handle all locally checked out branches in a generic manner using a universal script rather than duplicating for each folder.
* *[.shellrc]* Updated the `section_header` function to be smart about viewport column width and center the text as optimally as possible.

---

### 2.0.22

* Introduce configuration in `git` to use `pandoc` for diffing word documents.

---

### 2.0.21

* Commented out the update to FF & Zen browser's user.js scripts since I have started using RapidFox settings.

---

### 2.0.20

* Trying to grayjay for youtube replacement.

---

### 2.0.19

* Enhanced `curl` configurations and enable retry even for first time setup.
* Turn on compression for ssh connections.
* Use `repack.MIDXMustContainCruft` in git config to optimize repo size.

---

### 2.0.18

* *[Brewfile]* Replace deprecated `tldr` with `tlrc`.
* Run the `ssh-add` command via direnv for the `HOME` folder. (It's idempotent, and so safe to be re-run for each new terminal window startup.)

---

### 2.0.17

* *[.gitignore_global]* Add all `.*keep` files to not be ignored.
* Fix gitignore configs for profiles repo.

#### Adopting these changes

* Rebase from upstream, resolve conflicts, and then proceed with the following steps:

  ```zsh
  cp "${DOTFILES_DIR}/files/--PERSONAL_PROFILES_DIR--/custom.gitignore" "${PERSONAL_PROFILES_DIR}/.gitignore"
  cp "${DOTFILES_DIR}/files/--HOME--/custom.gitignore" "${HOME}/.gitignore"
  install-dotfiles.rb
  ```

---

### 2.0.16

* *[.gitconfig]* Enable `clone.rejectShallow`.
* *[Brewfile]* Try out BoringNotch.

---

### 2.0.15

* *[.gitconfig]* Fixed issues with incorrect sorting configurations.
* *[Brewfile]* Replaced 'floorp' with 'google chrome beta' since floorp doesn't expose custom key-bindings for switching workspaces. Moved to ice beta to support macos 26 Tahoe beta.

---

### 2.0.14

* Removed `ZenProfile` from being processed to inject Natsumi for user chrome.
* Updated documentation for catching up with multiple commits from upstream.

---

### 2.0.13

* Fixed an issue where the homebrew's libraries were not picked up first in the PATH.

---

### 2.0.12

* *[post-brew-install.sh]* Fixed issue with app name for Visual Studio Code while crearing cmd-line executable.
* *[Brewfile]* Removed Picocrypt and Unarchiver due to non-usage.

---

### 2.0.11

* *[software-updates-cron.sh]* Runs the `bcg` alias as the last command and if there are any oudated softwares, it will error out. This serves as a simple mechanism to prompt the user that some softwares need manual updating.

---

### 2.0.10

* *[fresh-install-of-osx.sh]* Added command to add the checked-out ssh keys to the ssh-agent.
* *[.gitconfig]* Added some more configurations.
* *[Brewfile]* Use new name for ollama cask.

---

### 2.0.9

* *[fresh-install-of-osx.sh]* `approve-fingerprint-sudo.sh` has now been converted from a standalone script into a function.

---

### 2.0.8

* *[fresh-install-of-osx.sh]* Moved each logical block into a function so its easier to understand and maintain.

---

### 2.0.7

* *[Brewfile]* Onyx is now only processed if the current OS is non-beta.

---

### 2.0.6

* Updated more documentation.
* *[capture-raycast-configs.sh]* and *[capture-prefs.sh]* now handle switches vs arguments/parameters consistently.
* *[software-updates-cron.sh]* Now also pulls `ollama` models: `codellama` and `deepseek-r1`.

---

### 2.0.5

* Updated `README.md` to make adoption steps clearer to follow.
* Formatting of markdown files.

---

### 2.0.4

* *[.aliases]* Introduced a new function `find_and_append_prefs` that finds and appends the preferences associated with the partial string passed in as an argument. Also, sorts (and removes duplicates) from the config file used to capture preferences.

---

### 2.0.3

* Trying to fix issue with osx-defaults somehow corrupting the `System Settings` app.

---

### 2.0.2

* *[.shellrc]* Exposed a new function `is_arm` to denote whether the current machine architecture is ARM.
* *[post-brew-install.sh]* Will cleanup the `keybase` executables from the `/usr/local/bin` folder if they are present.

---

### 2.0.1

* *[Brewfile]* Added Picocrypt.

---

### 2.0.0

* Squashed all commits into a single commit.
* Tested on a fresh vanilla macos (15.5) machine.

---

### 1.1-23

* *[Brewfile]* Removed unused apps, moved commented out lines towards the bottom of the file.

---

### 1.1-22

* *[Brewfile]* Fix issue with vscode not being in PATH when running `bupc` command.

---

### 1.1-21

* *[Brewfile]* Replace AppCleaner with PearCleaner, and KeepingYouAwake with an extension to Raycast (Coffee).

---

### 1.1-20

* *[Brewfile]* Trial to check if returning `0` will make the fresh installation script continue without needing to be rerun.
* Minor tweaks to fix the gitignore for profiles repo.
* *[.aliases]* Renamed alias `code-gist` to `edit-gist` to make it more generic.
* Handle setting up of Zed and Zed-Preview for cli access (if installed).

#### Adopting these changes

* Rebase from upstream, resolve conflicts, and then proceed with the following steps:

  ```zsh
  cp "${HOME}/.dotfiles/files/--PERSONAL_PROFILES_DIR--/custom.gitignore" "${PERSONAL_PROFILES_DIR}/.gitignore"
  install-dotfiles.rb
  ```

* Quit and restart the Terminal application.

---

### 1.1-19

* Moved a lot of the shell functions from `${ZDOTDIR}/.aliases` into individual files in `${XDG_CONFIG_HOME}/zsh/` so that they can be autoloaded/lazy-loaded on-demand. (Theoretically, this should improve shell startup time)

#### Adopting these changes

* Rebase from upstream, resolve conflicts, and then proceed with the following steps:

  ```zsh
  cp "${HOME}/.dotfiles/files/--HOME--/custom.gitignore" "${HOME}/.gitignore"
  install-dotfiles.rb
  ```

* Quit and restart the Terminal application.

---

### 1.1-18

* *[Brewfile]* Ice is not installed on MacOS < 14, added KnockKnock.
* *[fresh-install-of-osx.sh]* Use natsumi-browser in Firefox profile (similar to Zen profile).
* *[.gitignore_global]* Regenerate from https://gitignore.io with more options.
* Major refactoring for ruby scripts to optimize for time and use of ruby idioms.
* *[.zlogin]* Optimize recompiling of zsh shell scripts.

---

### 1.1-17

* *[software-updates-cron.sh]* Removed parallelism (something that was introduced in the previous version when optimzing using gemini) - since this was causing lots of confusion when looking through the logs.
* *[gitconfig]* Removed `editor` config setting since that's already being governed by the env var `EDITOR` set from `~/.zshrc`.
* *[Brewfile]* Removed unused tools / added new tools.
* *[capture-prefs-domains.txt]* Added entries to capture PdfGear, TinkerTool, UTM.
* Removed partial line comments from the other config data files since they are inconsistent/might cause issues when parsing / applying them during the cleanup steps.

---

### 1.1-16

* Ran gemini to optimize the shell configuration scripts aimed at optimizing the shell startup time.
* Renamed 'scripts/capture-defaults.sh' to 'scripts/capture-prefs.sh'
* Extracted 'setup_login_item' function from `${ZDOTDIR}/.aliases` into a standalone script so as to avoid issues between bash vs zsh when running `postinstall` step in Brewfile.
* *[capture-prefs.sh]* Extracted the whitelist of preferences into a separate file: [capture-prefs-domains.txt](./scripts/data/capture-prefs-domains.txt).
* *[cleanup-browser-profiles.sh]* Extracted the whitelist of [files](./scripts/data/cleanup-browser-files.txt) and [directories](./scripts/data/cleanup-browser-dirs.txt) that needs to be cleaned into separate files.

*Note*: This version has been successfully tested on a Macbook M1 on 2 May, 2025.

---

### 1.1-15

* Added config settings file for `mise` to handle `idiomatic_version_file_enable_tools`

---

### 1.1-14

* *[shellrc]* Introduced new `is_zsh` function for defensively loading `${ZDOTDIR}/.aliases` when running `brew` install/update commands (which runs `bash` shell)

---

### 1.1-13

* *[Brewfile]* Removed deprecated vscode plugins.
* *[software-updates-cron.sh]* Fix issue with BetterFox user.js not being put in correct Firefox profile; Added BetterZen's user.js into Zen profile.

---

### 1.1-12

* *[fresh-install-of-osx.sh]* Set PATH even if dotfiles repo is present - so that future scripts can be invoked without issues.
* *[Brewfile]* Cleaned up some softwares that I rarely use.
* *[.tcshrc]* Removed empty file

---

### 1.1-11

* *[.gitconfig]* Minor changes to decorate git log.
* *[.aliases]* Added `upreb_me` shell script that will intelligently run a shell script (if present) for the current folder or fall back to the global `git upreb` alias
* *[.npmrc]* Set some npm configurations to hide progress bar and save the exact version into the BOM file.

---

### 1.1-10

* *[.shellrc]* Removed 'depth' option while cloning repos since that causes rebases from the upstream repo to get corrupted.
* *[.gitconfig]* Added some [options recommended from the core git maintainers](https://blog.gitbutler.com/how-git-core-devs-configure-git/).

---

### 1.1-9

* Moved setting up of login items into the `Brewfile` so that can be managed along with the cask block itself.

---

### 1.1-8

* Minor cleanup (removed leftover references to Arc).

---

### 1.1-7

* *[software-updates-cron.sh]* Added more steps/commands to be run via a cron job.

---

### 1.1-6

* Minor refactoring to reuse utilize utility methods defined in `.shellrc`.

---

### 1.1-5

* *[.cshrc]* Removed empty file
* *[.shellrc]* Re-aligned colors for the success, warn, debug and error functions

---

### 1.1-4

* Simplify color output for scripts (avoid nesting) within the same line.

---

### 1.1-3

* *[.aliases]* `install_mise_versions` now handles config files from more language-version-managers.
* *[fresh-install-of-osx.sh]* Removed duplicate function defn: `build_keybase_repo_url`.
* *[fresh-install-of-osx.sh]* Moved some post-install steps into a new script which is invoked from the Brewfile's `at_exit` block.
* *[software-updates-cron.sh]* Corrected defensive checking of installed software before running some update commands.

---

### 1.1-2

* Moved `setup_login_item` function into the `Brewfile` since its used after app-installations.

---

### 1.1-1

* *[Brewfile]* Replaced `libreoffice` with `onlyoffice`.
* *[.aliases]* Fixed issue with `start_docker` and `stop_docker`.

---

### 1.0-53

* *[Brewfile]* Added `rsync` to be used from homebrew so as to avoid the recently announced RCE vulnerability.
* Changed the `DOTFILES_DIR` env var to use `${HOME}/.dotfiles` instead of `${HOME}/.bin-oss`.

#### Adopting these changes

* Rebase from upstream, resolve conflicts, and then proceed with the following steps:

  ```zsh
  cp "${HOME}/.bin-oss/files/--HOME--/custom.gitignore" "${HOME}/.gitignore"
  mv "${HOME}/.bin-oss" "${HOME}/.dotfiles"
  source "${HOME}/.shellrc"
  install-dotfiles.rb
  ```

* Quit and restart the Terminal application.

---

### 1.0-52

* Removed auto-configuration from rancher desktop to not manage/change the `PATH` env var since that's already done in [this line](./files/--ZDOTDIR--/.zshrc#L155) of the .zshrc file.

#### Adopting these changes

* Start rancher desktop, go into its preferences, and change the setting to not automatically set the `PATH`.
* Restart Terminal app and verify that `docker` is in your `PATH`.

---

### 1.0-51

* *[.aliases]* Uncommented `start_docker` and `stop_docker` and made them defensive.
* Removed 'ccleaner' preferences since I am no longer using it.

---

### 1.0-50

* All Firefox-based browsers are now handled for their respective `chrome` folders to be tracked and get updated as git repos.
* *[.aliases]* Added utility functions for `pull` and `push` similar to `st`, `count`, etc taking in an optional git repo.
* *[.shellrc]* Moved a utility function (`set_ssh_folder_permissions`) so that it can be reused.

#### Adopting these changes

* After rebasing, just quit and restart the terminal emulator so that the `.envrc` is processed. (Hint: Use `allow_all_direnv_configs` to accept and process all `.envrc` files in your system.)

---

### 1.0-49

* *[capture-raycast-configs.sh]* Automated initial password setup for Raycast export.

---

### 1.0-48

* *[.shellrc]* Extract common functions `strip_trailing_slash` and `extract_last_segment`.
* Use `unset` to jettison local variables once they are no longer needed.

#### Adopting these changes

* After rebasing, just quit and restart the terminal emulator so that the `.shellrc` is loaded into memory.

---

### 1.0-47

* *[capture-defaults.sh]* Added more macos preferences to be exported/imported for backup.
* Removed `Itsycal` since raycast and/or a desktop widget can be used instead of a dedicated application.

---

### 1.0-46

* Removed duplication (now `scripts/resurrect-repositories.rb` invokes the common function defined in the `.shellrc`).
* Removed usage of `eval` to simplify running of shell commands.

#### Adopting these changes

* After rebasing, just quit and restart the terminal emulator so that the `.shellrc` is loaded into memory.

---

### 1.0-45

* *[capture-raycast-configs.sh]* Added script to export/import raycast configs. More details can be found [here](Extras.md#capture-raycast-configssh). Code contributed by/adapted from @arunvelsriram's gist.
* Reuse utility functions defined in `.shellrc`

---

### 1.0-44

* *[recreate-repo.sh]* Fix an issue where a trailing slash would not properly process the repo in `${PERSONAL_PROFILES_DIR}` (ie would not force-squash)
* Cleaned `files/--PERSONAL_PROFILES_DIR--/custom.gitignore`

#### Adopting these changes

* After rebasing, run the following command prior to running the `install-dotfiles.rb` script.

  ```zsh
  cp "${DOTFILES_DIR}/files/--PERSONAL_PROFILES_DIR--/custom.gitignore" "${PERSONAL_PROFILES_DIR}/.gitignore"
  ```

---

### 1.0-43

* Nested all Firefox-based profiles one level deeper.

#### Adopting these changes

These changes are *optional*, but if you don't follow them, then the aliases/scripts pertaining to the browser profiles repo can be messed up..

* Quit any FF-based browser before rebasing from my repo.
* Run `git -C "${DOTFILES_DIR}" upreb`
* Resolve all conflicts.
* Open Finder on the `${PERSONAL_PROFILES_DIR}/`
* Inside each of the FF-based profiles folders, create a new folder called `DefaultProfile` and move all other sibling files/folders into that one.
* Edit the `profiles.ini` and `installs.ini` files at the root of the FF profile folder, and add `/DefaultProfile` to the lines referring to the profile folder (usually it'll be a relative path).
* Restart your FF-based browser to verify that all functionality continues to work.

---

### 1.0-42

* Added dev dependencies for zen-browser.
* Unignore some files from the `personal` folder that were somehow ignored globally.

---

### 1.0-41

* Added new script `scripts/add-upstream-git-config.sh`.

---

### 1.0-40

* Fixed documentation and reduced hardcoding of upstream repo-owner's name.

---

### 1.0-39

* Introduced [a new script](scripts/cleanup-browser-profiles.sh) to cleanup browser profiles folders.
* *[fresh-install-of-osx.sh]* Minor refactoring to enhance `clone_repo_into` to handle an optional target git branch which is also validated.

---

### 1.0-38

* *[.aliases]* Added extra checks for the `status_all_repos` and `count_all_repos` utility functions.

---

### 1.0-37

* Removed `Raycast` from being tracked via the profiles repo since that corrupts Raycast's internal db.

#### Adopting these changes

**These instructions are only necessary if you had previously adopted changes from v1.0-24**

* In Raycast, use the `Export Settings & Data` option to export your current settings.
* After successfully exporting the settings, quit Raycast and ensure that Raycast is completely shut down.
* Rebase the dotfiles repo, fix any conflicts and run the `install-dotfiles.rb` script.
* Manually reconcile the diffs / dirty state of `files/--PERSONAL_PROFILES_DIR--/custom.gitignore` with `${PERSONAL_PROFILES_DIR}/.gitignore` on your local machine
* Run the following commands in the terminal

  ```zsh
  git -C "${DOTFILES_DIR}" restore files/--PERSONAL_PROFILES_DIR--/custom.gitignore
  cp "${DOTFILES_DIR}/files/--PERSONAL_PROFILES_DIR--/custom.gitignore" "${PERSONAL_PROFILES_DIR}/.gitignore"
  rm -rf "${HOME}/Library/Application Support/com.raycast.macos"
  mv "${PERSONAL_PROFILES_DIR}/Raycast" "${HOME}/Library/Application Support/com.raycast.macos"
  git -C "${PERSONAL_PROFILES_DIR}" rm -rf Raycast
  open /Applications/Raycast.app
  ```

* Once Raycast is restarted *AND if it shows an error about the database being corrupt*, then choose the `Reset` option, and use the `Import Settings & Data` option to import your previously exported settings back in.
* Once the above steps are done, if you rerun the `install-dotfiles.rb` script, it should not show any dirty files (especially the 2 `custom.gitignore` files) - and if this is the case, your setup is now back to normal working state.

---

### 1.0-36

* Use `is_git_repo` instead of `is_directory` if the next command(s) expects it to be a git repo.
* Remove Arc from `Brewfile` (since I moved to [Zen](https://zen-browser.app/)).

---

### 1.0-35

* Use `git-restore-mtime` from `git-tools` (as opposed to `git-utimes` from `git-extras`) since its > 1x faster performance.

---

### 1.0-34

* Set the DNS server to '8.8.8.8' only if running in a Jio network.
* Introduce PDFGear and KeyClu.
* Fixed some old documentation.

---

### 1.0-33

* Reuse utility functions defined in `.shellrc`.

---

### 1.0-32

* *[fresh-install-of-osx.sh]* Added date calculation in `fresh-install-of-osx.sh` to track total execution time.

---

### 1.0-31

* *[approve-fingerprint-sudo.sh]* Handled case to execute `approve-fingerprint-sudo.sh` based on touchId hardware.

---

### 1.0-30

* *[resurrect-repositories.rb]* Handled the case where git wouldn't allow cloning a repo into a pre-existing, non-empty folder.
* *[.zshrc]* Handled case where docker-related aliases were not setup since it was not in the `PATH` when `files/--HOME--/.aliases` was evaluated.

---

### 1.0-29

* *[capture-defaults.sh]* Removed some applications that I no longer use.
* *[fresh-install-of-osx.sh]* Replaced `TODO` with explanation for future reference as to why we can't use `homebrew` to install omz custom plugins.

---

### 1.0-28

* *[Brewfile]* Stop processing the `Brewfile` such that the minimal installation can happen in a shorter duration of time. This is controlled by the env var `HOMEBREW_BASE_INSTALL` which is set in the `fresh-install-of-osx.sh` script when installing from scratch.

---

### 1.0-27

* *[.aliases]* Added 2 new utility functions: `count` and `count_all_repos`

---

### 1.0-26

* Merged `fresh-install-of-osx-advanced.sh` into `fresh-install-of-osx.sh` to reduce complexity of loading different config files into the shell session.
* *[.gitconfig]* Remove git sub-command `currentDir` in favor of [root](https://github.com/tj/git-extras/blob/main/Commands.md#git-root).
* *[Brewfile]* Remove `git-tools` since `git-extras` has an equivalent git sub-command.
* *[.gitignore_global]* Generate from [gitignore.io](https://gitignore.io) for common languages, OSes and editors.
* *[fresh-install-of-osx.sh]* Minimize use of `eval` and sub-shells.
* *[fresh-install-of-osx.sh]* Moved utility scripts (from `files/--HOME--/.aliases`) that are only loaded while running the `fresh-install-of-osx.sh` into that single script to optimize shell startup time.
* *[fresh-install-of-osx.sh]* Removed cloning of `natsumi-browser` from `.envrc` and moved into fresh-install script. Updating the repo is now handled as part of `scripts/software-updates-cron.sh`.
* *[.zshrc]* Removed `zsh-defer` since that was introducing more complexity in maintenance.
* *[.shellrc]* Use `mktemp` to enhance implementation of `clone_repo_into` which reduces need to process the home-repo in a special manner while doing a fresh install.
* *[.shellrc]* Moved homebrew env vars from `files/--HOME--/.zshenv` into `files/--HOME--/.shellrc`.
* Merged `files/--HOME--/.zshrc.custom` into `files/--HOME--/.zshrc` and `files/--HOME--/.aliases.custom` into `files/--HOME--/.aliases` to reduce complexity of loading different config files into the shell session.

#### Adopting these changes

* After rebasing and resolving the conflicts
* Manually reconcile the diffs between `files/--HOME--/custom.gitignore` & `${HOME}/.gitignore`, and `files/--PERSONAL_PROFILES_DIR--/custom.gitignore` & `${PERSONAL_PROFILES_DIR}/.gitignore`.
* Open the Terminal application and run the following commands:

    ```zsh
    rm -rf ${HOME}/.aliases.custom ${HOME}/.zshrc.custom ${HOME}/.oh-my-zsh/custom/plugins/zsh-defer
    cp files/--HOME--/custom.gitignore ${HOME}/.gitignore
    cp files/--PERSONAL_PROFILES_DIR--/custom.gitignore ${PERSONAL_PROFILES_DIR}/.gitignore
    install-dotfiles.rb
    ```

* Quit and restart your Terminal application for the env vars, aliases & functions to be re-evaluated into the session memory.
* Run `bupc` to cleanup brews and casks.

*Note*: This version has been successfully tested on a Macbook M1 on 22 Dec, 2024.

---

### 1.0-25

* *[capture-defaults.sh]* Capture defaults script now aborts when the `PERSONAL_CONFIGS_DIR` env var is not defined.
* *[.shellrc]* Extracted common utility function to remove duplication and invoke them in the setup scripts.
* *[fresh-install-of-osx-advanced.sh]* Fixed potential issue with the `PATH` not being updated if the fresh-install-advanced script was run without starting a new terminal session.
* *[.aliases]* Added a new `profiles` alias to handle git repos checked out into the `PERSONAL_PROFILES_DIR`.

---

### 1.0-24

* Capture the Raycast configs/extensions/etc in the profiles repo

#### Adopting these changes

* Open Terminal and run the `install-dotfiles.rb` script.
* Change the current directory in terminal to the profiles repo (`direnv` will take care of the rest)

---

### 1.0-23

* Incorporate the [natsumi-browser](https://github.com/greeeen-dev/natsumi-browser) into the Zen browser profile.

---

### 1.0-22

* *[.shellrc]* Moved functions that are only needed in the basic fresh-install script into that so as to reduce shell startup time.

*Note*: This version has been successfully tested on a Macbook M1 on 19 Dec, 2024.

---

### 1.0-21

* *[fresh-install-of-osx-advanced.sh]* Nested conditions and print more specific warning message when skipping cloning of the home and profiles repos.
* *[.shellrc]* Extracted some utility functions to remove duplication and invoke them in the setup scripts.

#### Adopting these changes

* Manually edit your `${HOME}/.ssh/config` file, and change all occurrences of `~` to `${HOME}`

---

### 1.0-20

* Removed necessity of quitting and restarting the Terminal application between executing the `fresh-install-of-osx.sh` and `fresh-install-of-osx-advanced.sh`.
* *[.shellrc]* Extracted some utility functions to remove duplication and invoke them in the setup scripts.
* *[.shellrc]* Renamed `ensure_dir_exists_if_var_defined` into `ensure_dir_exists` and `clone_if_not_present` into `clone_omz_plugin_if_not_present`.
* *[Brewfile]* Removed `gs`, `wifi-password` and `virtualbox`.

*Note*: This version has been successfully tested on a Macbook M1 on 16 Dec, 2024.

#### Adopting these changes

* Run `git delete-tag success-tested-on-m1; git push origin :success-tested-on-m1` to cleanup the defunct tag.

---

### 1.0-19

* *[Brewfile]* Added `keycastr` to help with pairing and presentations of screen-grabs.
* Added some more logging while running the fresh-install scripts.

---

### 1.0-18

* Restructured `Brewfile` to convey what are bare minimum formulae vs recommended vs optional ie left to the user's choice.

#### Adopting these changes

* The reason for this restructuring is explained up above. Since most of the adoptees have customized this file, it will probably result in conflicts. Please be diligent in resolving the conflicts.

---

### 1.0-17

* All GH urls now also take into account the branch that's being tested for the setup scripts. Read the [new section](./README.md#how-to-test-changes-in-your-fork-before-raising-a-pull-request) in the README if you are making changes that you want to test against a PR branch before the PR is merged.

---

### 1.0-16

* Moved some of the core zsh config files from `files/--HOME--/` to `files/--ZDOTDIR--/` to accommodate custom location of `ZDOTDIR`.
* *[.shellrc]* Merged all relevant lines from `files/--ZDOTDIR--/.zprofile` into `files/--HOME--/.shellrc` and deleted `files/--ZDOTDIR--/.zprofile` since that is the first file loaded during the fresh machine setup. This also avoids the defensive definition of `ZDOTDIR` in duplicate files.

#### Adopting these changes

* After rebasing, you will end up with conflicts. The env vars that were previously defined in `files/--ZDOTDIR--/.zprofile` have been moved into `files/--HOME--/.shellrc`. You might have to manually fix them. You can go ahead and delete the `${HOME}/.zprofile` since that is no longer needed.
* Run `install-dotfiles.rb` so that the symlinked zsh config files in `${HOME}` point to the correct locations (`files/--ZDOTDIR--/` instead of `files/--HOME--/`)

---

### 1.0-15

* *[README.md]* Fixed some grammatical errors in README.
* *[.gitconfig]* Added new git alias for logs.

---

### 1.0-14

* Use 'zsh-defer' to try to bring down shell startup time.

#### Adopting these changes

* Run `fresh-install-of-osx.sh` so that the `zsh-defer` plugin is cloned to the correct directory.
* Restart terminal for the deferred-loading to take effect. (No harm in keeping the old session).

---

### 1.0-13

* *[.shellrc]* Introduced new utility functions `section_header` and `debug` and standardized on usages.

---

### 1.0-12

* Reverted changes from v1.0.9 related to 'bupc' since the 1st cleanup might be skipped due to the '||' condition status

---

### 1.0-11

* Converted from 'iBar' menubar app to 'Ice' since its open source and seems to have better features. This also removes the need to login into the App Store!

---

### 1.0-10

* Fix zsh auto-completion since some of the options were set after the `compinit` invocation
* *[.zprofile]* Ensure that directories are created for env vars defined in `.zprofile`
* `setopt` paramters are case-insensitive and can handle underscore and so changed them for readability
* *[.shellrc]* Introduced new utility function `ensure_dir_exists_if_var_defined` to help in cases where `code-gist` used to create unsaved files instead of directories for undefined env vars

---

### 1.0-9

* Remove redundant cleanup in 'bupc'
* Removed MS Teams and MS Remote Desktop

#### Adopting these changes

* Restart terminal for the revised alias function to get loaded. (No harm in keeping the old session; just that it will perform an extra step unnecessarily on `bupc` alias)

---

### 1.0-7

* *[fresh-install-of-osx.sh]* Fix issue when running in a fresh/vanilla machine since 'ZDOTDIR' was undefined.

---

### 1.0-6

* *[install-dotfiles.rb]* Fix issue when creating the include line for `~/.ssh/config` if it was not present.

---

### 1.0-5

* *[approve-fingerprint-sudo.sh]* Persists authorization config for triggering touchId when running sudo commands in terminal across software updates.

#### Adopting these changes

* Run `approve-fingerprint-sudo.sh`

---

### 1.0-4

* *[install-dotfiles.rb]* Refactored environment variable resolution logic to use `gsub!` for improved performance.

---

### 1.0-3

* Moved all files & nested folders inside the `files` directory into `files/--HOME--` to make that location explicit (earlier it was implied)

---

### 1.0-2

* *[install-dotfiles.rb]* Refactored the logic to handle ssh global configuration file for ease of readability and maintainability.

---

### 1.0-1

* *[Brewfile]* Added `virtualbox` to test out linux as a Virtual machine.
* *[CHANGELOG.md]* Added changelog which will be maintained going forward for each commit.
* *[README.md]* Added a [new section](README.md#how-to-upgrade--catch-up-to-new-changes) detailing steps to adopt updates/catchups for new changes on an ongoing basis.
* Changed all colored messages to be uniform and added a `success` function to print in green. These are optimized for a dark theme in your terminal emulator.

---

### 1.0

* `install-dotfiles.rb` can now handle multiple env vars for nested files/folders in the `files` sub-folder. They follow the naming convention of the env var being enclosed within 2 pairs of hyphens (`--`). For eg, `files/--PERSONAL_PROFILES_DIR--/.envrc` will be symlinked on your local machine into `${HOME}/personal/<yourLocalUsername>/profiles/.envrc` assuming that the `PERSONAL_PROFILES_DIR` env var has been defined. This is not a breaking change.

#### Adopting these changes

* Since I recreated the `1.0` tag as part of this push, you might need to delete the tag in both your local and your remote and then do `git upreb`.
* Run the `install-dotfiles.rb` script which will automatically remove the older (broken) symlink and recreate the new one in the correct location.

---
