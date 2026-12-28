# The Väja language

## Principles

- Everything is modules and functions
- All standard library functions are curried, `String.contains("a")` returns a function waiting for the string
- All data types are immutable
- `map`, `filter` and `reduce` are used for sequence operations
- No OOP or inheritance
- No self/this
- Variables cannot be reassigned


## Syntax basics

```
# A comment
let a = 1  # a trailing comment
let b = 2; let c = 3
let total = a + \
  b
```

Statements end at a newline or `;`, a `\` at the end of a line continues the statement. Arrays, hashmaps and call arguments can span lines and accept a trailing comma.


## Types

```
1          # integer, 64 bit
1.1        # float
"hello"    # string
true       # boolean
nil
[1, 2, 3]  # array
{"a": 1}   # hashmap
```

Integer results outside 64 bits return the error `Integer overflow`.

### Strings

```
"hello " ++ "world"
"a string
can span lines"
```

Supported escapes are `\"`, `\\`, `\n` and `\t`, any other escape is a parse error. Write `"\\d"` for a backslash followed by `d`, for example in a regex.

### Arrays

```
let animals = ["bird", "horse", "cat"]
animals[0]  # "bird"
animals ++ ["cow"]  # ["bird", "horse", "cat", "cow"]
```

### HashMaps

```
let weather = {"monday": "Rain", "tuesday": "Cloudy"}
weather.monday  # "Rain"
weather["tuesday"]  # "Cloudy"
HashMap.insert("wednesday", "Sun", weather)  # a new hashmap
```

Keys are strings. A key is an expression, so `{name: 1}` uses the variable `name` as key.


## Variables

```
let msg = "hello"
let _ignored = 1
```

Names starting with `_` are discarded, their value is still evaluated.

### Destructuring

```
let [first] = ["red", "blue"]  # first is "red"
let [[x, y], _label] = [[10, 20], "corner"]  # y is 20
```

Patterns hold names and nested arrays.


## Functions

```
let double = fn (x) -> x * 2

fn hello(name)
  let greeting = "hello "
  greeting ++ name
end

fn adder(x)
  fn (y) -> x + y
end
adder(1)(2)  # 3
```

The arrow form takes one expression. In the `fn`/`end` form the last statement is returned, `return` is optional. Parameters named `_` or starting with `_` are ignored.

A function must be called with all its arguments. To curry your own function, return a closure as `adder` does.

### Pattern matching

```
fn hello("john") -> "john sings"
fn hello([]) -> "nobody"
fn hello(name) -> name ++ " listens"

hello("john")  # "john sings"
hello("paul")  # "paul listens"
```

