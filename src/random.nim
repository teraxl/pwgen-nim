# src/random.nim
import std/sysrand

proc pwRandomNumber*(maxNum: int): int =
  ## Криптостойкое случайное число в [0, maxNum).
  ## Использует std/sysrand (getrandom / /dev/urandom).
  doAssert maxNum > 0, "maxNum must be positive"

  var buf: array[4, byte]
  if not urandom(buf):
    raise newException(IOError, "urandom failed")

  var value: uint32 = 0
  for i in 0 .. 3:
    value = (value shl 8) or uint32(buf[i])

  int(value mod uint32(maxNum))
