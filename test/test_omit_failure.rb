# frozen_string_literal: true

# vi: et lbr sw=2 ts=2 tw=79 wrap
# SPDX-FileCopyrightText: 2026 David Rabkin
# SPDX-License-Identifier: 0BSD

require 'minitest/autorun'
require_relative '../lib/renamr/omit'

# Defines failure tests for OmitAction.
class TestOmitFailure < Minitest::Test
  def test_validation
    assert_raises(RuntimeError) { Renamr::OmitAction.new(nil) }
  end
end
