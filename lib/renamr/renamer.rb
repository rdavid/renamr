# frozen_string_literal: true

# vi: et lbr sw=2 ts=2 tw=79 wrap
# SPDX-FileCopyrightText: 2018-2026 David Rabkin
# SPDX-License-Identifier: 0BSD

require 'fileutils'
require_relative 'configurator'
require_relative 'factory'
require_relative 'reporter'

module Renamr
  # Renames files using configured rules.
  class Renamer
    def initialize
      @cfg = Configurator.new
      @fac = ActionsFactory.new(@cfg)
    end

    # Renames each source to its destination when the act option is set, then
    # prints the report. Reports a failure and keeps going on errors. A
    # destination can also be the error that prevented finding a new name.
    def move(dir, dat) # rubocop:disable Metrics/MethodLength, Metrics/AbcSize
      rep = Reporter.new(File.expand_path(dir))
      dat.each do |src, dst|
        if src == dst
          rep.add(File.basename(src), '')
          next
        end
        begin
          raise dst if dst.is_a?(StandardError)

          File.rename(src, dst) if @cfg.act?
          rep.add(File.basename(src), File.basename(dst))
        rescue StandardError => e
          rep.add(File.basename(src), e)
          msg = ": #{e}"
          msg += " (#{e.class})" if e.class
          msg += "\n\t#{e.backtrace.join("\n\t")}"
          puts msg
        end
      end
      rep.do
    end

    # Returns true when nme is taken in the directory of src. A name is taken
    # when an earlier source moves to it, which dst lists, or when a file
    # other than src already has it on disk. On a case-insensitive file system
    # src itself has it when only the case differs. A link and its target are
    # identical too, but have different names.
    def held?(dst, src, nme)
      pth = File.join(File.dirname(src), nme)
      own = File.basename(src).casecmp?(nme) && File.identical?(src, pth)
      dst.include?(nme) || (File.exist?(pth) && !own)
    end

    # Appends an increasing index to the name until it is no longer taken.
    # Shortens the name when the index would push it over the length limit.
    def unique(dat, src, nme)
      dst = dat.map(&:last).grep(String) { |d| File.basename(d) }
      return nme unless held?(dst, src, nme)

      ext = File.extname(nme)
      bas = File.basename(nme, ext)
      0.step do |i|
        sfx = "-#{i}#{ext}"
        len = [ActionsFactory::LIMIT - sfx.length, 0].max
        n = bas[0, len].sub(/-+$/, '') + sfx
        return n unless held?(dst, src, n)
      end
    end

    # Runs nme through the actions and returns the result. When an action
    # rejects the name, returns nil with the lim option, so the entry is
    # skipped, and the unchanged name otherwise.
    def convert(act, nme)
      out = nme
      act.each { |a| a.set(nme) }
      act.each { |a| break if (out = a.do(out)).nil? } # rubocop:disable Style/CombinableLoops
      out.nil? && !@cfg.lim? ? nme : out
    end

    # Returns true when src is a directory to descend into. Leaves out
    # symbolic links, since they can lead outside dir or form a loop.
    def descend?(src)
      @cfg.rec? && File.directory?(src) && !File.symlink?(src)
    end

    # Adds the source and the destination of the entry nme of dir to dat.
    # Descends into the entry first when needed. Adds nothing when an action
    # drops the name, and the error instead of the destination on a failure.
    def plan(act, dat, dir, nme)
      src = File.join(dir, nme)
      do_dir(src) if descend?(src)
      out = convert(act, nme)
      dat << [src, File.join(dir, unique(dat, src, out))] unless out.nil?
    rescue StandardError => e
      dat << [src, e]
    end

    # Computes new names for the entries of dir and passes them to move.
    # Skips hidden entries. Reads names as UTF-8 in any locale, since the
    # actions compare them with UTF-8 characters.
    def do_dir(dir)
      raise "No such directory: #{dir}." unless File.directory?(dir)

      dat = []
      act = @fac.produce(dir)
      ent = Dir.entries(dir, encoding: 'UTF-8')
      ent.reject { |f| f.start_with?('.') }.sort.each do |nme|
        plan(act, dat, dir, nme)
      end
      move(dir, dat) if dat.any?
    end

    def do
      Reporter.init(@cfg.act?, @cfg.wid)
      do_dir(@cfg.dir)
      Reporter.final
    end
  end
end
