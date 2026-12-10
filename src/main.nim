# src/main.nim
import std/[strutils, parseopt, terminal, options]
import ./[flags, pw_rand, pw_phonemes, sha1num]

const HelpText = """
Usage: pwgen-nim [OPTIONS] [pw_length] [num_pw]

Generate secure passwords

Arguments:
  pw_length                Password length
  num_pw                   Number of passwords

Options:
  -c, --capitalize         Include at least one capital letter
  -A, --no-capitalize      Don't include capital letters
  -n, --numerals           Include at least one number
  -0, --no-numerals        Don't include numbers
  -y, --symbols            Include at least one special symbol
  -r, --remove-chars:<chars>
                           Remove characters from character set
                           (use colon: -r:abc or --remove-chars=abc)
  -s, --secure             Generate completely random passwords
  -B, --ambiguous          Don't include ambiguous characters
  -H, --sha1:<path[#seed]>  Use SHA1 hash of file as random generator
  -C, --columns            Print passwords in columns
  -1, --no-columns         Don't print passwords in columns
  -v, --no-vowels          Avoid vowels to prevent nasty words
      --symbols-set:<symbols>
                           Use custom symbols set (e.g., --symbols-set="#!&_")
  -h, --help               Print help message

Note: this is the Nim build. Options with values use ':' or '=' — e.g.
  -r:abc      --remove-chars=abc
"""

type
  Opts = object
    capitalize: bool
    noCapitalize: bool
    numerals: bool
    noNumerals: bool
    symbols: bool
    removeChars: Option[string]
    secure: bool
    ambiguous: bool
    sha1: Option[string]
    columns: bool
    noColumns: bool
    noVowels: bool
    symbolsSet: Option[string]
    help: bool
    pwLengthArg: Option[string]
    numPwArg: Option[string]

proc parseArgs(): Opts =
  var positional: seq[string] = @[]
  for kind, key, val in getopt():
    case kind
    of cmdArgument:
      positional.add key
    of cmdShortOption, cmdLongOption:
      case key
      of "c", "capitalize":       result.capitalize = true
      of "A", "no-capitalize":    result.noCapitalize = true
      of "n", "numerals":         result.numerals = true
      of "0", "no-numerals":      result.noNumerals = true
      of "y", "symbols":          result.symbols = true
      of "r", "remove-chars":
        if val.len == 0:
          stderr.writeLine("Option -r/--remove-chars requires a value (use -r:abc or --remove-chars=abc)")
          quit(1)
        result.removeChars = some(val)
      of "s", "secure":           result.secure = true
      of "B", "ambiguous":        result.ambiguous = true
      of "H", "sha1":
        if val.len == 0:
          stderr.writeLine("Option -H/--sha1 requires a value (use -H:file or --sha1=file)")
          quit(1)
        result.sha1 = some(val)
      of "C", "columns":          result.columns = true
      of "1", "no-columns":       result.noColumns = true
      of "v", "no-vowels":        result.noVowels = true
      of "symbols-set":
        if val.len == 0:
          stderr.writeLine("Option --symbols-set requires a value (use --symbols-set=abc)")
          quit(1)
        result.symbolsSet = some(val)
      of "h", "help":             result.help = true
      else:
        stderr.writeLine("Unknown option: " & key)
        quit(1)
    of cmdEnd:
      discard

  if positional.len >= 1: result.pwLengthArg = some(positional[0])
  if positional.len >= 2: result.numPwArg    = some(positional[1])
  if positional.len > 2:
    stderr.writeLine("Too many arguments")
    quit(1)

proc main() =
  let opts = parseArgs()

  if opts.help:
    echo HelpText
    quit(0)

  var flags = DefaultFlags
  var mode = pmPhonemes
  var removeChars: Option[string] = none(string)

  if opts.capitalize:   flags.incl pfUppers
  if opts.noCapitalize: flags.excl pfUppers
  if opts.numerals:     flags.incl pfDigits
  if opts.noNumerals:   flags.excl pfDigits
  if opts.symbols:      flags.incl pfSymbols
  if opts.ambiguous:    flags.incl pfAmbiguous
  if opts.noVowels:
    flags.incl pfNoVowels
    mode = pmRandom
  if opts.secure:
    mode = pmRandom
  if opts.removeChars.isSome:
    removeChars = opts.removeChars
    mode = pmRandom

  if opts.sha1.isSome:
    pwSha1Init(opts.sha1.get())

  if opts.symbolsSet.isSome:
    setCustomSymbols(opts.symbolsSet.get())
    flags.incl pfSymbols

  # Длина пароля
  var pwLength = 8
  if opts.pwLengthArg.isSome:
    try:
      pwLength = parseInt(opts.pwLengthArg.get())
    except ValueError:
      stderr.writeLine("Invalid password length: " & opts.pwLengthArg.get())
      quit(1)

    if pwLength < 5:
      mode = pmRandom
    if mode != pmRandom:
      if pwLength <= 2:
        flags.excl pfUppers
      if pwLength <= 1:
        flags.excl pfDigits

  # Количество паролей
  var numPw: int = -1
  if opts.numPwArg.isSome:
    try:
      numPw = parseInt(opts.numPwArg.get())
    except ValueError:
      stderr.writeLine("Invalid number of passwords: " & opts.numPwArg.get())
      quit(1)

  # Режим колонок
  var doColumns = isatty(stdout)
  if opts.columns:   doColumns = true
  if opts.noColumns: doColumns = false

  let termWidth = 80
  let numCols =
    if doColumns:
      let cols = termWidth div (pwLength + 1)
      if cols == 0: 1 else: cols
    else:
      1

  if numPw < 0:
    numPw = if doColumns: numCols * 20 else: 1

  # Генерация
  var buf = newSeq[byte](pwLength + 1)

  for i in 0 ..< numPw:
    case mode
    of pmPhonemes: pwPhonemes(buf, pwLength, flags, removeChars)
    of pmRandom:   pwRand(buf, pwLength, flags, removeChars)

    var password = newString(pwLength)
    for k in 0 ..< pwLength:
      password[k] = char(buf[k])

    if not doColumns or
       (i mod numCols == numCols - 1) or
       (i == numPw - 1):
      echo password
    else:
      stdout.write(password & " ")

when isMainModule:
  main()
