# frozen_string_literal: true

# vi: et lbr sw=2 ts=2 tw=79 wrap
# SPDX-FileCopyrightText: 2026 David Rabkin
# SPDX-License-Identifier: 0BSD

require 'minitest/autorun'
require 'open3'
require 'rbconfig'
require 'tmpdir'
require_relative '../lib/renamr/configurator'

# Defines failure tests for Configurator.
class TestConfiguratorFailure < Minitest::Test
  BIN = File.expand_path('../bin/renamr', __dir__)

  def test_extra_argument
    [['dir'], ['--act', 'dir'], ['dir', '--act'], ['--', 'dir']].each do |arg|
      ARGV.replace(['--wid', '20', *arg])
      err = assert_raises(RuntimeError) { Renamr::Configurator.new }

      assert_match(/Unexpected argument: dir\./, err.message)
    end
  end

  def test_dst_without_src
    ARGV.replace(['--wid', '20', '--dst', 'x'])
    err = assert_raises(RuntimeError) { Renamr::Configurator.new }

    assert_match(/--dst only together with --src/, err.message)
  end

  def test_current_directory_survives
    Dir.mktmpdir do |dir|
      File.write(File.join(dir, 'A B.txt'), '')
      out, sta = Open3.capture2e(
        RbConfig.ruby, BIN, '--wid', '60', '/other', '--act', chdir: dir
      )

      assert_equal(1, sta.exitstatus, out)
      assert_equal(['A B.txt'], Dir.children(dir))
    end
  end
end
