"""Lexer for KLang Stage-0."""

from __future__ import annotations

from dataclasses import dataclass


class LexError(Exception):
    def __init__(self, message: str, line: int, col: int) -> None:
        super().__init__(f"{line}:{col}: lex error: {message}")
        self.line = line
        self.col = col


@dataclass(frozen=True)
class Token:
    kind: str
    value: object
    line: int
    col: int


KEYWORDS = {
    "fn": "FN",
    "extern": "EXTERN",
    "export": "EXPORT",
    "let": "LET",
    "if": "IF",
    "else": "ELSE",
    "while": "WHILE",
    "return": "RETURN",
    "break": "BREAK",
    "continue": "CONTINUE",
    "true": "TRUE",
    "false": "FALSE",
}

TWO_CHAR_OPS = {
    "->": "ARROW",
    "==": "EQEQ",
    "!=": "NEQ",
    "<=": "LTE",
    ">=": "GTE",
    "&&": "ANDAND",
    "||": "OROR",
    "<<": "SHL",
    ">>": "SHR",
}

ONE_CHAR_TOKENS = {
    "(": "LPAREN",
    ")": "RPAREN",
    "{": "LBRACE",
    "}": "RBRACE",
    ",": "COMMA",
    ":": "COLON",
    ";": "SEMI",
    "=": "EQ",
    "+": "PLUS",
    "-": "MINUS",
    "*": "STAR",
    "/": "SLASH",
    "%": "PERCENT",
    "&": "AMP",
    "|": "PIPE",
    "^": "CARET",
    "~": "TILDE",
    "!": "BANG",
    "<": "LT",
    ">": "GT",
}

ESCAPES = {
    "n": ord("\n"),
    "r": ord("\r"),
    "t": ord("\t"),
    "0": 0,
    "\\": ord("\\"),
    '"': ord('"'),
    "'": ord("'"),
}


def tokenize(source: str) -> list[Token]:
    tokens: list[Token] = []
    i = 0
    n = len(source)
    line = 1
    col = 1

    def advance() -> str:
        nonlocal i, line, col
        ch = source[i]
        i += 1
        if ch == "\n":
            line += 1
            col = 1
        else:
            col += 1
        return ch

    while i < n:
        ch = source[i]

        if ch in " \t\r\n":
            advance()
            continue

        # Single-line comment
        if ch == "/" and i + 1 < n and source[i + 1] == "/":
            while i < n and source[i] != "\n":
                advance()
            continue

        # Multi-line comment
        if ch == "/" and i + 1 < n and source[i + 1] == "*":
            start_line, start_col = line, col
            advance()
            advance()
            closed = False
            while i + 1 < n:
                if source[i] == "*" and source[i + 1] == "/":
                    advance()
                    advance()
                    closed = True
                    break
                advance()
            if not closed:
                raise LexError("unterminated block comment", start_line, start_col)
            continue

        start_line, start_col = line, col

        # String literal
        if ch == '"':
            advance()
            buf = bytearray()
            closed = False
            while i < n:
                c = advance()
                if c == '"':
                    closed = True
                    break
                if c == "\\":
                    if i >= n:
                        raise LexError("unterminated escape in string", line, col)
                    esc = advance()
                    if esc == "x":
                        if i + 2 > n:
                            raise LexError("short hex escape in string", line, col)
                        hex_digits = advance() + advance()
                        try:
                            buf.append(int(hex_digits, 16))
                        except ValueError as exc:
                            raise LexError(f"invalid hex escape \\x{hex_digits}", line, col) from exc
                    elif esc in ESCAPES:
                        buf.append(ESCAPES[esc])
                    else:
                        raise LexError(f"unknown escape sequence '\\{esc}'", line, col)
                else:
                    buf.extend(c.encode("utf-8"))
            if not closed:
                raise LexError("unterminated string literal", start_line, start_col)
            tokens.append(Token("STRING", bytes(buf), start_line, start_col))
            continue

        # Character literal
        if ch == "'":
            advance()
            if i >= n:
                raise LexError("unterminated char literal", start_line, start_col)
            c = advance()
            if c == "\\":
                if i >= n:
                    raise LexError("unterminated char escape", start_line, start_col)
                esc = advance()
                if esc not in ESCAPES:
                    raise LexError(f"unknown char escape '\\{esc}'", line, col)
                val = ESCAPES[esc]
            else:
                val = ord(c)
            if i >= n or advance() != "'":
                raise LexError("expected closing quote for char literal", start_line, start_col)
            tokens.append(Token("INT", val, start_line, start_col))
            continue

        # Number literal (decimal, 0x hex, 0b binary)
        if ch.isdigit():
            num_chars = [advance()]
            if num_chars[0] == "0" and i < n and source[i] in "xXbB":
                prefix = advance().lower()
                digits: list[str] = []
                while i < n and (source[i].isalnum() or source[i] == "_"):
                    c = advance()
                    if c != "_":
                        digits.append(c)
                if not digits:
                    raise LexError("expected digits after numeric prefix", start_line, start_col)
                base = 16 if prefix == "x" else 2
                try:
                    val = int("".join(digits), base)
                except ValueError as exc:
                    raise LexError("invalid integer literal", start_line, start_col) from exc
            else:
                while i < n and (source[i].isdigit() or source[i] == "_"):
                    c = advance()
                    if c != "_":
                        num_chars.append(c)
                val = int("".join(num_chars), 10)
            tokens.append(Token("INT", val, start_line, start_col))
            continue

        # Identifier or keyword
        if ch.isalpha() or ch == "_":
            ident = [advance()]
            while i < n and (source[i].isalnum() or source[i] == "_"):
                ident.append(advance())
            text = "".join(ident)
            kind = KEYWORDS.get(text, "IDENT")
            tokens.append(Token(kind, text, start_line, start_col))
            continue

        # Two-character operators
        if i + 1 < n and source[i : i + 2] in TWO_CHAR_OPS:
            op = source[i : i + 2]
            advance()
            advance()
            tokens.append(Token(TWO_CHAR_OPS[op], op, start_line, start_col))
            continue

        # Single-character tokens
        if ch in ONE_CHAR_TOKENS:
            advance()
            tokens.append(Token(ONE_CHAR_TOKENS[ch], ch, start_line, start_col))
            continue

        raise LexError(f"unexpected character {ch!r}", start_line, start_col)

    tokens.append(Token("EOF", None, line, col))
    return tokens
