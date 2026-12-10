import std/[strutils, options]
import ./flags
import ./random

const
  PwAmbiguous = "B8G6I1l0OQDS5Z2"
  PwSymbols   = "!\"#$%&'()*+,-./:;<=>?@[\\]^_`{|}~"

type
  PwElementFlag* = enum
    peConsonant = 0
    peVowel     = 1
    peDipthong  = 2
    peNotFirst  = 3

  PwElement = object
    str: string
    flags: set[PwElementFlag]

  ElementFlags = set[PwElementFlag]

const
  Consonant: ElementFlags = {peConsonant}
  Vowel:     ElementFlags = {peVowel}
  Dipthong:  ElementFlags = {peDipthong}
  NotFirst:  ElementFlags = {peNotFirst}

const Elements: array[40, PwElement] = [
  PwElement(str: "a",  flags: Vowel),
  PwElement(str: "ae", flags: Vowel + Dipthong),
  PwElement(str: "ah", flags: Vowel + Dipthong),
  PwElement(str: "ai", flags: Vowel + Dipthong),
  PwElement(str: "b",  flags: Consonant),
  PwElement(str: "c",  flags: Consonant),
  PwElement(str: "ch", flags: Consonant + Dipthong),
  PwElement(str: "d",  flags: Consonant),
  PwElement(str: "e",  flags: Vowel),
  PwElement(str: "ee", flags: Vowel + Dipthong),
  PwElement(str: "ei", flags: Vowel + Dipthong),
  PwElement(str: "f",  flags: Consonant),
  PwElement(str: "g",  flags: Consonant),
  PwElement(str: "gh", flags: Consonant + Dipthong + NotFirst),
  PwElement(str: "h",  flags: Consonant),
  PwElement(str: "i",  flags: Vowel),
  PwElement(str: "ie", flags: Vowel + Dipthong),
  PwElement(str: "j",  flags: Consonant),
  PwElement(str: "k",  flags: Consonant),
  PwElement(str: "l",  flags: Consonant),
  PwElement(str: "m",  flags: Consonant),
  PwElement(str: "n",  flags: Consonant),
  PwElement(str: "ng", flags: Consonant + Dipthong + NotFirst),
  PwElement(str: "o",  flags: Vowel),
  PwElement(str: "oh", flags: Vowel + Dipthong),
  PwElement(str: "oo", flags: Vowel + Dipthong),
  PwElement(str: "p",  flags: Consonant),
  PwElement(str: "ph", flags: Consonant + Dipthong),
  PwElement(str: "qu", flags: Consonant + Dipthong),
  PwElement(str: "r",  flags: Consonant),
  PwElement(str: "s",  flags: Consonant),
  PwElement(str: "sh", flags: Consonant + Dipthong),
  PwElement(str: "t",  flags: Consonant),
  PwElement(str: "th", flags: Consonant + Dipthong),
  PwElement(str: "u",  flags: Vowel),
  PwElement(str: "v",  flags: Consonant),
  PwElement(str: "w",  flags: Consonant),
  PwElement(str: "x",  flags: Consonant),
  PwElement(str: "y",  flags: Consonant),
  PwElement(str: "z",  flags: Consonant),
]

proc pwPhonemes*(buf: var seq[byte], size: int, pwFlags: PwGenFlags,
                 remove: Option[string]) =
  var featureFlags = pwFlags
  let emptyFlags: PwGenFlags = {}

  while true:
    var c = 0
    var prev: ElementFlags = {}
    var shouldBe: ElementFlags =
      if pwRandomNumber(2) == 0: Vowel else: Consonant
    var first = true

    while c < size:
      let i = pwRandomNumber(Elements.len)
      let element = Elements[i]
      let str = element.str
      let len = str.len
      let flags = element.flags

      # Фильтр по базовому типу
      if (flags * shouldBe).len == 0:
        continue

      # NOT_FIRST
      if first and peNotFirst in flags:
        continue

      # Не допускаем VOWEL + Vowel/Dipthong
      if (peVowel in prev) and (peVowel in flags) and (peDipthong in flags):
        continue

      # Проверка места
      if len > size - c:
        continue

      # Копируем строку в буфер
      for k in 0 ..< len:
        buf[c + k] = byte(str[k])

      # UPPERS
      if pfUppers in pwFlags:
        if (first or (peConsonant in flags)) and pwRandomNumber(10) < 2:
          buf[c] = byte(toUpperAscii(char(buf[c])))
          featureFlags.excl pfUppers

      # AMBIGUOUS
      if pfAmbiguous in pwFlags:
        var hasAmbig = false
        for k in 0 ..< c + len:
          if char(buf[k]) in PwAmbiguous:
            hasAmbig = true
            break
        if hasAmbig:
          continue

      c += len

      if c >= size:
        break

      # DIGITS
      if pfDigits in pwFlags:
        if not first and pwRandomNumber(10) < 3:
          var ch: byte
          while true:
            ch = byte(pwRandomNumber(10)) + byte('0')
            if pfAmbiguous notin pwFlags or char(ch) notin PwAmbiguous:
              break
          buf[c] = ch
          inc c
          if c < buf.len:
            buf[c] = 0
          featureFlags.excl pfDigits
          first = true
          prev = {}
          shouldBe = if pwRandomNumber(2) == 0: Vowel else: Consonant
          continue

      # SYMBOLS
      if pfSymbols in pwFlags:
        if not first and pwRandomNumber(10) < 2:
          let symbolsStr = getCustomSymbols().get(PwSymbols)
          var ch: byte
          while true:
            ch = byte(symbolsStr[pwRandomNumber(symbolsStr.len)])
            if pfAmbiguous notin pwFlags or char(ch) notin PwAmbiguous:
              break
          buf[c] = ch
          inc c
          if c < buf.len:
            buf[c] = 0
          featureFlags.excl pfSymbols

      # Следующий тип
      if shouldBe == Consonant:
        shouldBe = Vowel
      else:
        if (peVowel in prev) or (peDipthong in flags) or pwRandomNumber(10) > 3:
          shouldBe = Consonant
        else:
          shouldBe = Vowel

      prev = flags
      first = false

    if featureFlags == emptyFlags:
      break
    featureFlags = pwFlags

  if size < buf.len:
    buf[size] = 0
