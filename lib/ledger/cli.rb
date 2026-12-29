# frozen_string_literal: true

require_relative 'parser'
require_relative 'report'

module Ledger
  # Runs `ledger`. See docs/cli.md for the contract.
  class CLI
    USAGE = <<~TEXT
      Usage: ledger report [--account NAME] FILE...

        --account NAME   Report only this account.
    TEXT

    def initialize(arguments, out: $stdout, err: $stderr, input: $stdin)
      @arguments = arguments.dup
      @out = out
      @err = err
      @input = input
      @files = []
    end

    def run
      return help if @arguments.include?('--help')

      command = @arguments.shift
      raise Error, "unknown command: #{command}" unless command == 'report'

      parse_options
      raise Error, 'no files given' if @files.empty?

      @out.print Report.new(entries, @account).to_text
      0
    rescue Error => e
      @err.puts "ledger: #{e.message}"
      2
    end

    private

    def help
      @out.print USAGE
      0
    end

    def parse_options
      until @arguments.empty?
        argument = @arguments.shift
        name, value = argument.split('=', 2)
        case name
        when '--account' then @account = value || @arguments.shift || raise(Error, "#{name} needs a value")
        when /\A--/ then raise Error, "unknown option: #{name}"
        else @files << argument
        end
      end
    end

    def entries
      @files.flat_map { |file| Parser.parse(read(file), file) }
    end

    def read(file)
      file == '-' ? @input.read : File.read(file)
    rescue SystemCallError
      raise Error, "cannot read #{file}"
    end
  end
end
