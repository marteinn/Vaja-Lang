import tables
from obj import
  Obj,
  ObjType,
  ApplyFunction,
  newBuiltin,
  newBuiltinModule,
  newError,
  newInteger,
  newArray,
  newStr,
  Env,
  newEnv,
  OBJ_TRUE,
  inspect
import test_utils

proc ioReadFile(arguments: seq[Obj], applyFn: ApplyFunction): Obj =
  requireNumArgs(arguments, 1)
  requireArgOfType(arguments, 0, ObjType.OTString)

  let pathObj: Obj = arguments[0]
  try:
    return newStr(readFile(pathObj.strValue))
  except IOError:
    return newError(errorMsg="Cannot read file " & pathObj.strValue)

proc ioWriteFile(arguments: seq[Obj], applyFn: ApplyFunction): Obj =
  curryIfMissingArgs(arguments, 2, ioWriteFile)
  requireArgOfType(arguments, 0, ObjType.OTString)
  requireArgOfType(arguments, 1, ObjType.OTString)

  let
    content: Obj = arguments[0]
    pathObj: Obj = arguments[1]
  try:
    writeFile(pathObj.strValue, content.strValue)
  except IOError:
    return newError(errorMsg="Cannot write file " & pathObj.strValue)
  return OBJ_TRUE

let functions*: OrderedTable[string, Obj] = {
  "readFile": newBuiltin(builtinFn=ioReadFile),
  "writeFile": newBuiltin(builtinFn=ioWriteFile),
}.toOrderedTable

let ioModule*: Obj = newBuiltinModule(moduleFns=functions)
