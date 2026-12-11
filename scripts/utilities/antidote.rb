#!/usr/bin/env ruby
# encoding: utf-8
# frozen_string_literal: true

require 'open3'

require_relative 'command_utils'
require_relative 'core'
require_relative 'env_vars'
require_relative 'git_processor'
require_relative 'logging'
require_relative 'path_utils'
require_relative 'pathname_ext'

# Shared antidote plugin-manager helpers used by the antidote formula's
# postinstall hook (in Brewfile) and software-updates-cron.rb.
#
# Antidote must be driven through zsh because antidote itself is a zsh
# function -- there is no Ruby API for it. The update step and bundle
# regeneration are therefore shell invocations, but the guard logic and
# git maintenance calls are kept in Ruby to avoid an extra shell layer.
#
# fsck is disabled on fetch for bundle repos: some repos (e.g. ohmyzsh,
# fast-syntax-highlighting) have zero-padded file modes that fail remote
# fsck during --unshallow. Disabling it only on fetch (not receive/transfer)
# is the narrowest correct fix.
module Antidote
  extend self
  include Core  # For instance methods (in blocks)
  extend Core   # For module methods

  # Run by `zsh -fc` to generate the bundle. defer-options is passed to every `zsh-defer source`
  # line antidote writes for a `kind:defer` bundle. zsh-defer's default is all of its actions
  # (12dmszpr), which re-runs every precmd hook (-m) and does `zle reset-prompt` (-p) and `zle -R`
  # (-r) after EACH deferred task; with ~22 tasks that re-rendered the starship prompt ~22 times
  # (about 50ms each, git forks included) in the idle time after startup, blocking input meanwhile.
  # .zshrc queues one final default-options task so those run once after everything has loaded.
  BUNDLE_SCRIPT = <<~'ZSH'.chomp.freeze
    source "$1"; zstyle ':antidote:bundle:*' defer-options -mpr; antidote bundle
  ZSH

  # Note: Logging methods must be qualified (Logging.debug, Logging.info, etc.)
  # because 'include Logging' + 'extend self' doesn't make included methods
  # available as module methods.

  # Updates all installed antidote plugins, unshallows their git repos,
  # and regenerates the static bundle file. Reads all paths from EnvVars:
  #   ANTIDOTE_ZSH        path to antidote.zsh
  #   ANTIDOTE_PLUGIN_TXT path to the .zsh_plugins.txt input file
  #   ANTIDOTE_PLUGIN_ZSH path to the generated .zsh_plugins.zsh bundle
  #   ANTIDOTE_HOME       directory where antidote clones plugins
  # :reek:FeatureEnvy -- Local variables track file paths during multi-step workflow
  def update_and_regenerate_bundle
    antidote_zsh = EnvVars::ANTIDOTE_ZSH
    plugin_txt = EnvVars::ANTIDOTE_PLUGIN_TXT
    plugin_zsh = EnvVars::ANTIDOTE_PLUGIN_ZSH
    antidote_home = EnvVars::ANTIDOTE_HOME

    unless file?(antidote_zsh) && file?(plugin_txt)
      Logging.debug "Skipping antidote bundle regeneration: antidote not found at '#{antidote_zsh.cyan}' " \
                    "or plugin list '#{plugin_txt.cyan}' is missing"
      return
    end

    if antidote_home.directory? && !nil_or_empty?(antidote_home)
      CommandUtils.run_interactive('zsh', '-fc', 'source "$1"; antidote update', '--', antidote_zsh.to_s)

      # Only unshallow repos that are still shallow (idempotent check).
      # Unshallow fetches complete history but doesn't modify working tree (antidote
      # manages plugin versions independently via bundle regeneration).
      PathUtils.glob_pathnames(antidote_home.join('github.com', '*', '*')) do |bundle_dir|
        next unless bundle_dir.directory?

        GitProcessor.new(dir: bundle_dir) do |git|
          next unless git.repo? && git.shallow? # Skip non-git directories and non-shallow repos

          git.config_set('fetch.fsckObjects', 'false')
          # stream: true -- 'unshallow' is a custom git command (scripts/git-unshallow) wrapping 'fo'/with-retry, not a
          # literal 'fetch'; without this, _execute's auto-detection can't see through the
          # alias name and would silently buffer all live fetch/backfill progress output
          # until the entire (potentially long-running) operation completes.
          git.run_alias('unshallow', stream: true) # Configures all remotes, fetches complete history
        end
      end
    end

    # antidote bundle reads the plugin list from stdin; pass it via stdin_data
    # so no shell redirect (<) is needed -- array form avoids a shell layer.
    # Use explicit UTF-8 encoding to avoid "invalid byte sequence in US-ASCII".
    bundle_content, stderr_str, status = Open3.capture3(
      'zsh', '-fc', BUNDLE_SCRIPT, '--', antidote_zsh.to_s,
      stdin_data: plugin_txt.read(encoding: 'UTF-8')
    )

    success = CommandUtils.check_status_or_record(nil, stderr_str, status, 'Failed to regenerate antidote bundle')

    return unless success

    plugin_zsh.write(bundle_content)
    Logging.success "antidote bundle regenerated at '#{plugin_zsh.cyan}'"
  end
end
