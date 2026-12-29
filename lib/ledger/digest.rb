# frozen_string_literal: true

require_relative 'parser'
require_relative 'report'

module Ledger
  # The weekly email body. The mailer calls this with the week's CSV text.
  class Digest
    def self.body(text, account = nil)
      "Balances this week\n\n#{Report.new(Parser.parse(text, 'digest'), account).to_text}"
    end
  end
end
