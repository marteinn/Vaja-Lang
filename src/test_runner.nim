import os
import times
import tables
import terminal
import algorithm
from sequtils import filter, all
from strutils import join, startsWith, endsWith
from lexer import newLexer, Lexer
from ast import Node
from parser import newParser, Parser, parseProgram
from obj import Obj, Env, newEnv, setVar, newHashMap, inspect, ObjType
from evaluator import eval, unwrapReturnValue
from eval_macro_expansion import defineMacros, expandMacros

type
  TestOutcome* = enum
    TOPass
    TOFail
    TOCrash
  TestResult* = object
    name*: string
    outcome*: TestOutcome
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
      if test.outcome != TOPass:
        result += 1

proc describe(obj: Obj): string =
  if obj == nil:
    return "nil"
  return obj.inspect() & " (" & $obj.objType & ")"

proc isEntry(entry: Obj): bool =
  if entry.objType != ObjType.OTArray or len(entry.arrayElements) == 0:
    return false
  let elements = entry.arrayElements
  if elements[0].objType != ObjType.OTString:
    return false
  case elements[0].strValue:
    of "test":
      return len(elements) == 3 and
        elements[1].objType == ObjType.OTString and
        elements[2].objType == ObjType.OTFunction
    of "setup":
      return len(elements) == 2 and elements[1].objType == ObjType.OTFunction
    else:
      return false

proc isSuite(obj: Obj): bool =
  if obj == nil or obj.objType != ObjType.OTArray or len(obj.arrayElements) != 2:
    return false
  let
    name = obj.arrayElements[0]
    entries = obj.arrayElements[1]
  return name.objType == ObjType.OTString and
    entries.objType == ObjType.OTArray and
    all(entries.arrayElements, isEntry)

proc suitesOf(evaluated: Obj): seq[Obj] =
  if isSuite(evaluated):
    return @[evaluated]
  if evaluated != nil and evaluated.objType == ObjType.OTArray and
      len(evaluated.arrayElements) > 0 and all(evaluated.arrayElements, isSuite):
    return evaluated.arrayElements
  return @[]

proc entriesOfKind(suite: Obj, kind: string): seq[Obj] =
  filter(
    suite.arrayElements[1].arrayElements,
    proc (x: Obj): bool = x.arrayElements[0].strValue == kind
  )

proc runTest(collected: CollectedSuite, test: Obj): TestResult =
  result.name = test.arrayElements[1].inspect()
  result.outcome = TOFail

  try:
    var
      testEnv = deepCopy(collected.env)
      setupEnv = deepCopy(collected.env)
      testState: Obj

    if collected.setup != nil:
      testState = unwrapReturnValue(
        eval(collected.setup.arrayElements[1].functionBody, setupEnv)
      )
      if testState != nil and testState.objType == ObjType.OTError:
        result.message = "setup failed, " & testState.errorMsg
        return
    else:
      testState = newHashMap(hashMapElements=initOrderedTable[string, Obj]())

    testEnv = setVar(testEnv, "state", testState)

    let res: Obj = eval(test.arrayElements[2].functionBody, testEnv)
    let unwrappedRes: Obj = if res == nil: nil else: unwrapReturnValue(res)

    if unwrappedRes == nil:
      result.message = "expected true, got nil"
    elif unwrappedRes.objType == ObjType.OTBoolean:
      if unwrappedRes.boolValue:
        result.outcome = TOPass
    elif unwrappedRes.objType == ObjType.OTError:
      result.message = unwrappedRes.errorMsg
    else:
      result.message = "expected true, got " & describe(unwrappedRes)
  except Exception as e:
    result.outcome = TOCrash
    result.message = e.msg

proc collectFile(file: string, baseDir: string): seq[CollectedSuite] =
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
    raise newException(ValueError, "parse failed, " & parser.errors.join(", "))

  defineMacros(program, macroEnv)

  let
    expandedProgram: Node = expandMacros(program, macroEnv)
    res: Obj = eval(expandedProgram, env)
    evaluated: Obj = if res == nil: nil else: unwrapReturnValue(res)

  if evaluated != nil and evaluated.objType == ObjType.OTError:
    raise newException(ValueError, evaluated.errorMsg)

  let suites = suitesOf(evaluated)
  if len(suites) == 0:
    raise newException(
      ValueError, "expected UnitTest.suite, got " & describe(evaluated)
    )

  for suite in suites:
    let setupList: seq[Obj] = entriesOfKind(suite, "setup")
    result.add(CollectedSuite(
      suite: suite,
      tests: entriesOfKind(suite, "test"),
      setup: if len(setupList) > 0: setupList[0] else: nil,
      env: env,
      dir: getCurrentDir(),
    ))

proc isTestFile(path: string): bool =
  let name = extractFilename(path)
  return name.startsWith("test_") and name.endsWith(".vaja")

proc collectTestFiles*(paths: seq[string]): seq[string] =
  for path in paths:
    if dirExists(path):
      var found: seq[string] = @[]
      for file in walkDirRec(path):
        if isTestFile(file):
          found.add(file)
      result.add(sorted(found))
    else:
      result.add(path)

proc runTests*(files: seq[string]): TestReport =
  let
    startTime = getTime()
    baseDir: string = getCurrentDir()
  var collected: seq[CollectedSuite] = @[]

  for file in files:
    try:
      collected.add(collectFile(file, baseDir))
    except Exception as e:
      result.fileFailures.add(FileFailure(file: file, message: e.msg))

  for c in collected:
    setCurrentDir(c.dir)
    var suiteResult = SuiteResult(name: c.suite.arrayElements[0].strValue)
    for test in c.tests:
      suiteResult.tests.add(runTest(c, test))
    result.suites.add(suiteResult)

  setCurrentDir(baseDir)
  result.duration = getTime() - startTime

proc formatResult(test: TestResult): string =
  case test.outcome:
    of TOPass:
      "[OK]"
    of TOCrash:
      "[CRASH - " & test.message & "]"
    of TOFail:
      if test.message == "": "[FAIL]" else: "[FAIL - " & test.message & "]"

proc printReport*(report: TestReport) =
  for failure in report.fileFailures:
    stdout.write("\n" & failure.file & ": " & failure.message & "\n")

  stdout.eraseLine
  stdout.write("Collected " & $report.numTests & " tests")

  for suite in report.suites:
    stdout.write("\n\n" & suite.name)
    for test in suite.tests:
      stdout.write("\n" & test.name & " " & formatResult(test))

  stdout.write("\n\nFinished in " & $report.duration)
  stdout.write("\n" & $report.numTests & " tests, " & $report.numFailures & " failures")

  if report.numFailures > 0:
    stdout.write("\n\nFailed:")
    for failure in report.fileFailures:
      stdout.write("\n" & failure.file & ": " & failure.message)
    for suite in report.suites:
      for test in suite.tests:
        if test.outcome != TOPass:
          stdout.write("\n" & suite.name & " / " & test.name & " " & formatResult(test))
  stdout.write("\n")
