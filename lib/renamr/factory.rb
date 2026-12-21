# frozen_string_literal: true

# vi: et lbr sw=2 ts=2 tw=79 wrap
# SPDX-FileCopyrightText: 2018-2026 David Rabkin
# SPDX-License-Identifier: 0BSD

require_relative 'ascii_validator'
require_relative 'auto_localization'
require_relative 'char'
require_relative 'date'
require_relative 'downcase'
require_relative 'keep'
require_relative 'manual_localization'
require_relative 'omit'
require_relative 'point'
require_relative 'prepend'
require_relative 'prepend_date'
require_relative 'remove'
require_relative 'rutoen'
require_relative 'substitute'
require_relative 'trim'
require_relative 'truncate'

module Renamr
  # Builds an action pipeline for a directory.
  class ActionsFactory
    LIMIT = 143 # Matches the Synology eCryptfs limitation.

    def initialize(cfg)
      @cfg = cfg
    end

    # Returns the ordered actions to apply to every name in dir. With the lim
    # option, returns only the actions that shorten long names. Otherwise,
    # PointAction runs first, while the last dot still marks the extension.
    # KeepAction runs before a prefix can hide that nothing else is left.
    def produce(dir) # rubocop:disable Metrics/AbcSize
      if @cfg.lim?
        [
          OmitAction.new(LIMIT),
          TruncateAction.new(LIMIT)
        ]
      else
        [
          PointAction.new(dir),
          @cfg.pos.nil? ? nil : RemoveAction.new(@cfg.pos, @cfg.len),
          @cfg.src.nil? ? nil : SubstituteAction.new(@cfg.src, @cfg.dst),
          ManualLocalizationAction.new,
          DowncaseAction.new,
          CharAction.new,
          RuToEnAction.new,
          AutoLocalizationAction.new,
          KeepAction.new,
          @cfg.mod? ? PrependDateAction.new(dir) : nil,
          @cfg.pre.nil? ? nil : PrependAction.new(@cfg.beg, @cfg.pre),
          ASCIIValidatorAction.new,
          TrimAction.new,
          TruncateAction.new(LIMIT),
          DateAction.new
        ].compact
      end
    end
  end
end
