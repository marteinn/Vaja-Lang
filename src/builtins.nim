import tables
from obj import
  Obj,
  ObjType,
  ApplyFunction,
  newEnv,
  newBuiltin,
  newHashMap,
  newError,
  newInteger,
  newFunction,
  newStr,
  setVar,
  OBJ_NIL,
  inspect
from builtins_array import arrayModule
from builtins_string import stringModule
from builtins_hashmap import hashMapModule
from builtins_http import httpModule
from builtins_io import ioModule
from builtins_regex import regexModule
from builtins_json import jsonModule
from builtins_base64 import base64Module
from builtins_unittest import unittestModule
import test_utils

proc builtinType(arguments: seq[Obj], applyFn: ApplyFunction): Obj =
  requireNumArgs(arguments, 1)

  let objType: string = case arguments[0].objType:
    of ObjType.OTInteger: "integer"
    of ObjType.OTFloat: "float"
    of ObjType.OTString: "string"
    of ObjType.OTArray: "array"
    of ObjType.OTBoolean: "boolean"
    of ObjType.OTNil: "nil"
    of ObjType.OTHashMap: "hashmap"
    of ObjType.OTRegex: "regex"
    of ObjType.OTFunction, ObjType.OTFunctionGroup, ObjType.OTBuiltin,
        ObjType.OTClosure, ObjType.OTCompiledFunction: "function"
    of ObjType.OTModule, ObjType.OTBuiltinModule: "module"
    of ObjType.OTNativeObject: "native"
    of ObjType.OTQuote: "quote"
    of ObjType.OTMacro: "macro"
    of ObjType.OTError: "error"
    of ObjType.OTReturn: "return"

  return newStr(strValue=objType)

proc builtinPrint(arguments: seq[Obj], applyFn: ApplyFunction): Obj =
  requireNumArgs(arguments, 1)

  let obj = arguments[0]
  echo obj.inspect()
  return nil

proc builtinIdentity(arguments: seq[Obj], applyFn: ApplyFunction): Obj =
  requireNumArgs(arguments, 1)
  return arguments[0]

proc builtinAlways(arguments: seq[Obj], applyFn: ApplyFunction): Obj =
  requireNumArgs(arguments, 1)

  proc always(ignoredArgs: seq[Obj], ignoredApplyFn: ApplyFunction): Obj =
    return arguments[0]

  return newBuiltin(builtinFn=always)

proc builtinExit(arguments: seq[Obj], applyFn: ApplyFunction): Obj =
  requireNumArgs(arguments, 0)
  quit()

var
  globalsByIndex*: seq[(string, Obj)] = @[
    ("type", newBuiltin(builtinFn=builtinType)),
    ("print", newBuiltin(builtinFn=builtinPrint)),
    ("identity", newBuiltin(builtinFn=builtinIdentity)),
    ("always", newBuiltin(builtinFn=builtinAlways)),
    ("exit", newBuiltin(builtinFn=builtinExit)),
    ("Array", arrayModule),
    ("String", stringModule),
    ("HashMap", hashMapModule),
    ("Http", httpModule),
    ("IO", ioModule),
    ("Regex", regexModule),
    ("JSON", jsonModule),
    ("Base64", base64Module),
    ("UnitTest", unitTestModule),
  ]
  globals*: OrderedTable[string, Obj] = globalsByIndex.toOrderedTable
