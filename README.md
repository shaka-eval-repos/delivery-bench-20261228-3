# Ledger

Adds up account balances from dated CSV files.

```sh
ruby bin/ledger report january.csv
```

- [Command-line contract](docs/cli.md): input, output, options, and errors.
- `Ledger::Digest` builds the weekly email from the same report.

Run the suite with `bin/validate`.
