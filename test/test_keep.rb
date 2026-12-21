# frozen_string_literal: true

# vi: et lbr sw=2 ts=2 tw=79 wrap
# SPDX-FileCopyrightText: 2026 David Rabkin
# SPDX-License-Identifier: 0BSD

require 'minitest/autorun'
require_relative '../lib/renamr/keep'

# Defines tests for KeepAction.
class TestKeep < Minitest::Test
  def setup
    @act = Renamr::KeepAction.new
  end

  def test_readable
    ['a.txt', '-1-.txt', 'a', '^.txt'].each do |nme|
      assert_equal(nme, @act.do(nme))
    end
  end

  def test_unreadable
    ['.txt', '---.txt', '--', ''].each { |nme| assert_nil(@act.do(nme)) }
  end
end
