# encoding: utf-8
# frozen_string_literal: true

require 'open3'
require 'tmpdir'
require 'fileutils'

# Runs the real _prompt_git_branch hook of files/--ZDOTDIR--/.zshrc in zsh against a throwaway repository
# layout, with a fake 'git' on PATH that records every call, so only the decisions are under test: what
# the segment shows for each kind of HEAD, and when git is forked (never for a files-format repository,
# once per change of the reftable stack for a reftable one).
RSpec.describe '_prompt_git_branch (.zshrc)' do
  let(:zshrc) { File.expand_path('../files/--ZDOTDIR--/.zshrc', __dir__) }

  # The text of the function (from its first line to the closing brace at the same indentation).
  let(:function_text) do
    lines = File.read(zshrc).lines
    start = lines.index { |line| line.start_with?('  _prompt_git_branch() {') }
    stop = (start...lines.length).find { |i| lines[i] == "  }\n" }
    lines[start..stop].join
  end

  around do |example|
    Dir.mktmpdir('git-branch-spec-') do |dir|
      @root = Pathname(dir).realpath
      example.run
    end
  end

  let(:repo) { @root.join('repo') }
  let(:bin) { @root.join('bin') }
  let(:git_log) { @root.join('git.log') }
  let(:reftable_stub) { 'ref: refs/heads/.invalid' }

  before do
    repo.join('.git').mkpath
    bin.mkpath
    bin.join('git').write("#!/bin/sh\necho \"git $*\" >> #{git_log}\nprintf '%s' \"$FAKE_GIT_OUTPUT\"\n")
    bin.join('git').chmod(0o755)
  end

  def write_head(text, dir: repo.join('.git'))
    dir.join('HEAD').write("#{text}\n")
  end

  # Replaces tables.list the way git does (write a new file, rename it over the old one): a new inode.
  def rewrite_tables_list(dir: repo.join('.git'))
    stack = dir.join('reftable')
    stack.mkpath
    tmp = stack.join('tables.list.lock')
    tmp.write("0x000000000001-0x000000000001-#{rand(100_000_000)}.ref\n")
    File.rename(tmp, stack.join('tables.list'))
  end

  # One new zsh process (= one new shell): runs the hook +calls+ times from +cwd+ and returns what the segment
  # held after each call.
  def shell(calls: 1, cwd: repo, output: "main\n")
    script = <<~ZSH
      zmodload -F zsh/stat b:zstat
      typeset -g _prompt_git_branch_key='' _prompt_git_branch_val=''
      #{function_text}
      cd #{cwd}
      repeat #{calls}; do _prompt_git_branch; print -r -- "segment=${_STARSHIP_GIT_BRANCH-UNSET}"; done
    ZSH
    env = { 'PATH' => "#{bin}:#{ENV.fetch('PATH')}", 'FAKE_GIT_OUTPUT' => output }
    out, err, status = Open3.capture3(env, 'zsh', '-fc', script)
    raise "zsh failed: #{err}" unless status.success?

    out.lines.map(&:chomp).grep(/\Asegment=/).map { |line| line.delete_prefix('segment=') }
  end

  def git_calls
    git_log.file? ? git_log.read.lines.length : 0
  end

  context 'with a files-format repository' do
    it 'reads the branch from .git/HEAD without forking git' do
      write_head('ref: refs/heads/feature/x')

      expect(shell).to eq(['feature/x'])
      expect(git_calls).to eq(0)
    end

    it 'shows HEAD for a detached HEAD' do
      write_head('0123456789abcdef0123456789abcdef01234567')

      expect(shell).to eq(['HEAD'])
      expect(git_calls).to eq(0)
    end

    it 'cuts a name over 32 characters to 32 plus an ellipsis' do
      write_head("ref: refs/heads/#{'a' * 40}")

      expect(shell).to eq(["#{'a' * 32}…"])
    end

    it 'keeps a name of exactly 32 characters' do
      write_head("ref: refs/heads/#{'b' * 32}")

      expect(shell).to eq(['b' * 32])
    end

    it 'finds the repository from a subdirectory' do
      write_head('ref: refs/heads/main')
      repo.join('a', 'b').mkpath

      expect(shell(cwd: repo.join('a', 'b'))).to eq(['main'])
    end

    it 'follows a .git file (worktree or submodule) to its gitdir, relative or absolute' do
      worktree = @root.join('wt')
      worktree.mkpath
      gitdir = @root.join('gitdirs', 'wt')
      gitdir.mkpath
      write_head('ref: refs/heads/wtbranch', dir: gitdir)

      worktree.join('.git').write("gitdir: #{gitdir}\n")
      expect(shell(cwd: worktree)).to eq(['wtbranch'])

      worktree.join('.git').write("gitdir: ../gitdirs/wt\n")
      expect(shell(cwd: worktree)).to eq(['wtbranch'])
      expect(git_calls).to eq(0)
    end

    it 'hides the segment when HEAD is unreadable' do
      expect(shell).to eq(['UNSET'])
    end
  end

  context 'with a reftable repository' do
    before do
      write_head(reftable_stub)
      rewrite_tables_list
    end

    it 'asks git once and not again while the stack is unchanged' do
      expect(shell(calls: 4, output: "feature/x\n")).to eq(['feature/x'] * 4)

      expect(git_calls).to eq(1)
      expect(git_log.read).to include('symbolic-ref --quiet --short HEAD')
    end

    it 'asks git again when the stack was rewritten (a checkout, commit or fetch)' do
      script_env = { 'PATH' => "#{bin}:#{ENV.fetch('PATH')}", 'FAKE_GIT_OUTPUT' => "one\n" }
      script = <<~ZSH
        zmodload -F zsh/stat b:zstat
        typeset -g _prompt_git_branch_key='' _prompt_git_branch_val=''
        #{function_text}
        cd #{repo}
        _prompt_git_branch; print -r -- "segment=${_STARSHIP_GIT_BRANCH}"
        _prompt_git_branch; print -r -- "segment=${_STARSHIP_GIT_BRANCH}"
        FAKE_GIT_OUTPUT=two
        print -r -- x >| #{repo.join('.git', 'reftable', 'tables.list.lock')}
        command mv -f #{repo.join('.git', 'reftable', 'tables.list.lock')} #{repo.join('.git', 'reftable', 'tables.list')}
        _prompt_git_branch; print -r -- "segment=${_STARSHIP_GIT_BRANCH}"
      ZSH
      out, err, status = Open3.capture3(script_env, 'zsh', '-fc', script)
      raise "zsh failed: #{err}" unless status.success?

      expect(out.lines.map(&:chomp)).to eq(%w[segment=one segment=one segment=two])
      expect(git_calls).to eq(2)
    end

    it 'shows HEAD when git reports no branch (detached)' do
      expect(shell(output: '')).to eq(['HEAD'])
    end

    it 'cuts a long name from git the same way' do
      expect(shell(output: "#{'c' * 40}\n")).to eq(["#{'c' * 32}…"])
    end

    it 'asks git on every prompt when there is no readable stack' do
      repo.join('.git', 'reftable', 'tables.list').delete

      expect(shell(calls: 3, output: "main\n")).to eq(%w[main main main])
      expect(git_calls).to eq(3)
    end
  end

  it 'unsets the segment outside a repository' do
    outside = @root.join('outside')
    outside.mkpath

    expect(shell(cwd: outside)).to eq(['UNSET'])
    expect(git_calls).to eq(0)
  end
end
