# Väja

[![CI](https://github.com/marteinn/Vaja-Lang/actions/workflows/main.yml/badge.svg)](https://github.com/marteinn/Vaja-Lang/actions/workflows/main.yml)

Väja is a dynamic interpreted language inspired by Elixir, Lua, Python, Nim and Monkey.

Väja is a hobby language. If you like the syntax and want something for real work, I recommend Elixir, a functional language with a Ruby like syntax built on the BEAM.


## Features

### Language
- First class and higher order functions, closures
- Pattern matching in function clauses and `case` expressions
- Immutable data and variables that cannot be reassigned
- Integers, floats, strings, booleans, nil, arrays, hashmaps and regex
- Destructuring assignment, `let [a, [b, c]] = [1, [2, 3]]`
- Pipe (`|>`, `<|`) and function composition (`<<`, `>>`) operators
- Modules and imports
- Macros with `quote` and `unquote`
- A curried standard library: Array, String, HashMap, Http, IO, JSON, Regex, Base64 and UnitTest
- A built in test framework and test runner (`bin/vaja --test`)
- A REPL

### Implementation
- Written in Nim
- A Pratt parser
- A tree walking interpreter
- A bytecode compiler and virtual machine (work in progress)


## Example syntax

```
let myList = [1, 2, 3]
let myLongerList = myList ++ [4, 5, 6]
Array.map(fn (x) -> x * 2, myLongerList)  # [2, 4, 6, 8, 10, 12]

let isTrue = if (2 > 1) true else false end  # true
String.len("my string")  # 9
1.1 |> type()  # "float"

let trimAndCapitalize = String.capitalize << String.trim
trimAndCapitalize("   hello world")  # "Hello world"

fn greet("ringo") -> "ringo drums"
fn greet(name) -> name ++ " sings"
greet("john")  # "john sings"
```

This is how you would spin up the built in web server

```
Http.createServer() \
|> Http.addHandler(fn (req)
  {
    "status": 200,
    "body": "{\"message\": \"Hello world\"}",
    "headers": [
      ["Content-Type", "application/json"],
    ]
  }
end) \
|> Http.listen(8080)
```

For routing and more, see [Väja-Bob](https://github.com/marteinn/Vaja-Bob), a micro web framework for Väja.

More runnable programs are in [examples](examples/).


## Compiling from source
- Install Nim 2.4 or later, for example with [choosenim](https://github.com/nim-lang/choosenim): `choosenim 2.4.2`
- Install PCRE (used by the Regex module), on macOS: `brew install pcre`, on Debian/Ubuntu: `apt-get install libpcre3`
- Compile vaja: `nim c -d:release -o:bin/vaja src/vaja.nim` (or `nimble build_vaja`)


## Running

### Using the REPL
```
./bin/vaja
Väja (type exit() to quit)
>> 1 + 1
2
```

### Executing a file
```
./bin/vaja examples/hello.vaja
2
```

The result of the last expression is printed. If the file does not parse or evaluates to an error, `bin/vaja` prints the error and exits with 1.


## Running tests
- `nimble test` builds `bin/vaja`, runs the Nim unit tests and then the Väja test suite in `tests/vaja`
- `nimble build_vaja` only builds `bin/vaja`
- `nimble test_nim` only runs the Nim unit tests (`tests/test_cli.nim` needs `bin/vaja`)
- `nimble test_vaja` builds `bin/vaja` and runs only the Väja test suite
- `./bin/vaja --test <files or directories>` runs Väja test files, see [Unittests](docs/LANGUAGE.md#unittests)


## Language syntax
See the [language](docs/LANGUAGE.md) specification.


## Editor integration
You can find a vim plugin [here](https://github.com/marteinn/Vaja-Vim/).


## Credits
- Thorsten Ball - [Writing An Interpreter In Go](https://interpreterbook.com/)
- Thorsten Ball - [Writing A Compiler In Go](https://compilerbook.com/)


## Further reading
- [Nim by Example](https://nim-by-example.github.io/)
- [Nim for Python programmers](https://github.com/nim-lang/Nim/wiki/Nim-for-Python-Programmers)
- [Nim unittest](https://nim-lang.org/docs/unittest.html)
- [Object variants](https://nim-lang.org/docs/manual.html#types-object-variants)
- [The Nim memory model](http://zevv.nl/nim-memory/)
- [Inside The Python Virtual Machine](https://leanpub.com/insidethepythonvirtualmachine/read)
- [Let’s Build A Simple Interpreter](https://ruslanspivak.com/lsbasi-part1/)


## Väja?
The name comes from a lumber mill in the north of Sweden.


## License
This project is released under the [MIT License](http://www.opensource.org/licenses/MIT).
