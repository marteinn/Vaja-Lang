import os
import times
import tables
import terminal
from sequtils import filter
from strutils import join
from lexer import newLexer, Lexer
from ast import Node
from parser import newParser, Parser, parseProgram
from obj import Obj, Env, newEnv, setVar, newHashMap, inspect, ObjType
from evaluator import eval, unwrapReturnValue
from eval_macro_expansion import defineMacros, expandMacros

type
  TestResult* = object
    name*: string
    passed*: bool
    message*: string
  SuiteResult* = object
    name*: string
    tests*: seq[TestResult]
  FileFailure* = object
    file*: string
    message*: string
  TestReport* = object
    fileFailures*: seq[FileFailure]
    suites*: seq[SuiteResult]
    duration*: Duration
  CollectedSuite = object
    suite: Obj
    tests: seq[Obj]
    setup: Obj
    env: Env
    dir: string

proc numTests*(report: TestReport): int =
  for suite in report.suites:
    result += len(suite.tests)

proc numFailures*(report: TestReport): int =
  result = len(report.fileFailures)
  for suite in report.suites:
    for test in suite.tests:
      if not test.passed:
        result += 1

proc entriesOfKind(suite: Obj, kind: string): seq[Obj] =
  filter(
    suite.arrayElements[1].arrayElements,
    proc (x: Obj): bool = x.arrayElements[0].strValue == kind
  )

proc runTest(collected: CollectedSuite, test: Obj): TestResult =
  result.name = test.arrayElements[1].inspect()

  var
    testEnv = deepCopy(collected.env)
    setupEnv = deepCopy(collected.env)
    testState: Obj

  if collected.setup != nil:
    testState = eval(collected.setup.arrayElements[1].functionBody, setupEnv)
  else:
    testState = newHashMap(hashMapElements=initOrderedTable[string, Obj]())

  testEnv = setVar(testEnv, "state", testState)

  let
    res: Obj = eval(test.arrayElements[2].functionBody, testEnv)
    unwrappedRes: Obj = unwrapReturnValue(res)

  if unwrappedRes.objType == ObjType.OTBoolean and unwrappedRes.boolValue:
    result.passed = true
  elif unwrappedRes.objType == ObjType.OTError:
    result.message = unwrappedRes.errorMsg

proc runTests*(files: seq[string]): TestReport =
  let
    startTime = getTime()
    baseDir: string = getCurrentDir()
  var collected: seq[CollectedSuite] = @[]

  for file in files:
    setCurrentDir(baseDir)
    let fileContent = readFile(file)
    setCurrentDir(parentDir(file))

    var
      lexer: Lexer = newLexer(source=fileContent)
      parser: Parser = newParser(lexer=lexer)
      program: Node = parser.parseProgram()
      env: Env = newEnv()
      macroEnv: Env = newEnv()

    if len(parser.errors) > 0:
      result.fileFailures.add(FileFailure(
        file: file, message: "parse failed, " & parser.errors.join(", ")
      ))
      continue

    defineMacros(program, macroEnv)

    let
      expandedProgram: Node = expandMacros(program, macroEnv)
      evaluated: Obj = eval(expandedProgram, env)
      setupList: seq[Obj] = entriesOfKind(evaluated, "setup")

    collected.add(CollectedSuite(
      suite: evaluated,
      tests: entriesOfKind(evaluated, "test"),
      setup: if len(setupList) > 0: setupList[0] else: nil,
      env: env,
      dir: getCurrentDir(),
    ))

  for c in collected:
    setCurrentDir(c.dir)
    var suiteResult = SuiteResult(name: c.suite.arrayElements[0].strValue)
    for test in c.tests:
      suiteResult.tests.add(runTest(c, test))
    result.suites.add(suiteResult)

  setCurrentDir(baseDir)
  result.duration = getTime() - startTime

proc printReport*(report: TestReport) =
  for failure in report.fileFailures:
    stdout.write("\n" & failure.file & ": " & failure.message & "\n")

  stdout.eraseLine
  stdout.write("Collected " & $report.numTests & " tests")

  for suite in report.suites:
    stdout.write("\n\n" & suite.name)
    for test in suite.tests:
      stdout.write("\n" & test.name & " ")
      if test.passed:
        stdout.write("[OK]")
      elif test.message != "":
        stdout.write("[FAIL - " & test.message & "]")
      else:
        stdout.write("[FAIL]")

  stdout.write("\n\nFinished in " & $report.duration)
  stdout.write("\n" & $report.numTests & " tests, " & $report.numFailures & " failtures")
