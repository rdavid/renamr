# frozen_string_literal: true

# vi: et lbr sw=2 ts=2 tw=79 wrap
# SPDX-FileCopyrightText: 2018-2026 David Rabkin
# SPDX-License-Identifier: 0BSD

require 'terminal-table'
require_relative 'action'
require_relative 'timer'
require_relative 'utils'

module Renamr
  # Prints a table of old and new names for each directory and a final
  # summary line. Keeps the counters in class variables, so the summary covers
  # every directory.
  # rubocop:disable-next Style/ClassVars
  class Reporter
    @@tim = Timer.new

    # Resets the counters and sets the mode and the table width.
    def self.init(act, wid)
      @@sta = { moved: 0, unaltered: 0, failed: 0 }
      @@act = act
      @@tbl = wid
      @@ttl = wid - 4
      @@str = (wid - 7) / 2
    end

    def initialize(dir)
      @dir = dir
      @row = []
    end

    def add(lhs, rhs)
      if rhs.is_a?(StandardError)
        tag = :failed
        rhs = "#{rhs.message} (#{rhs.class})"
      elsif rhs == ''
        tag = :unaltered
      else
        tag = :moved
      end
      @@sta[tag] += 1
      @row << [Utils.trim(lhs, @@str), Utils.trim(rhs, @@str)]
    end

    def do
      puts Terminal::Table.new(
        title: Utils.trim(@dir, @@ttl),
        headings: [
          { value: 'src', alignment: :center },
          { value: 'dst', alignment: :center }
        ],
        rows: @row,
        style: { width: @@tbl }
      )
    end

    def self.failed?
      @@sta[:failed].positive?
    end

    def self.stat_out
      out = ''
      @@sta.each do |k, v|
        out += " #{v} #{k}," if v.positive?
      end
      out.chop
    end

    def self.final
      msg = "#{@@act ? 'Real' : 'Test'}:#{stat_out} in #{@@tim.read}."
      msg = Utils.trim(msg, @@ttl)
      puts "| #{msg}#{' ' * (@@ttl - msg.length)} |\n+-#{'-' * @@ttl}-+"
    end
  end
end
