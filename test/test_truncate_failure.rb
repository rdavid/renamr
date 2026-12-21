# frozen_string_literal: true

# vi: et lbr sw=2 ts=2 tw=79 wrap
# SPDX-FileCopyrightText: 2026 David Rabkin
# SPDX-License-Identifier: 0BSD

require 'minitest/autorun'
require_relative '../lib/renamr/truncate'

# Defines failure tests for TruncateAction.
class TestTruncateFailure < Minitest::Test
  def test_validation
    assert_raises(RuntimeError) { Renamr::TruncateAction.new(nil) }
  end
end
