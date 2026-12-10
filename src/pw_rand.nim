import std/[sets, strutils, options]
import ./flags
import ./random

const
  PwDigits  = "0123456789"
  PwUppers  = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
  PwLowers  = "abcdefghijklmnopqrstuvwxyz"
  PwSymbols = "!\"#$%&'()*+,-./:;<=>?@[\\]^_`{|}~"
  PwAmbiguous = "B8G6I1l0OQDS5Z2"
  PwVowels  = "01aeiouyAEIOUY"

proc removeChars(chars: var seq[char], remove: string) =
  if remove.len == 0: return
  var keep: seq[char]
  for c in chars:
    if c notin remove:
      keep.add c
  chars = keep

proc findChars(chars: seq[char], setStr: string): bool =
  for c in chars:
    if c in setStr:
      return true
  false

proc pwRand*(buf: var seq[byte], size: int, pwFlags: PwGenFlags,
             remove: Option[string]) =
  var chars: seq[char] = @[]

  if pfDigits in pwFlags:
    for c in PwDigits: chars.add c
  if pfUppers in pwFlags:
    for c in PwUppers: chars.add c
  if pfSymbols in pwFlags:
    let symbolsStr = getCustomSymbols().get(PwSymbols)
    for c in symbolsStr: chars.add c
  for c in PwLowers: chars.add c

  # Фильтры на удаление
  if remove.isSome:
    let removeStr = remove.get()
    if pfAmbiguous in pwFlags:
      removeChars(chars, PwAmbiguous)
    if pfNoVowels in pwFlags:
      removeChars(chars, PwVowels)
    removeChars(chars, removeStr)

    # Валидация
    if pfDigits in pwFlags and not findChars(chars, PwDigits):
      stderr.writeLine("Error: No digits left in the valid set")
      quit(1)
    if pfUppers in pwFlags and not findChars(chars, PwUppers):
      stderr.writeLine("Error: No upper case letters left in the valid set")
      quit(1)
    if pfSymbols in pwFlags and not findChars(chars, PwSymbols):
      stderr.writeLine("Error: No symbols left in the valid set")
      quit(1)
    if chars.len == 0:
      stderr.writeLine("Error: No characters left in the valid set")
      quit(1)

  let len = chars.len
  let emptyFlags: PwGenFlags = {}
  var featureFlags = if size > 2: pwFlags else: emptyFlags

  while true:
    var i = 0
    while i < size:
      let ch = chars[pwRandomNumber(len)]

      if pfAmbiguous in pwFlags and ch in PwAmbiguous:
        continue
      if pfNoVowels in pwFlags and ch in PwVowels:
        continue

      buf[i] = byte(ch)
      inc i

      if pfDigits in featureFlags and ch in PwDigits:
        featureFlags.excl pfDigits
      if pfUppers in featureFlags and ch in PwUppers:
        featureFlags.excl pfUppers
      if pfSymbols in featureFlags and ch in PwSymbols:
        featureFlags.excl pfSymbols

    if featureFlags == emptyFlags:
      break
    featureFlags = if size > 2: pwFlags else: emptyFlags

  # Null-терминатор (как в C-версии)
  if size < buf.len:
    buf[size] = 0
