## General

## Some principles

- Everything is modules and functions
- All standard library functions are curried, `String.contains("a")` returns a function waiting for the string
- All data types are immutable
- `map`, `filter` and `reduce` are used for sequence operations
- No OOP or inheritance
- No self/this
- Variables cannot be re-assigned


## Supported types

### Integer

```
1
```

Integers are 64 bit, from `-9223372036854775808` to `9223372036854775807`. A result outside that range returns the error `Integer overflow`, and a literal that does not fit is a parse error.

### Float

```
1.1
```

### Nil/Null

```
nil
```

### Strings

Strings are enclosed in `"double quotes"`. These escapes are supported:

| Escape | Character    |
| ------ | ------------ |
| `\"`   | double quote |
| `\\`   | backslash    |
| `\n`   | newline      |
| `\t`   | tab          |

Any other escape, such as `"\q"`, is a parse error, as is a string without a closing quote. Write `"\\d"` to get a backslash followed by `d`, for example in a regex.

### Booleans

```
true
false
```

### Arrays

```
let animals = ["bird", "horse", cat"]
print(animals[0])  # bird
```

Arrays, hashmaps and function call arguments accept a trailing comma.

```
let colors = [
    "red",
    "blue",
]
```

### HashMap

```
let weather = {"monday": "Rain", "tuesday": "Cloudy"}
```

Hashmap keys can be accessed using a dot syntax.

```
let colors = {"red": "FF0000"}
colors.red  # FF0000
```

Adding a new key to hashmap is done by using `HashMap.insert`, which will return a new HashMap.

```
let colors = {}
let colorsWithBlack = HashMap.insert("black", "000000", colors)
```

### Regex

```
let pattern = Regex.fromString("^hello$")
```

## Variable assignment

```
let status = true
let msg = "hello"
let num = 1
let float = 1.1
```

Variables named or starting with `_` are discarded, their value is still evaluated.

If the value is an error, `let` stops there and returns the error.

### Destructing assignment

```
let [firstColor] = ["red", "blue", "purple"]
firstColor  # red
```

Patterns can be nested, and names starting with `_` are skipped:

```
let [[x, y], _label] = [[10, 20], "corner"]
y  # 20
```

A pattern can only hold names and nested arrays, anything else is a parse error. A missing index returns an error such as `Index 1 out of range`.


## Functions

Functions are first class and can be both named and anonymous, Väja supports two types of function syntax:

Arrow syntax for short function declarations, where the last statement are automatically returned:

```
# Assigned to variable a
let a = fn () -> 1
a()  # 1

# Anonymous
map(["John", "Paul", "Ringo", "George"], fn (x) -> x)
```

And fn/end syntax, that allows multiline statments, `return` is optional

```
# Named function
fn hello(name)
  "hello " ++ name
end
hello("Martin")  # "hello Martin"

# Anonymous
map(["John", "Paul", "Ringo", "George"], fn (x)
  return x
end)
```

Closures look like this

```
fn adder(x)
  fn (y) -> x + y
end
adder(1)(2)  # 3
```

Named functions can be pattern matched

```
fn hello("john") -> "john sings"
fn hello("ringo") -> "ringo drums"
hello("john")  # "john sings"

fn hello(name, "whispers") -> name ++ " whispers"
fn hello(name, "sings") -> name ++ " sings"
hello("martin", "sings")  # "martin sings"
```

Parameters named `_` or with a `_` prefix will be ignored

```
fn hello(_) -> 1
fn greet(_name) -> 1
fn welcome(_, _, _) -> 1
```

Calling a function with fewer arguments than it takes returns an arity error, such as `Function with arity 2 called with 1 arguments`. To curry your own function, return a closure as `adder` does above.

### Recursion

Recursion has a depth limit of roughly 2000 calls, less when each call does more nested work. Going deeper returns the error `Maximum recursion depth exceeded` instead of crashing.

## If/else

```
if (1 > 2) 1 end

if (1 > 2)
    1
else
    3
end

let value = if (1 > 2) true else false end

let value2 = if (false) 1 end  # nil
```

The condition must be a boolean. `nil` counts as `false`, any other value returns the error `If condition must be a boolean, got OTInteger`.

## Case

```
case (1 > 2)
    of true -> "It was true"
    of false -> "It was false"
    of _ -> "Anything goes?"
end
```


