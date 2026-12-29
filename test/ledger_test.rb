# frozen_string_literal: true

require 'json'
require 'tempfile'
require 'minitest/autorun'
require 'stringio'
require_relative '../lib/ledger/cli'
require_relative '../lib/ledger/digest'

class LedgerTest < Minitest::Test
  CSV = "2026-01-05,rent,-900.00\n2026-01-31,sales,1200.50\n2026-02-01,sales,10.00\n"

  def ledger(*arguments, input: CSV)
    out = StringIO.new
    err = StringIO.new
    [Ledger::CLI.new(arguments, out:, err:, input: StringIO.new(input)).run, out.string, err.string]
  end

  def test_report
    assert_equal [0, "rent: -900.00\nsales: 1210.50\n", ''], ledger('report', '-')
  end

  def test_account_filter
    assert_equal [0, "rent: -900.00\n", ''], ledger('report', '-', '--account=rent')
  end

  def test_errors
    assert_equal [2, '', "ledger: unknown option: --nope\n"], ledger('report', '--nope', '-')
    assert_equal [2, '', "ledger: -:1: invalid entry\n"], ledger('report', '-', input: "2026-02-30,rent,1.00\n")
  end

  def test_digest
    assert_equal "Balances this week\n\nrent: -900.00\n", Ledger::Digest.body(CSV, 'rent')
  end

  def test_monthly_json_across_files
    Tempfile.create do |file|
      file.write("2025-12-31,old,2.00\n2026-01-01,sales,0.01\n2026-01-15,zero,1.23\n2026-01-16,zero,-1.23\n")
      file.flush
      result = ledger('report', '--format=text', file.path, '--since', '2026-01-01',
                      '-', '--until=2026-01-31', '--format', 'json')
      expected = { since: '2026-01-01', until: '2026-01-31', balances: { rent: -90000, sales: 120051 } }
      assert_equal [0, JSON.generate(expected) + "\n", ''], result
    end
  end

  def test_open_bounds_and_empty_json
    assert_equal [0, %({"since":null,"until":null,"balances":{}}\n), ''],
                 ledger('report', '--format=json', '-', input: '')
    assert_equal [0, %({"since":"2026-02-01","until":null,"balances":{"sales":1000}}\n), ''],
                 ledger('report', '-', '--since=2026-02-01', '--format=json')
    assert_equal [0, "rent: -900.00\n", ''], ledger('report', '--until', '2026-01-05', '-')
  end

  def test_single_day_with_repeated_options_and_account
    assert_equal [0, "sales: 1200.50\n", ''],
                 ledger('report', '--since=2026-02-01', '-', '--account', 'sales', '--since=2026-01-31',
                        '--until', '2026-01-31', '--format=text')
  end

  def test_invalid_report_options
    [%w[--since 2026-1-01], %w[--until 2026-02-29], %w[--since=20260101],
     %w[--until=2026-01-01x], %w[--since=2026-02-01 --until=2026-01-31],
     %w[--format=csv], %w[--format], %w[--since], %w[--until]].each do |args|
      status, out, err = ledger('report', '-', *args)
      assert_equal [2, ''], [status, out], args.inspect
      assert_match(/\Aledger: [^\n]+\n\z/, err)
    end
  end

  def test_invalid_row_outside_range
    assert_equal [2, '', "ledger: -:4: invalid entry\n"],
                 ledger('report', '--format=json', '--until=2026-01-31', '-',
                        input: CSV + "2026-02-02,other,bad\n")
  end
end
