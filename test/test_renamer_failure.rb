# frozen_string_literal: true

# vi: et lbr sw=2 ts=2 tw=79 wrap
# SPDX-FileCopyrightText: 2026 David Rabkin
# SPDX-License-Identifier: 0BSD

require 'minitest/autorun'
require 'open3'
require 'rbconfig'
require 'tmpdir'
require_relative '../lib/renamr'

# Defines failure tests for Renamer and the renamr command. Forces a rename to
# fail on every platform by sending it to a directory that does not exist.
class TestRenamerFailure < Minitest::Test
  BAD = 'no/such.txt'
  BIN = File.expand_path('../bin/renamr', __dir__)
  LIB = File.expand_path('../lib/renamr', __dir__)

  # Passes a directory with one file to the block and checks that the file
  # keeps its name.
  def with_file
    Dir.mktmpdir do |dir|
      File.write(File.join(dir, 'A B.txt'), '')
      yield dir

      assert_equal(['A B.txt'], Dir.children(dir))
    end
  end

  # Runs the command on dir in a new process with broken renames.
  def run_bin(dir)
    src = <<~RUBY
      Renamr::Renamer.define_method(:unique) { |*| #{BAD.dump} }
      load #{BIN.dump}
    RUBY
    Open3.capture2e(
      RbConfig.ruby, '-r', LIB, '-e', src, '--',
      '--wid', '60', '--act', '--dir', dir
    )
  end

  def test_rename
    with_file do |dir|
      ARGV.replace(['--wid', '60', '--act', '--dir', dir])
      ren = Renamr::Renamer.new
      ren.define_singleton_method(:unique) { |*| BAD }
      out, = capture_io { ren.do }

      assert_predicate(Renamr::Reporter, :failed?)
      assert_match(/Real: 1 failed/, out)
      assert_match(/Errno::ENOENT/, out)
    end
  end

  # Runs renamr with arg on dir and returns its report.
  def run_renamr(dir, *arg)
    ARGV.replace(['--wid', '60', '--act', '--dir', dir, *arg])
    capture_io { Renamr::Renamer.new.do }.first
  end

  def test_short_name
    Dir.mktmpdir do |dir|
      ['A.txt', 'Long Name.txt'].each { |n| File.write(File.join(dir, n), '') }
      out = run_renamr(dir, '--prepend', 'x,8')

      assert_match(/Real: 1 moved, 1 failed/, out)
      assert_equal(['A.txt', 'long-namxe.txt'], Dir.children(dir).sort)
    end
  end

  def test_unreadable_directory
    Dir.mktmpdir do |dir|
      sub = File.join(dir, 'A Sub')
      Dir.mkdir(sub, 0o000)
      skip('Permissions have no effect.') if File.readable?(sub)
      File.write(File.join(dir, 'B C.txt'), '')
      out = run_renamr(dir, '--rec')

      assert_match(/Real: 1 moved, 1 failed/, out)
      assert_equal(['A Sub', 'b-c.txt'], Dir.children(dir).sort)
    end
  end

  def test_exit_status
    with_file do |dir|
      out, sta = run_bin(dir)

      assert_equal(1, sta.exitstatus, out)
    end
  end
end
