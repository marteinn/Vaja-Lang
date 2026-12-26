import tables
from obj import
  Obj,
  ObjType,
  ApplyFunction,
  newBuiltin,
  newBuiltinModule,
  newError,
  newArray,
  newStr,
  newEnv,
  Env,
  inspect,
  compareObj,
  OBJ_TRUE
import test_utils

proc describe(obj: Obj, other: Obj): string =
  if obj.objType == other.objType:
    return obj.inspect()
  return obj.inspect() & " (" & $obj.objType & ")"

proc unitTestSuite(arguments: seq[Obj], applyFn: ApplyFunction): Obj =
  curryIfMissingArgs(arguments, 2, unitTestSuite)
  requireNumArgs(arguments, 2)
  requireArgOfType(arguments, 0, ObjType.OTString)
  requireArgOfType(arguments, 1, ObjType.OTArray)

  let
    nameObj: Obj = arguments[0]
    testsObj: Obj = arguments[1]
    arrayElements: seq[Obj] = @[nameObj, testsObj]
  return newArray(arrayElements=arrayElements)

proc unitTestSetup(arguments: seq[Obj], applyFn: ApplyFunction): Obj =
  requireNumArgs(arguments, 1)
  requireArgOfTypes(arguments, 0, @[ObjType.OTFunction, ObjType.OTFunctionGroup])

  let
    exp: Obj = arguments[0]
    arrayElements: seq[Obj] = @[newStr(strValue="setup"), exp]
  return newArray(arrayElements=arrayElements)

proc unitTestTest(arguments: seq[Obj], applyFn: ApplyFunction): Obj =
  curryIfMissingArgs(arguments, 2, unitTestTest)
  requireNumArgs(arguments, 2)
  requireArgOfType(arguments, 0, ObjType.OTString)
  requireArgOfTypes(arguments, 1, @[ObjType.OTFunction, ObjType.OTFunctionGroup])

  let
    nameObj: Obj = arguments[0]
    exp: Obj = arguments[1]
    arrayElements: seq[Obj] = @[newStr(strValue="test"), nameObj, exp]
  return newArray(arrayElements=arrayElements)

proc unitTestAssertEqual(arguments: seq[Obj], applyFn: ApplyFunction): Obj =
  curryIfMissingArgs(arguments, 2, unitTestAssertEqual)

  let
    expected: Obj = arguments[0]
    actual: Obj = arguments[1]
  if compareObj(expected, actual):
    return OBJ_TRUE
  return newError(
    errorMsg="expected " & describe(expected, actual) & ", got " & describe(actual, expected)
  )

proc unitTestAssertError(arguments: seq[Obj], applyFn: ApplyFunction): Obj =
  curryIfMissingArgs(arguments, 2, unitTestAssertError)
  requireArgOfTypes(arguments, 0, @[ObjType.OTFunction, ObjType.OTFunctionGroup])
  requireArgOfType(arguments, 1, ObjType.OTString)

  let
    fn: Obj = arguments[0]
    expectedMsg: string = arguments[1].strValue
  var env: Env = newEnv()
  let res: Obj = applyFn(fn, @[], env)

  if res == nil or res.objType != ObjType.OTError:
    let got: string = if res == nil: "nil" else: res.inspect()
    return newError(errorMsg="expected error " & expectedMsg & ", got " & got)
  if res.errorMsg != expectedMsg:
    return newError(errorMsg="expected error " & expectedMsg & ", got error " & res.errorMsg)
  return OBJ_TRUE

let functions*: OrderedTable[string, Obj] = {
  "suite": newBuiltin(builtinFn=unitTestSuite),
  "setup": newBuiltin(builtinFn=unitTestSetup),
  "test": newBuiltin(builtinFn=unitTestTest),
  "assertEqual": newBuiltin(builtinFn=unitTestAssertEqual),
  "assertError": newBuiltin(builtinFn=unitTestAssertError),
}.toOrderedTable

let unitTestModule*: Obj = newBuiltinModule(moduleFns=functions)
