#!/usr/bin/env ruby
# encoding: utf-8
# frozen_string_literal: true

require_relative 'command_utils'
require_relative 'core'
require_relative 'env_vars'
require_relative 'logging'
require_relative 'path_utils'
require_relative 'pathname_ext'

# Shared ketodisk (APFS clone/compression space reclaimer) helpers used by
# software-updates-cron.rb.
#
# 'ketodisk apply' rewrites files in place (each replacement is hash-verified before it is swapped
# in), so every folder is first estimated with the read-only 'ketodisk scan' and only then
# optimized with '--yes' (skips the confirmation prompt; there is no TTY under cron).
#
# 'ketodisk apply --report FILE' refuses to overwrite an existing FILE, and a single FILE cannot hold
# the reports of several folders. Each folder therefore gets its own report next to the requested
# one (ketodisk-audit-<folder>.json) and any report from a previous run is removed right before
# the new one is written.
module Ketodisk
  extend self
  include Core  # For instance methods (in blocks)
  extend Core   # For module methods

  # Note: Logging methods must be qualified (Logging.debug, Logging.info, etc.)
  # because 'include Logging' + 'extend self' doesn't make included methods
  # available as module methods.

  COMMAND = 'ketodisk'
  REPORT_BASENAME = 'ketodisk-audit'

  # @return [Boolean] true if 'ketodisk' is on PATH
  def available?
    PathUtils.command_exists?(COMMAND)
  end

  # Folders that are optimized by default. Media folders (Movies, Music, Pictures) are left out
  # because their contents are already compressed, and Library/Applications/Downloads because they
  # hold live databases, running app bundles and transient files.
  #
  # @return [Array<Pathname>]
  def default_folders
    [EnvVars::PROJECTS_BASE_DIR, EnvVars::HOME.join('personal'), EnvVars::HOME.join('Documents'), EnvVars::HOME.join('Desktop')]
  end

  # Path of the audit report written for +folder+, e.g. ~/Downloads/ketodisk-audit-dev.json.
  #
  # @param folder [Pathname, String] folder that is being optimized
  # @param report_dir [Pathname] directory that receives the report
  # @return [Pathname]
  def report_path(folder:, report_dir: EnvVars::DOWNLOADS)
    report_dir.join("#{REPORT_BASENAME}-#{Pathname(folder).basename}.json")
  end

  # Scans and then optimizes each folder. Folders that do not exist are skipped, a failure in one
  # folder is recorded as a warning and does not stop the remaining folders.
  #
  # @param folders [Array<Pathname, String>] folders to process
  # @param report_dir [Pathname] directory that receives the per-folder audit reports
  # @return [Boolean] true if every existing folder was processed successfully (or ketodisk is not installed)
  def optimize_folders(folders: default_folders, report_dir: EnvVars::DOWNLOADS)
    unless available?
      Logging.skip_tool(COMMAND)
      return true
    end

    folders.map { |folder| optimize_folder(folder: folder, report_dir: report_dir) }.all?
  end

  # Scans and then optimizes a single folder, writing the audit report for it.
  #
  # @param folder [Pathname, String] folder to process
  # @param report_dir [Pathname] directory that receives the audit report
  # @return [Boolean] true on success or when the folder does not exist; false if the scan or apply failed
  def optimize_folder(folder:, report_dir: EnvVars::DOWNLOADS)
    raise ArgumentError, 'optimize_folder: folder is required' if nil_or_empty?(folder)

    folder = Pathname(folder)
    unless folder.directory?
      Logging.debug "Skipping ketodisk for '#{folder.cyan}' since it does not exist"
      return true
    end

    Logging.info "Scanning '#{folder.cyan}' with #{COMMAND.purple}"
    unless CommandUtils.run_interactive(COMMAND, 'scan', folder.to_s)
      Logging.record_warning "ketodisk scan failed for '#{folder.cyan}'"
      return false
    end

    report = report_path(folder: folder, report_dir: report_dir)
    # ketodisk refuses to write to an existing report
    report.delete if report.exist? && !CommandUtils.dry_run?

    Logging.info "Optimizing '#{folder.cyan}' with #{COMMAND.purple} (report: '#{report.cyan}')"
    unless CommandUtils.run_interactive(COMMAND, 'apply', '--yes', '--report', report.to_s, folder.to_s)
      Logging.record_warning "ketodisk apply failed for '#{folder.cyan}'"
      return false
    end

    Logging.success "ketodisk finished for '#{folder.cyan}'"
    true
  end
end
