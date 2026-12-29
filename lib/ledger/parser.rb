# frozen_string_literal: true

require 'date'

module Ledger
  class Error < StandardError; end

  Entry = Struct.new(:date, :account, :cents)

  # Reads `YYYY-MM-DD,ACCOUNT,AMOUNT` lines.
  class Parser
    LINE = /\A(\d{4}-\d{2}-\d{2}),([^,]+),(-?)(\d+)\.(\d{2})\z/

    def self.parse(text, name)
      text.each_line(chomp: true).with_index(1).filter_map do |line, number|
        next if line.strip.empty? || line.start_with?('#')

        entry(line) || raise(Error, "#{name}:#{number}: invalid entry")
      end
    end

    def self.entry(line)
      match = LINE.match(line) or return
      cents = (match[4].to_i * 100) + match[5].to_i
      Entry.new(Date.strptime(match[1], '%Y-%m-%d'), match[2], match[3] == '-' ? -cents : cents)
    rescue Date::Error
      nil
    end
  end
end
