import options

proc checkedAdd*(a: int, b: int): Option[int] =
  if (b > 0 and a > high(int) - b) or (b < 0 and a < low(int) - b):
    return none(int)
  return some(a + b)

proc checkedSub*(a: int, b: int): Option[int] =
  if (b < 0 and a > high(int) + b) or (b > 0 and a < low(int) + b):
    return none(int)
  return some(a - b)

proc checkedMul*(a: int, b: int): Option[int] =
  if a == 0 or b == 0:
    return some(0)
  if (a == -1 and b == low(int)) or (b == -1 and a == low(int)):
    return none(int)
  let product = a *% b
  if product div b != a:
    return none(int)
  return some(product)

proc checkedNeg*(a: int): Option[int] =
  if a == low(int):
    return none(int)
  return some(-a)

proc checkedPow*(base: int, exponent: Natural): Option[int] =
  result = some(1)
  var
    factor = base
    remaining = exponent
  while remaining > 0:
    if (remaining and 1) == 1:
      result = checkedMul(result.get, factor)
      if result.isNone:
        return
    remaining = remaining shr 1
    if remaining > 0:
      let squared = checkedMul(factor, factor)
      if squared.isNone:
        return none(int)
      factor = squared.get