The first matching clause is used. Values, arrays and hashmaps match by [equality](#equality), a name matches anything. Names inside a pattern do not bind, `fn first([1, x])` never matches.

### Pipes and composition

```
[1, 2, 3] \
|> Array.map(fn (x) -> x * 2) \
|> Array.filter(fn (x) -> x > 2)  # [4, 6]

let trimAndCapitalize = String.capitalize << String.trim
trimAndCapitalize("  hello")  # "Hello"
```

`x |> f(a)` calls `f(a, x)`, `f <| x` calls `f(x)`. `(f << g)(x)` is `f(g(x))`, `(f >> g)(x)` is `g(f(x))`.

### Recursion

Recursion is limited to roughly 2000 calls, deeper returns the error `Maximum recursion depth exceeded`.


## Control flow

```
let value = if (1 > 2) "yes" else "no" end
if (false) 1 end  # nil

case (1 > 2)
    of true -> "It was true"
    of _ -> "Anything else"
end
```

The `if` condition must be a boolean, `nil` counts as `false`. `case` tries its clauses in order and matches like function patterns.


## Equality

```
1 == 1.0  # true
1 == "1"  # false
[1, [2]] == [1, [2]]  # true
{"a": 1, "b": 2} == {"b": 2, "a": 1}  # true
```

Arrays and hashmaps compare by content, functions only equal themselves.


## Operators

| Operator           | Meaning                                  |
| ------------------ | ---------------------------------------- |
| `==` `!=`          | Equality, inequality                     |
| `<` `>` `<=` `>=`  | Comparison of numbers                    |
| `and` `or` `not`   | Logic on booleans                        |
| `+` `-` `*` `/`    | Arithmetic, `-` is also negation         |
| `%`                | Floored modulo, `-7 % 3` is `2`          |
| `**`               | Exponent                                 |
| `++`               | Concatenate strings or arrays            |
| `\|>` `<\|`        | Pipe left to right, right to left        |
| `<<` `>>`          | Compose right to left, left to right     |

`/` always returns a float. Division or modulo by zero returns the error `Division by zero`.

Operators bind from loosest to tightest:

1. `or`
2. `and`
3. `==`, `!=`
4. `<`, `>`, `<=`, `>=`
5. `+`, `-`, `|>`, `<|`
6. `*`, `/`, `%`, `**`, `++`
7. prefix `-` and `not`
8. `<<`, `>>`
9. calls
10. indexing and `.`


## Errors

Errors are values. An error in an operand, argument, `let`, condition or callback (such as in `Array.map`) stops evaluation and is returned. A file that ends in an error prints it and exits with 1.


## Imports

```
import Shapes  # reads Shapes.vaja next to the file being run
Shapes.double(2)
```


## Macros

```
let unless = macro (condition, body)
  quote(if (not unquote(condition)) unquote(body) end)
end

unless(1 > 2, "ran")  # "ran"
```

A macro gets its arguments as code. `quote` turns code into a value, `unquote` inserts a value into quoted code.


## Unit tests

```
let suite = UnitTest.suite
let test = UnitTest.test
let setup = UnitTest.setup

suite("Counter", [
  setup(fn () -> {"start": 1}),
  test("state comes from setup", fn (state) -> state.start == 1),
  test("doubles", fn () -> UnitTest.assertEqual([2, 4], Array.map(fn (x) -> x * 2, [1, 2]))),
  test("unknown name", fn () -> UnitTest.assertError(fn () -> foo, "Name foo is not defined"))
])
```

A test file ends in a suite or an array of suites. A test passes when it returns `true`. `setup` runs before each test and its result is passed as `state`.

| Function                        | Description                                        |
| ------------------------------- | -------------------------------------------------- |
| `suite(name, tests)`            | A suite of tests and an optional setup             |
| `test(name, fn)`                | A test                                             |
| `setup(fn)`                     | Builds the state for each test                     |
| `assertEqual(expected, actual)` | `true`, or an error showing both values            |
| `assertError(fn, message)`      | `true` if `fn()` returns an error with `message`   |

Run tests with `./bin/vaja --test <files or directories>`. Directories are searched for `test_*.vaja` files, and the run exits with 1 on any failure.


## Builtin reference

Module functions are curried and take the data last. `filter` callbacks must return a boolean.

### Functions

| Function          | Description                                 |
| ----------------- | ------------------------------------------- |
| `print(value)`    | Prints a value                              |
| `type(value)`     | The type name, such as `"integer"`          |
| `identity(value)` | Returns `value`                             |
| `always(value)`   | A function that always returns `value`      |
| `exit()`          | Exits the program                           |

### Array

| Function                         | Description                            |
| -------------------------------- | -------------------------------------- |
| `len(array)`                     | Number of elements                     |
| `head(array)`                    | First element                          |
| `last(array)`                    | Last element                           |
| `tail(array)`                    | Every element but the first            |
| `map(fn, array)`                 | `fn(element)` for each element         |
| `filter(fn, array)`              | Elements where `fn(element)` is `true` |
| `reduce(fn, initial, array)`     | Folds with `fn(acc, element)`          |
| `push(value, array)`             | Adds `value` at the end                |
| `append(first, second)`          | `first ++ second`                      |
| `deleteAt(index, array)`         | Removes the element at `index`         |
| `replaceAt(index, value, array)` | Replaces the element at `index`        |
| `contains(value, array)`         | `true` if an element equals `value`    |

### String

| Function                      | Description                                  |
| ----------------------------- | -------------------------------------------- |
| `len(string)`                 | Length                                       |
| `split(separator, string)`    | Array of parts                               |
| `join(separator, array)`      | Joins the elements                           |
| `append(first, second)`       | `first ++ second`                            |
| `map(fn, string)`             | `fn(character)` for each character           |
| `filter(fn, string)`          | Characters where `fn(character)` is `true`   |
| `reduce(fn, initial, string)` | Folds with `fn(acc, character)`              |
| `slice(from, to, string)`     | Characters from `from` up to `to`            |
| `left(count, string)`         | The first `count` characters                 |
| `right(count, string)`        | The last `count` characters                  |
| `contains(part, string)`      | `true` if `part` occurs in `string`          |
| `toUpper(string)`             | Upper case                                   |
| `toLower(string)`             | Lower case                                   |
| `capitalize(string)`          | First letter upper case                      |
| `trim(string)`                | Without surrounding whitespace               |
| `toArray(string)`             | Array of characters                          |

### HashMap

| Function                       | Description                              |
| ------------------------------ | ---------------------------------------- |
| `len(hashmap)`                 | Number of keys                           |
| `empty()`                      | `{}`                                     |
| `get(key, default, hashmap)`   | The value for `key`, or `default`        |
| `hasKey(key, hashmap)`         | `true` if `key` exists                   |
| `insert(key, value, hashmap)`  | Sets `key`                               |
| `update(key, value, hashmap)`  | Sets an existing `key`                   |
| `remove(key, hashmap)`         | Removes `key`                            |
| `map(fn, hashmap)`             | Each value replaced by `fn(key, value)`  |
| `filter(fn, hashmap)`          | Entries where `fn(key, value)` is `true` |
| `reduce(fn, initial, hashmap)` | Folds with `fn(acc, value, key)`         |
| `toArray(hashmap)`             | Array of `[key, value]` pairs            |

### Http

| Function                                   | Description                                  |
| ------------------------------------------ | -------------------------------------------- |
| `createServer()`                           | A new server                                 |
| `addHandler(fn, server)`                   | Sets `fn(request)` as handler                |
| `listen(port, server)`                     | Serves on `0.0.0.0`                          |
| `call(url, method, body, headers, server)` | Runs the handler without a network, in tests |

The request is a hashmap with `path`, `query`, `method`, `body` and `headers`, among others. The handler returns `{"status": 200, "body": "...", "headers": [["name", "value"]]}`.

### IO

| Function                   | Description         |
| -------------------------- | ------------------- |
| `readFile(path)`           | The file content    |
| `writeFile(content, path)` | Writes `content`    |

### Regex

| Function                  | Description                                          |
| ------------------------- | ---------------------------------------------------- |
| `fromString(pattern)`     | A regex                                              |
| `contains(regex, string)` | `true` if the regex matches                          |
| `find(regex, string)`     | Capture groups of a match at the start, or `[]`      |

### JSON

| Function           | Description          |
| ------------------ | -------------------- |
| `toJSON(value)`    | A JSON string        |
| `fromJSON(string)` | The parsed value     |

### Base64

| Function         | Description    |
| ---------------- | -------------- |
| `encode(string)` | Base64 encoded |
| `decode(string)` | Base64 decoded |
