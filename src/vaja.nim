import os
import strutils
import sequtils
import tables
from strutils import startsWith, endsWith
from lexer import newLexer, Lexer
from ast import Node, toCode
from parser import newParser, Parser, parseProgram
from obj import Obj, ObjType, Env, newEnv, inspect
from evaluator import eval
from eval_macro_expansion import defineMacros, expandMacros
from compiler import newCompiler, compile, toBytecode, Bytecode
from builtins import globals
from vm import VM, newVM, runVM, lastPoppedStackElement, globalsSize
from symbol_table import newSymbolTable, SymbolTable, defineBuiltin
from test_runner import TestReport, collectTestFiles, runTests, printReport, numFailures

type
  RunMode = enum
    RMRepl
    RMFile
    RMTestRunner
var
  mode: RunMode = RMRepl
  filePath: string = ""
  showReplExp: bool = false
  useVM: bool = false

when declared(commandLineParams):
  let
    cliArgs: seq[string] = commandLineParams()
    cliFlags = filter(cliArgs, proc (x: string): bool = x.startsWith("--"))
    execFiles = filter(cliArgs, proc (x: string): bool = x.endsWith(".vaja"))
    cliPaths = filter(cliArgs, proc (x: string): bool = not x.startsWith("--"))
  if len(execFiles) > 0:
    mode = RMFIle

  if "--show-exp" in cliFlags:
    showReplExp = true

  if "--test" in cliFlags:
    mode = RMTestRunner

  if "--vm" in cliFlags:
    useVM = true

if mode == RMRepl:
  if useVM:
    echo "Väja (with VM) (type exit() to quit)"
  else:
    echo "Väja (type exit() to quit)"

  var
    env: Env = newEnv()
    macroEnv: Env = newEnv()
  var
    constants: seq[Obj] = @[]
    vmGlobals = newSeq[Obj](globalsSize)
    symbolTable: SymbolTable = newSymbolTable()

  var index: int = 0
  for key in globals.keys:
    discard symbolTable.defineBuiltin(index, key)
    index += 1

  while true:
    stdout.write ">> "
    var source: string
    if not stdin.readLine(source):
      echo ""
      quit(QuitSuccess)

    var
      lexer: Lexer = newLexer(source=source)
      parser: Parser = newParser(lexer=lexer)
      program: Node = parser.parseProgram()
      byteCode: Bytecode

    if len(parser.errors) > 0:
      for error in parser.errors:
        echo error
      continue

    defineMacros(program, macroEnv)

    var
      expandedProgram: Node = expandMacros(program, macroEnv)
      inspected: string

    if useVM:
      var
        compiler = newCompiler(constants=constants, symbolTable=symbolTable)
      let compilerErr = compiler.compile(expandedProgram)
      if compilerErr != nil:
        stdout.write "Compilation failed " & compilerErr.message
        quit(QuitFailure)

      bytecode = compiler.toBytecode()
      constants = bytecode.constants

      var vm: VM = newVM(bytecode=bytecode, globals=vmGlobals)
      let vmErr = vm.runVM()
      if vmErr != nil:
        stdout.write "Bytecode execution failed: " & vmErr.message
        quit(QuitFailure)

      let stackTop: Obj = vm.lastPoppedStackElement()
      inspected = stackTop.inspect()

      vmGlobals = vm.globals
    else:
      let evaluated: Obj = eval(expandedProgram, env)
      inspected = evaluated.inspect()

    if len(inspected) > 0 and showReplExp:
      echo program.toCode() & " = " & inspected
    if len(inspected) > 0 and not showReplExp:
      echo inspected

if mode == RMFile:
  var
    env: Env = newEnv()
    macroEnv: Env = newEnv()
  let filePath = execFiles[0]
  var fileContent: string
  try:
    fileContent = readFile(filePath)
  except IOError:
    echo "Cannot read file " & filePath
    quit(QuitFailure)

  setCurrentDir(parentDir(filePath))

  var
    source: string = fileContent
    lexer: Lexer = newLexer(source=source)
    parser: Parser = newParser(lexer=lexer)
    program: Node = parser.parseProgram()

  if len(parser.errors) > 0:
    for error in parser.errors:
      echo error
    quit(QuitFailure)

  defineMacros(program, macroEnv)

  let
    expandedProgram: Node = expandMacros(program, macroEnv)
    evaluated: Obj = eval(expandedProgram, env)
  echo evaluated.inspect()

  if evaluated != nil and evaluated.objType == ObjType.OTError:
    quit(QuitFailure)

if mode == RMTestRunner:
  echo "=== Running test framework === "
  stdout.write("Collecting tests...")
  stdout.flushFile

  let testFiles: seq[string] = collectTestFiles(cliPaths)
  if len(testFiles) == 0:
    echo "\nNo test files found, give test files or directories with test_*.vaja files"
    quit(QuitFailure)

  let report: TestReport = runTests(testFiles)
  printReport(report)

  if report.numFailures == 0:
    quit(QuitSuccess)
  else:
    quit(QuitFailure)
