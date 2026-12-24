"""Command-line driver for the KLang Stage-0 compiler (klangc)."""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

from .codegen_x86_64 import CodegenError, X86_64Codegen
from .lexer import LexError, tokenize
from .parser import ParseError, Parser


def compile_source(source: str, filename: str = "<stdin>") -> str:
    tokens = tokenize(source)
    program = Parser(tokens).parse_program()
    return X86_64Codegen().generate(program, module_name=filename)


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(
        prog="klangc",
        description="Stage-0 KLang compiler -> freestanding x86_64 NASM assembly",
    )
    ap.add_argument("input", type=Path, help="Input .k source file")
    ap.add_argument("-o", "--output", type=Path, required=True, help="Output .asm file")
    args = ap.parse_args(argv)

    try:
        src = args.input.read_text(encoding="utf-8")
        asm = compile_source(src, filename=str(args.input))
    except (OSError, LexError, ParseError, CodegenError) as exc:
        print(f"klangc: {args.input}: {exc}", file=sys.stderr)
        return 1

    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(asm, encoding="utf-8")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
