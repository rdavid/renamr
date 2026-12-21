# frozen_string_literal: true

# vi: et lbr sw=2 ts=2 tw=79 wrap
# SPDX-FileCopyrightText: 2026 David Rabkin
# SPDX-License-Identifier: 0BSD

require 'minitest/autorun'
require 'tmpdir'
require_relative '../lib/renamr'

# Defines tests for the way Renamer treats symbolic links.
class TestRenamerLink < Minitest::Test
  # Runs renamr with arg on dir and returns its report.
  def run_renamr(dir, *arg)
    ARGV.replace(['--wid', '60', '--dir', dir, *arg])
    capture_io { Renamr::Renamer.new.do }.first
  end

  # Creates a symbolic link or skips the test where the system forbids it.
  def link(src, dst)
    File.symlink(src, dst)
  rescue NotImplementedError, SystemCallError
    skip('Symbolic links are unavailable.')
  end

  def test_outside
    Dir.mktmpdir do |dir|
      Dir.mktmpdir do |out|
        File.write(File.join(out, 'Out Side.txt'), '')
        link(out, File.join(dir, 'My Link'))
        run_renamr(dir, '--act', '--rec')

        assert_equal(['my-link'], Dir.children(dir))
        assert_equal(['Out Side.txt'], Dir.children(out))
      end
    end
  end

  def test_loop
    Dir.mktmpdir do |dir|
      File.write(File.join(dir, 'A B.txt'), '')
      link('.', File.join(dir, 'loop'))

      assert_match(/Test: 1 moved, 1 unaltered/, run_renamr(dir, '--rec'))
    end
  end

  def test_target_survives
    Dir.mktmpdir do |dir|
      File.write(File.join(dir, 'a-b.txt'), 'data')
      link('a-b.txt', File.join(dir, 'A B.txt'))
      run_renamr(dir, '--act')

      assert_equal(['a-b-0.txt', 'a-b.txt'], Dir.children(dir).sort)
      assert_equal('data', File.read(File.join(dir, 'a-b.txt')))
    end
  end

  def test_case
    Dir.mktmpdir do |dir|
      File.write(File.join(dir, 'ABC.txt'), '')
      run_renamr(dir, '--act')

      assert_equal(['abc.txt'], Dir.children(dir))
    end
  end
end
