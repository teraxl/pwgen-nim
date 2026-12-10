import std/[options, strutils]

type
  PwGenFlag* = enum
    pfDigits    = 0
    pfUppers    = 1
    pfSymbols   = 2
    pfAmbiguous = 3
    pfNoVowels  = 4

  PwGenFlags* = set[PwGenFlag]

  PwGenMode* = enum
    pmPhonemes
    pmRandom

const
  DefaultFlags* = {pfDigits, pfUppers}

var
  gCustomSymbols: Option[string]
  gCustomSymbolsSet: bool = false

proc `$`*(f: PwGenFlags): string =
  var parts: seq[string]
  if pfDigits in f:    parts.add "DIGITS"
  if pfUppers in f:    parts.add "UPPERS"
  if pfSymbols in f:   parts.add "SYMBOLS"
  if pfAmbiguous in f: parts.add "AMBIGUOUS"
  if pfNoVowels in f:  parts.add "NO_VOWELS"
  "PwGenFlags(" & parts.join(" | ") & ")"

proc setCustomSymbols*(symbols: string) =
  ## Аналог `CUSTOM_SYMBOLS.set(Some(symbols))` — только один раз.
  if not gCustomSymbolsSet:
    gCustomSymbols = some(symbols)
    gCustomSymbolsSet = true

proc getCustomSymbols*(): Option[string] =
  gCustomSymbols