## Equality

`==` and `!=` work on all types. Arrays are equal when their elements are equal in order, hashmaps when they have the same keys with equal values, in any order. Integers and floats compare by value, so `1 == 1.0` is `true`. Values of different types are never equal, `1 == "1"` is `false`. Quotes are equal when they hold the same code. Functions and other values are only equal to themselves.

```
[1, [2]] == [1, [2]]  # true
{"a": 1, "b": 2} == {"b": 2, "a": 1}  # true
```

Function pattern matching and `case` use the same equality.


## Operator table

| Operator  | Binary                         | Unary                           |
| --------- | ------------------------------ | ------------------------------- |
| `=`       | Assignment                     |                                 |
| `==`      | Equality                       |                                 |
| `!=`      | Inequality                     |                                 |
| `<`       | Less than                      |                                 |
| `>`       | Greater than                   |                                 |
| `<=`      | Less or eqal than              |                                 |
| `>=`      | Greater or eqal than           |                                 |
| `and`     | Logical and                    |                                 |
| `or`      | Logical or                     |                                 |
| `not`     |                                | Logical negation                |
| `+`       | Addition                       |                                 |
| `/`       | Division                       |                                 |
| `-`       | Subtraction                    | Arithmetic negation             |
| `%`       | Modulo                         |                                 |
| `**`      | Exponent                       |                                 |
| `++`      | Inflix increment               |                                 |
| `\|>`     | Pass value to fn L -> R        |                                 |
| `<\|`     | Pass value to fn R -> L        |                                 |
| `<<`      | Functional compositon R -> L   |                                 |
| `>>`      | Functional compositon L -> R   |                                 |

`/` always returns a float, `5 / 2` is `2.5`. `**` returns a float for a negative exponent, `2 ** -1` is `0.5`. `/`, `%` and `**` work on integers and floats.

Dividing or taking the modulo by zero returns the error `Division by zero`, for integers and floats alike.

`%` is floored modulo, so the result has the sign of the right side, like in Python and Lua: `-7 % 3` is `2` and `7 % -3` is `-2`.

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

So `2 + 3 * 4 == 14 and not false` reads as `((2 + (3 * 4)) == 14) and (not false)`.




## Imports

Full import
```
import MyLibrary

MyLibrary.sayHi()
```

IN PROGRESS: Import certain objects
```
from MyLibrary import funcFromMyLibrary

funcFromMyLibrary()
```

## Macros

```
macro (x, y)
    quote(1 + 2)
end
```

| Signature                                                                    |
| ---------------------------------------------------------------------------- |
| `quote: id`                                                                  |
| `unquote: id`                                                                |


## Unittests

A test file ends in a `UnitTest.suite`, or in an array of suites.

```
let suite = UnitTest.suite
let test = UnitTest.test
let setup = UnitTest.setup

suite("Counter", [
  setup(fn () -> {"start": 1}),
  test("state comes from setup", fn (state) -> state.start == 1),
  test("fn/end bodies work too", fn (state)
    let next = state.start + 1
    return next == 2
  end),
  test("doubles", fn () -> UnitTest.assertEqual([2, 4], Array.map(fn (x) -> x * 2, [1, 2]))),
  test("unknown name", fn () -> UnitTest.assertError(fn () -> foo, "Name foo is not defined"))
])
```

| Signature                                                                    |
| ---------------------------------------------------------------------------- |
| `suite: string, array[test]`                                                 |
| `test: string, function`                                                     |
| `setup: function`                                                            |
| `assertEqual: expected, actual`                                              |
| `assertError: function, string`                                              |

- `setup` runs before each test, the value it returns is available as `state` in the test. Without `setup`, `state` is an empty hashmap. If `setup` returns an error, every test in the suite fails with it
- A test passes when its function returns `true`. It fails on `false`, on an error (shown with its message) and on any other value (shown with the value)
- `assertEqual` returns `true`, or an error showing both values
- `assertError` calls a function without arguments and returns `true` if it returned an error with the given message

### Running tests

```
./bin/vaja --test tests/vaja
./bin/vaja --test tests/vaja/test_strings.vaja
```

Directories are searched recursively for `test_*.vaja` files, other files such as modules imported by tests are skipped. Each test file runs from its own directory, so imports and relative paths resolve next to it.

