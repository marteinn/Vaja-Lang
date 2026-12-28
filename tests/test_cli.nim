import os
import osproc
import net
import httpclient
import unittest
from strutils import contains, count, split

let
  root: string = currentSourcePath().parentDir().parentDir()
  vaja: string = root / "bin" / "vaja"
  fixtureDir: string = root / "tests" / "fixtures" / "cli"

proc runFile(name: string): tuple[output: string, exitCode: int] =
  execCmdEx(quoteShell(vaja) & " " & quoteShell(name), workingDir=fixtureDir)

proc runRepl(input: string): tuple[output: string, exitCode: int] =
  execCmdEx(quoteShell(vaja), input=input)

suite "cli tests":
  test "REPL exits cleanly at the end of input":
    let res = runRepl("1 + 1\n")
    check res.exitCode == 0
    check res.output.contains("2")
    check not res.output.contains("EOFError")

  test "REPL reports a parse error once and continues":
    let res = runRepl("[1 2]\n1 + 1\n")
    check res.output.count("Expected token to be RBRACKET got INT") == 1
    check res.output.contains(">> 2")

  test "file with a parse error prints each error once and exits 1":
    let res = runFile("parse_error.vaja")
    check res.exitCode == 1
    check res.output.count("Expected token to be RBRACKET got INT") == 1

  test "parse error in an imported module stops the program":
    let res = runFile("import_broken.vaja")
    check res.exitCode == 1
    check res.output.contains("In module BrokenModule: ")

  test "missing module is a parse error":
    let res = runFile("import_missing.vaja")
    check res.exitCode == 1
    check res.output.contains("Cannot import MissingModule, MissingModule.vaja not found")
    check not res.output.contains("IOError")

  test "test runner reports a parse error once before the summary":
    let
      res = execCmdEx(quoteShell(vaja) & " --test " & quoteShell(fixtureDir / "parse_error.vaja"))
      beforeSummary: string = res.output.split("Failed:")[0]
    check res.exitCode == 1
    check beforeSummary.count("Expected token to be RBRACKET got INT") == 1

  test "missing file exits 1 with a message":
    let res = runFile("does_not_exist.vaja")
    check res.exitCode == 1
    check res.output.contains("Cannot read file does_not_exist.vaja")

  test "file that evaluates fine exits 0":
    let res = runFile("ok.vaja")
    check res.exitCode == 0
    check res.output.contains("2")

  test "file that evaluates to an error prints it and exits 1":
    let res = runFile("runtime_error.vaja")
    check res.exitCode == 1
    check res.output.contains("Name missing is not defined")

  test "deep recursion stops with an error instead of crashing":
    let res = runFile("deep_recursion.vaja")
    check res.exitCode == 1
    check res.output.contains("Maximum recursion depth exceeded")

  test "Http.listen answers 500 when the handler returns an error or a bad response":
    let server = startProcess(vaja, workingDir=fixtureDir, args=["listen_handler_errors.vaja"], options={poStdErrToStdOut})
    let client = newHttpClient(timeout=2000)
    try:
      var ready = false
      for _ in 0 ..< 50:
        try:
          discard client.getContent("http://127.0.0.1:18766/")
          ready = true
          break
        except CatchableError:
          sleep(100)
      check ready
      let errorResponse = client.get("http://127.0.0.1:18766/error")
      check errorResponse.code == Http500
      let statusResponse = client.get("http://127.0.0.1:18766/status")
      check statusResponse.code == Http500
      check statusResponse.body == "Internal error, response status must be integer"
    finally:
      client.close()
      server.terminate()
      discard server.waitForExit()
      server.close()

  test "Http.listen on a port that is taken returns an error":
    let socket = newSocket()
    socket.setSockOpt(OptReuseAddr, true)
    socket.bindAddr(Port(18765))
    socket.listen()
    let res = runFile("listen_taken_port.vaja")
    socket.close()
    check res.exitCode == 1
    check res.output.contains("Cannot listen on port 18765, ")
    check not res.output.contains("OSError")
