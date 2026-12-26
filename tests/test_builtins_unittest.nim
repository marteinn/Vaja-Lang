import unittest
from lexer import newLexer, Lexer
from parser import Parser, newParser, parseProgram
from ast import Node
from obj import Obj, ObjType, Env, newEnv, inspect
from evaluator import eval

proc evalSource(source:string): Obj =
  var
    lexer: Lexer = newLexer(source)
    parser: Parser = newParser(lexer = lexer)
    program: Node = parser.parseProgram()
    env: Env = newEnv()
  return eval(program, env)

type
  ExpectedEval = (string, string)
  ExpectedEvals = seq[ExpectedEval]

suite "builtins unittest tests":
  test "UnitTest.assertEqual passes on equal values":
    var
      tests: ExpectedEvals = @[
        ("""UnitTest.assertEqual(1, 1.0)""", "true"),
        ("""UnitTest.assertEqual([1, {"a": [2]}], [1, {"a": [2]}])""", "true"),
        ("""[1] |> UnitTest.assertEqual([1])()""", "true"),
      ]

    for testPair in tests:
      var evaluated: Obj = evalSource(testPair[0])
      check evaluated.objType == ObjType.OTBoolean
      check evaluated.inspect() == testPair[1]

  test "UnitTest.assertEqual fails with both values":
    var
      tests: ExpectedEvals = @[
        ("""UnitTest.assertEqual([1, 2], [2, 1])""", "expected [1, 2], got [2, 1]"),
        ("""UnitTest.assertEqual(1, "1")""", "expected 1 (OTInteger), got 1 (OTString)"),
        ("""UnitTest.assertEqual(1, a)""", "Name a is not defined"),
      ]

    for testPair in tests:
      var evaluated: Obj = evalSource(testPair[0])
      check evaluated.objType == ObjType.OTError
      check evaluated.inspect() == testPair[1]

  test "UnitTest.assertError passes on matching error":
    var evaluated: Obj = evalSource(
      """UnitTest.assertError(fn () -> a, "Name a is not defined")"""
    )
    check evaluated.objType == ObjType.OTBoolean
    check evaluated.inspect() == "true"

  test "UnitTest.assertError fails on other error or no error":
    var
      tests: ExpectedEvals = @[
        ("""UnitTest.assertError(fn () -> a, "Boom")""", "expected error Boom, got error Name a is not defined"),
        ("""UnitTest.assertError(fn () -> 1, "Boom")""", "expected error Boom, got 1"),
      ]

    for testPair in tests:
      var evaluated: Obj = evalSource(testPair[0])
      check evaluated.objType == ObjType.OTError
      check evaluated.inspect() == testPair[1]
