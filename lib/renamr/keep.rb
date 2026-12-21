# frozen_string_literal: true

# vi: et lbr sw=2 ts=2 tw=79 wrap
# SPDX-FileCopyrightText: 2026 David Rabkin
# SPDX-License-Identifier: 0BSD

require_relative 'action'

module Renamr
  # Rejects a name that has nothing but hyphens left before its extension.
  # This happens when no character of the original name has an ASCII form.
  class KeepAction < Action
    def do(src)
      src[/\A[^.]*/].delete('-').empty? ? nil : src
    end
  end
end
