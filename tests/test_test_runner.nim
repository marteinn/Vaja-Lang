import os
import unittest
import tables
from sequtils import mapIt
from strutils import startsWith
from obj import Obj, ApplyFunction, newBuiltin
from builtins import globals
from test_runner import
  TestReport,
  TestOutcome,
  runTests,
  collectTestFiles,
  numTests,
  numFailures

let
  fixtureDir: string = currentSourcePath().parentDir() / "fixtures" / "runner"
  discoveryDir: string = currentSourcePath().parentDir() / "fixtures" / "discovery"

proc crashingBuiltin(arguments: seq[Obj], applyFn: ApplyFunction): Obj =
  raise newException(IndexDefect, "deliberate crash")

globals["crash"] = newBuiltin(builtinFn=crashingBuiltin)

proc run(names: varargs[string]): TestReport =
  var files: seq[string] = @[]
  for name in names:
    files.add(fixtureDir / name & ".vaja")
  return runTests(files)

suite "test runner tests":
  test "passing suite with setup":
    let report = run("passing")
    check report.numTests == 2
    check report.numFailures == 0
    check report.suites[0].name == "Passing"

  test "failing tests report what was returned":
    let report = run("failing")
    let tests = report.suites[0].tests
    check report.numFailures == 3
    check tests.mapIt(it.outcome) == @[TOFail, TOFail, TOFail, TOPass]
    check tests.mapIt(it.message) == @[
      "",
      "expected 1, got 2",
      "expected true, got 42 (OTInteger)",
      "",
    ]

  test "file that is not a suite is a failure":
    let report = run("not_suite")
    check report.numFailures == 1
    check report.fileFailures[0].message == "expected UnitTest.suite, got 2 (OTInteger)"

  test "error at top level of file is a failure":
    let report = run("top_level_error")
    check report.numTests == 0
    check report.fileFailures[0].message == "Name missing is not defined"

  test "file that does not parse is a failure":
    let report = run("parse_error")
    check report.numFailures == 1
    check report.fileFailures[0].message.startsWith("parse failed, ")

  test "missing file is a failure":
    let report = run("does_not_exist")
    check report.numFailures == 1

  test "failing setup fails every test in the suite":
    let report = run("failing_setup")
    check report.suites[0].tests.mapIt(it.message) == @[
      "setup failed, Name missing is not defined",
      "setup failed, Name missing is not defined",
    ]

  test "file can return several suites":
    let report = run("multi_suite")
    check report.suites.mapIt(it.name) == @["First", "Second"]
    check report.numTests == 3
    check report.numFailures == 0

  test "crash in a test is reported and the run continues":
    let report = run("crash")
    let tests = report.suites[0].tests
    check tests.mapIt(it.outcome) == @[TOCrash, TOPass]
    check tests[0].message == "deliberate crash"
    check report.numFailures == 1

  test "failures in one file do not stop other files":
    let report = run("not_suite", "passing", "failing")
    check report.numTests == 6
    check report.numFailures == 4

  test "directory finds test_*.vaja files recursively, sorted by path":
    check collectTestFiles(@[discoveryDir]) == @[
      discoveryDir / "nested" / "test_c.vaja",
      discoveryDir / "test_a.vaja",
      discoveryDir / "test_b.vaja",
    ]

  test "files are kept as given, next to directories":
    let file: string = fixtureDir / "passing.vaja"
    check collectTestFiles(@[file, discoveryDir / "nested"]) == @[
      file,
      discoveryDir / "nested" / "test_c.vaja",
    ]
