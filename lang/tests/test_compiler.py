"""Unit tests for the KLang Stage-0 bootstrap compiler."""

from __future__ import annotations

import unittest
from pathlib import Path

from lang.compiler.cli import compile_source
from lang.compiler.codegen_x86_64 import CodegenError
from lang.compiler.lexer import LexError, tokenize
from lang.compiler.parser import ParseError

REPO_ROOT = Path(__file__).resolve().parents[2]


class TestKLangCompiler(unittest.TestCase):
    def test_lexer_numbers_chars_strings_and_comments(self) -> None:
        src = """
        // single line
        /* multi
           line */
        let a: u64 = 0x1F_00 + 0b1010 + 'A';
        let s: u64 = "hi\\r\\n\\0";
        """
        toks = tokenize(src)
        ints = [t.value for t in toks if t.kind == "INT"]
        self.assertEqual(ints, [0x1F00, 0b1010, ord("A")])
        strs = [t.value for t in toks if t.kind == "STRING"]
        self.assertEqual(strs, [b"hi\r\n\x00"])

    def test_compile_arithmetic_and_control_flow(self) -> None:
        src = """
        export fn sum_to(n: u64) -> u64 {
            let acc: u64 = 0;
            let i: u64 = 0;
            while i < n {
                i = i + 1;
                if (i % 2) == 0 {
                    continue;
                }
                acc = acc + i;
                if acc > 100 {
                    break;
                }
            }
            return acc;
        }
        """
        asm = compile_source(src, "test.k")
        self.assertIn("default rel", asm)
        self.assertIn("bits 64", asm)
        self.assertIn("global sum_to", asm)
        self.assertIn("sum_to:", asm)
        self.assertIn("div rcx", asm)
        self.assertIn("setb al", asm)

    def test_stack_alignment_padding_on_nested_call(self) -> None:
        src = """
        extern fn helper(x: u64) -> u64;
        export fn f(a: u64) -> u64 {
            return a + helper(a);
        }
        """
        asm = compile_source(src, "align.k")
        # While left operand `a` is pushed (odd stack_depth), call must pad rsp by 8 bytes
        self.assertIn("sub rsp, 8\n    call helper\n    add rsp, 8", asm)

    def test_short_circuit_and_or(self) -> None:
        src = """
        export fn check(a: u64, b: u64) -> bool {
            return a != 0 && b != 0 || a == 42;
        }
        """
        asm = compile_source(src, "logic.k")
        self.assertIn(".Land_false_", asm)
        self.assertIn(".Lor_true_", asm)

    def test_compile_kernel_modules(self) -> None:
        serial_src = (REPO_ROOT / "kernel/drivers/serial.k").read_text(encoding="utf-8")
        main_src = (REPO_ROOT / "kernel/main.k").read_text(encoding="utf-8")

        serial_asm = compile_source(serial_src, "kernel/drivers/serial.k")
        main_asm = compile_source(main_src, "kernel/main.k")

        self.assertIn("global serial_init", serial_asm)
        self.assertIn("global serial_puts", serial_asm)
        self.assertIn("global serial_put_hex", serial_asm)
        self.assertIn("section .rodata", serial_asm)

        self.assertIn("global kmain", main_asm)
        self.assertIn("extern serial_init", main_asm)
        self.assertIn("lea rax, [rel __klang_str_1]", main_asm)

    def test_error_diagnostics(self) -> None:
        with self.assertRaises(LexError):
            compile_source('fn x() -> void { let s: u64 = "unterminated; }')

        with self.assertRaises(ParseError):
            compile_source("fn x( -> void {}")

        with self.assertRaises(CodegenError):
            compile_source("fn x() -> void { missing_fn(1); }")

        with self.assertRaises(CodegenError):
            compile_source("fn x() -> void { break; }")

        with self.assertRaises(CodegenError):
            compile_source("fn too_many(a:u64,b:u64,c:u64,d:u64,e:u64,f:u64,g:u64) -> void {}")


if __name__ == "__main__":
    unittest.main()
