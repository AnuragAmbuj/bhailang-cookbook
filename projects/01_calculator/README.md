# 01 — Expression calculator

A recursive-descent integer calculator. This is the smallest project in the
cookbook and the clearest example of parser state as a value struct.

## Run

```bash
make
../../build/01_calculator "2 + 3 * 4" "(2+3)*4" "2^10" "-3^2"
```

Output:

```
2 + 3 * 4 = 14
(2+3)*4 = 20
2^10 = 1024
-3^2 = -9
```

## Grammar

Precedence climbing, lowest to highest:

| Operators | Precedence | Associativity |
|-----------|-----------:|---------------|
| `+` `-` | 10 | left |
| `*` `/` `%` | 20 | left |
| `^` | 40 | right |
| unary `+` `-` | 30 | prefix |

`-3^2` is `-(3^2)` and `2^3^2` is `2^(3^2)`.

## Implementation notes

- `Parser` holds `src`, `pos`, and the first error; methods advance `khud.pos`.
- One self-recursive `parse(min_prec)` method handles prefix, parentheses, and
  all binary operators. Bhailang requires a function to be declared before its
  first call, so two mutually recursive methods would not compile.
- Division by zero and negative exponents are caught before evaluation and
  reported with a column.
- Exit status is 0 when every argument parses, 1 when any argument fails, and
  2 for usage errors.

## Limits

- Signed 64-bit integers only; overflow is not checked.
- No floats, variables, or functions in expressions.
- Unary minus binds tighter than `*` and `/` but looser than `^`.
