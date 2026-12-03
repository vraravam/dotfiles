# encoding: utf-8
# frozen_string_literal: true

require 'tmpdir'
require 'ketodisk'

RSpec.describe Ketodisk do
  around do |example|
    Dir.mktmpdir('ketodisk-spec-') do |dir|
      @tmp = Pathname(dir)
      example.run
    end
  end

  let(:dev) { @tmp.join('dev').tap(&:mkpath) }
  let(:personal) { @tmp.join('personal').tap(&:mkpath) }
  let(:reports) { @tmp.join('reports').tap(&:mkpath) }

  before do
    Logging.state.reset!
    allow(Logging).to receive(:debug)
    allow(Logging).to receive(:info)
    allow(Logging).to receive(:success)
    allow(PathUtils).to receive(:command_exists?).with('ketodisk').and_return(true)
    allow(CommandUtils).to receive(:run_interactive).and_return(true)
  end

  after { Logging.state.reset! }

  describe '.default_folders' do
    it 'covers the projects folder and the personal, Documents and Desktop folders of HOME' do
      stub_const('EnvVars::HOME', @tmp)
      stub_const('EnvVars::PROJECTS_BASE_DIR', @tmp.join('dev'))

      expect(described_class.default_folders).to eq([@tmp.join('dev'), @tmp.join('personal'), @tmp.join('Documents'), @tmp.join('Desktop')])
    end
  end

  describe '.report_path' do
    it 'names the report after the folder, inside the report directory' do
      expect(described_class.report_path(folder: dev, report_dir: reports)).to eq(reports.join('ketodisk-audit-dev.json'))
    end

    it 'defaults to the Downloads folder' do
      stub_const('EnvVars::DOWNLOADS', @tmp)

      expect(described_class.report_path(folder: '/some/where/personal')).to eq(@tmp.join('ketodisk-audit-personal.json'))
    end
  end

  describe '.optimize_folder' do
    it 'scans the folder and then applies with --yes and a report' do
      expect(CommandUtils).to receive(:run_interactive).with('ketodisk', 'scan', dev.to_s).ordered.and_return(true)
      expect(CommandUtils).to receive(:run_interactive)
                                .with('ketodisk', 'apply', '--yes', '--report', reports.join('ketodisk-audit-dev.json').to_s, dev.to_s)
                                .ordered.and_return(true)

      expect(described_class.optimize_folder(folder: dev, report_dir: reports)).to be true
    end

    it 'accepts the folder as a String' do
      expect(CommandUtils).to receive(:run_interactive).with('ketodisk', 'scan', dev.to_s)

      described_class.optimize_folder(folder: dev.to_s, report_dir: reports)
    end

    it 'skips a folder that does not exist, without error' do
      expect(CommandUtils).not_to receive(:run_interactive)

      expect(described_class.optimize_folder(folder: @tmp.join('missing'), report_dir: reports)).to be true
      expect(Logging.warnings?).to be false
    end

    it 'removes the report of a previous run, since ketodisk will not overwrite it' do
      report = reports.join('ketodisk-audit-dev.json')
      report.write('{"old": true}')
      allow(CommandUtils).to receive(:run_interactive).with('ketodisk', 'apply', any_args) do
        expect(report).not_to exist
        true
      end

      described_class.optimize_folder(folder: dev, report_dir: reports)
    end

    it 'keeps the previous report in dry-run mode' do
      report = reports.join('ketodisk-audit-dev.json')
      report.write('{"old": true}')

      CommandUtils.with_dry_run(true) { described_class.optimize_folder(folder: dev, report_dir: reports) }

      expect(report.read).to eq('{"old": true}')
    end

    it 'does not apply, and records a warning, when the scan fails' do
      allow(CommandUtils).to receive(:run_interactive).with('ketodisk', 'scan', dev.to_s).and_return(false)
      expect(CommandUtils).not_to receive(:run_interactive).with('ketodisk', 'apply', any_args)
      expect(Logging).to receive(:record_warning).with(/ketodisk scan failed for/)

      expect(described_class.optimize_folder(folder: dev, report_dir: reports)).to be false
    end

    it 'records a warning when apply fails' do
      allow(CommandUtils).to receive(:run_interactive).with('ketodisk', 'apply', any_args).and_return(false)
      expect(Logging).to receive(:record_warning).with(/ketodisk apply failed for/)

      expect(described_class.optimize_folder(folder: dev, report_dir: reports)).to be false
    end

    it 'requires a folder' do
      expect { described_class.optimize_folder(folder: nil) }.to raise_error(ArgumentError, /folder is required/)
    end
  end

  describe '.optimize_folders' do
    it 'does nothing when ketodisk is not installed' do
      allow(PathUtils).to receive(:command_exists?).with('ketodisk').and_return(false)
      expect(CommandUtils).not_to receive(:run_interactive)
      expect(Logging).to receive(:skip_tool).with('ketodisk')

      expect(described_class.optimize_folders(folders: [dev], report_dir: reports)).to be true
    end

    it 'processes every folder with its own report' do
      described_class.optimize_folders(folders: [dev, personal], report_dir: reports)

      expect(CommandUtils).to have_received(:run_interactive)
                                .with('ketodisk', 'apply', '--yes', '--report', reports.join('ketodisk-audit-dev.json').to_s, dev.to_s)
      expect(CommandUtils).to have_received(:run_interactive)
                                .with('ketodisk', 'apply', '--yes', '--report', reports.join('ketodisk-audit-personal.json').to_s, personal.to_s)
    end

    it 'keeps going after a failed folder and returns false' do
      allow(CommandUtils).to receive(:run_interactive).with('ketodisk', 'scan', dev.to_s).and_return(false)
      allow(Logging).to receive(:record_warning)

      expect(described_class.optimize_folders(folders: [dev, personal], report_dir: reports)).to be false
      expect(CommandUtils).to have_received(:run_interactive).with('ketodisk', 'scan', personal.to_s)
    end

    it 'succeeds when none of the folders exist' do
      expect(described_class.optimize_folders(folders: [@tmp.join('nope')], report_dir: reports)).to be true
    end
  end
end
