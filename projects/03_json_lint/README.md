# 03 — JSON validator and minifier

A strict, single-pass JSON parser that validates a document, reports the first
error with line and column, counts structures, and can emit minified JSON.

## Run

```bash
make
../../build/03_json_lint projects/03_json_lint/valid.json
../../build/03_json_lint --minify projects/03_json_lint/valid.json
../../build/03_json_lint --text '{"ok": true}'
```

## Output

Valid input:

```
valid: nodes=6 objects=2 arrays=1 strings=4 numbers=2 depth=2
```

Invalid input (exit 1):

```
invalid at line 1 column 9 : expected string key
```

`--quiet` suppresses success output. `--minify` prints only the minified
document. Exit status is 0 for valid, 1 for invalid or unreadable input, and 2
for usage errors.

## What is checked

- object keys must be double-quoted strings, followed by `:` and a value
- arrays and objects require commas between elements and no trailing comma
- strings reject raw control characters and unknown escapes
- `\uXXXX` escapes must contain four hexadecimal digits (decoded value is not
  used by this tool)
- numbers follow the JSON grammar: optional `-`, no leading zeros, optional
  fraction, optional exponent
- only `true`, `false`, and `null` literals are accepted
- trailing characters after the top-level value are rejected
- nesting deeper than 64 is rejected

## Implementation notes

- `Json.parse(depth)` is one self-recursive method; separate `parse_array` and
  `parse_object` methods would be mutually recursive and cannot be declared in
  Bhailang.
- The parser never builds a tree. It validates tokens and records counts, which
  keeps memory flat regardless of document shape.
- `minify()` is a separate byte pass that drops whitespace only outside strings.

## Limits

- The whole document is loaded into memory.
- No JSON Pointer, key extraction, or pretty-printing yet.
- Unicode escapes are validated but not decoded.
