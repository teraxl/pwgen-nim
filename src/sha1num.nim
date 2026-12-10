import std/[sha1, os, strutils, options]

var
  gSha1Ready: bool = false
  gSha1Seed: string
  gSha1Sum: array[20, byte]
  gSha1Idx: int = 20

proc pwSha1Init*(sha1Arg: string) =
  ## Аналог `pw_sha1_init` из Rust-версии.
  ## sha1Arg — либо `filename`, либо `filename#seed`.
  var filename = sha1Arg
  var seed = "pwgen"
  let pos = sha1Arg.find('#')
  if pos >= 0:
    filename = sha1Arg[0 ..< pos]
    seed = sha1Arg[pos + 1 .. ^1]

  gSha1Seed = seed

  if not fileExists(filename):
    stderr.writeLine("Couldn't open file: " & filename)
    quit(1)

  let content = readFile(filename)
  gSha1Sum = cast[array[20, byte]](secureHash(content))
  gSha1Ready = true
  gSha1Idx = 20

proc pwSha1Number*(maxNum: int): int =
  ## Аналог `pw_sha1_number`.
  if not gSha1Ready:
    raise newException(ValueError, "SHA1 not initialized")

  if gSha1Idx >= 20:
    gSha1Idx = 0
    # Пересчитываем hash: sha1(sha1_of_file || seed)
    var combined = newString(gSha1Sum.len + gSha1Seed.len)
    for i in 0 ..< gSha1Sum.len:
      combined[i] = char(gSha1Sum[i])
    for i in 0 ..< gSha1Seed.len:
      combined[gSha1Sum.len + i] = gSha1Seed[i]
    gSha1Sum = cast[array[20, byte]](secureHash(combined))

  let val = int(gSha1Sum[gSha1Idx].float / 256.0 * maxNum.float)
  inc gSha1Idx
  val
