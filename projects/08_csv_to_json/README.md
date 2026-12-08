# 08 — CSV to JSON

Quote-aware CSV tokenizer producing a JSON array of objects (first row is the
header) or, with `--no-header`, an array of arrays.

```bash
./build/08_csv_to_json data.csv
./build/08_csv_to_json --text "a,b\n1,2"
./build/08_csv_to_json --no-header data.csv
```

Handles quoted fields containing commas and escaped quotes (`""`), trims
`\r`, and emits numbers unquoted. Empty input yields `[]`.