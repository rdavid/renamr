# frozen_string_literal: true

# vi: et lbr sw=2 ts=2 tw=79 wrap
# SPDX-FileCopyrightText: 2018-2026 David Rabkin
# SPDX-License-Identifier: 0BSD

require 'io/console'
require 'optparse'

module Renamr
  # Parses and validates command-line options.
  class Configurator
    DIC = [
      ['-a', '--act',     'Performs actual renaming.',          :act],
      ['-d', '--dir dir', 'Sets the directory to process.',     :dir],
      ['-l', '--lim',     'Limits file name length.',           :lim],
      ['-m', '--mod',     'Prepends file modification time.',   :mod],
      ['-r', '--rec',     'Processes directories recursively.', :rec],
      ['-s', '--src src', 'Sets the string to replace.',        :src],
      ['-t', '--dst dst', 'Sets the replacement string.',       :dst],
      ['-w', '--wid wid', 'Sets the output table width.',       :wid]
    ].freeze

    def add_simple(opt, key)
      f, p, d = DIC.find { |_, _, _, k| k == key }
      opt.on(f, p, d) { |i| @options[key] = i }
    end

    def add_cut(opt)
      msg = 'Removes len characters starting at pos.'
      opt.on('-c', '--cut pos,len', Array, msg) do |l|
        @options[:pos] = l[0]
        @options[:len] = l[1]
      end
    end

    def add_prepend(opt)
      opt.on('-p', '--prepend str,beg', Array, 'Prepends a string.') do |l|
        @options[:pre] = l[0]
        @options[:beg] = l[1].nil? ? 0 : l[1].to_i
      end
    end

    def add_version(opt)
      opt.on('-v', '--version', 'Shows the version.') do
        puts "#{File.basename($PROGRAM_NAME)} #{VERSION} #{DATE}"
        exit
      end
    end

    def add(opt)
      add_simple(opt, :act)
      add_cut(opt)
      %i[dir lim mod].each { |k| add_simple(opt, k) }
      add_prepend(opt)
      %i[rec src dst].each { |k| add_simple(opt, k) }
      add_version(opt)
      add_simple(opt, :wid)
    end

    def initialize
      @options = {}
      ARGV.map! { |a| utf(a) }
      OptionParser.new do |o|
        o.banner = "Usage: #{File.basename($PROGRAM_NAME)} [options]."
        add(o)
      end.parse!
      reject_misuse
      validate
    end

    # Rejects options that would not do what the user asked for. A directory
    # given without the dir option would leave the current one to be processed.
    # A replacement without a string to replace would have no effect.
    def reject_misuse
      arg = ARGV.first
      raise "Unexpected argument: #{arg}. Use --dir to set a directory." if arg
      raise 'Use --dst only together with --src.' if src.nil? && !dst.nil?
    end

    def validate
      if dir.nil?
        @options[:dir] = utf(Dir.pwd)
      else
        raise "No such directory: #{dir}." unless File.directory?(dir)

        @options[:dir] = File.expand_path(dir)
      end
      raise "Table width must be at least 15 characters: #{wid}." if wid < 15
    end

    # Marks str as UTF-8 when the locale defines no encoding for its
    # characters, as under cron or in a minimal container.
    def utf(str)
      enc = [Encoding::US_ASCII, Encoding::BINARY]
      enc.include?(str.encoding) ? str.dup.force_encoding('UTF-8') : str
    end

    def act?
      @options[:act]
    end

    def rec?
      @options[:rec]
    end

    def lim?
      @options[:lim]
    end

    def mod?
      @options[:mod]
    end

    def dir
      @options[:dir]
    end

    def src
      @options[:src]
    end

    def dst
      @options[:dst]
    end

    def pre
      @options[:pre]
    end

    def beg
      @options[:beg]
    end

    def pos
      @options[:pos]
    end

    def len
      @options[:len]
    end

    # Returns the width of the console con, or 79 columns when there is no
    # console or it does not tell its width.
    def columns(con)
      col = con.nil? ? 0 : con.winsize.last
      col.positive? ? col : 79
    rescue SystemCallError
      79
    end

    # Returns the table width. Defaults to the terminal width.
    def wid
      @options[:wid].nil? ? columns(IO.console) : @options[:wid].to_i
    end
  end
end