The run exits with 1 if a test fails or crashes, or if a file cannot be read, does not parse or does not end in a suite. Failures are listed again at the end of the output.


## Builtin modules


### Functions

| Signature                                                                    |
| ---------------------------------------------------------------------------- |
| `print: id`                                                                  |
| `type: id`                                                                   |
| `exit`                                                                       |
| `identity: a -> a`                                                           |
| `always: a -> b -> a`                                                        |

`type` returns one of `"integer"`, `"float"`, `"string"`, `"boolean"`, `"nil"`, `"array"`, `"hashmap"`, `"regex"`, `"function"`, `"module"`, `"native"` (such as an Http server) or `"quote"`. Use `Array.len`, `String.len` or `HashMap.len` for lengths.


### Array module

| Signature                                                                    |
| ---------------------------------------------------------------------------- |
| `len: array`                                                                 |
| `head: array`                                                                |
| `last: array`                                                                |
| `map: fn, array`                                                             |
| `filter: fn, array`                                                          |
| `reduce: fn, id, array`                                                      |
| `push: id, array`                                                            |
| `deleteAt: id, array`                                                        |
| `replaceAt: int, id, array`                                                  |
| `tail: array`                                                                |
| `contains: id, array`                                                        |

`head` and `last` return the error `Array is empty` for an empty array, `tail` returns `[]`. `deleteAt`, `replaceAt` and indexing (`arr[5]`) return the error `Index 5 out of range` for an index outside the array, negative indexes included.


### String module

| Signature                                                                    |
| ---------------------------------------------------------------------------- |
| `len: string`                                                                |
| `split: string string`                                                       |
| `join: string, array[string]`                                                |
| `map: fn, string`                                                            |
| `filter: fn, string`                                                         |
| `reduce: fn, id, string`                                                     |
| `append: string, string`                                                     |
| `slice: int, int, string`                                                    |
| `toUpper: string`                                                            |
| `toLower: string`                                                            |
| `trim: string`                                                               |
| `capitalize: string`                                                         |
| `toArray: string`                                                            |
| `left: int, string`                                                          |
| `right: int, string`                                                         |
| `contains: string, string`                                                   |

`slice`, `left` and `right` are clamped to the string, so `String.left(10, "abc")` is `"abc"`. Negative numbers count as 0.


### HashMap module

| Signature                                                                    |
| ---------------------------------------------------------------------------- |
| `len: hashMap`                                                               |
| `map: fn, hashMap`                                                           |
| `filter: fn, hashMap`                                                        |
| `reduce: fn, id, hashMap`                                                    |
| `toArray: hashMap`                                                           |
| `insert: string, id, hashMap`                                                |
| `remove: string, hashMap`                                                    |
| `update: string, id, hashMap`                                                |
| `hasKey: string, hashMap`                                                    |
| `empty: void`                                                                |
| `get: string, id, hashMap`                                                   |


### Http module

| Signature                                                                    |
| ---------------------------------------------------------------------------- |
| `createServer`                                                               |
| `addHandler: fn, server`                                                     |
| `listen: int, server`                                                        |
| `call: string, string, string, array[[string, string]], server`              |

`listen` serves on `0.0.0.0` on the given port (1 to 65535) and returns an error if the port is out of range, already taken or the server has no handler. `call` runs the handler for a url, method, body and headers without a network, as used in tests.

### IO module

| Signature                                                                    |
| ---------------------------------------------------------------------------- |
| `readFile: path`                                                             |
| `writeFile: string, string`                                                  |

A file that cannot be read or written returns an error such as `Cannot read file missing.txt`.

### Regexp

| Signature                                                                    |
| ---------------------------------------------------------------------------- |
| `fromString: string`                                                         |
| `contains: Regex, string`                                                    |
| `find: Regex, string`                                                        |

An invalid pattern returns an error starting with `Invalid regex`.

### JSON

| Signature                                                                    |
| ---------------------------------------------------------------------------- |
| `toJSON: id`                                                                 |
| `fromJSON: string`                                                           |

Invalid JSON returns an error starting with `Invalid JSON`.

### Base64

| Signature                                                                    |
| ---------------------------------------------------------------------------- |
| `encode: string`                                                             |
| `decode: string`                                                             |


## Comments

Comments are written like this `# I am a comment` and stops at newline
