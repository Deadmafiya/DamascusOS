# KLang Specification (Stage-0 Starter)

> Rename `.k`, `klangc`, and syntax rules freely—this starter language is built to be hacked into **your** language.

## Design Goals
1. **Freestanding by default**: No libc, no OS runtime, no heap required to compile kernel code.
2. **Higher-half safe x86_64 output**: Uses RIP-relative addressing (`default rel`) and System V AMD64 ABI with strict 16-byte stack alignment and zero SSE/red-zone usage.
3. **Clean evolution path**:
   - **Stage 0 (included)**: Python compiler (`lang/compiler/`) -> x86_64 NASM assembly -> `ld.lld`.
   - **Stage 1 (next)**: Add pointers (`*u8`, `*u32`), `struct`, arrays, `const`, `static`, and inline `asm { ... }`.
   - **Stage 2 (scale)**: Add an LLVM IR backend (`codegen_llvm.py` -> `clang --target=x86_64-unknown-none-elf`) or a register-allocating native backend.
   - **Stage 3 (self-host)**: Rewrite the compiler in your own language and run it inside your own OS userland!

## Stage-0 Grammar Summary

### Top-Level Declarations
```text
extern fn <name>(<param>: <type>, ...) -> <ret_type>;
[export] fn <name>(<param>: <type>, ...) -> <ret_type> { <stmt>* }
```
- `export fn` emits a global ELF symbol (`global <name>`) linkable across `.k` and `.asm` modules.
- Stage-0 supports up to 6 register parameters (`rdi`, `rsi`, `rdx`, `rcx`, `r8`, `r9`).

### Types (Stage-0)
- `u64` (unsigned 64-bit integer / raw address / pointer)
- `i64` (64-bit integer slot)
- `bool` (0 or 1)
- `void` (function return only)

### Statements
- `let <name>: <type> = <expr>;`
- `<name> = <expr>;`
- `if <expr> { ... } [else if <expr> { ... }] [else { ... }]`
- `while <expr> { ... }` (supports `break;` and `continue;`)
- `return [<expr>];`
- `<expr>;`

### Expressions & Precedence (lowest to highest)
1. `||` (short-circuit)
2. `&&` (short-circuit)
3. `|`
4. `^`
5. `&`
6. `==`, `!=`
7. `<`, `<=`, `>`, `>=` (unsigned 64-bit)
8. `<<`, `>>`
9. `+`, `-`
10. `*`, `/`, `%`
11. Unary `-`, `!`, `~`
12. Literals (`123`, `0xFF`, `0b1010`, `'A'`, `"string"`, `true`, `false`), identifiers, function calls, `(expr)`

### Hardware Primitives (`kernel/arch/x86_64/cpu.asm`)
Declare with `extern fn`:
- `outb(port: u64, val: u64) -> void`
- `inb(port: u64) -> u64`
- `load_u8(addr: u64) -> u64` / `store_u8(addr: u64, val: u64) -> void`
- `load_u32(addr: u64) -> u64` / `store_u32(addr: u64, val: u64) -> void`
- `load_u64(addr: u64) -> u64` / `store_u64(addr: u64, val: u64) -> void`
- `cpu_halt()`, `cpu_cli()`, `cpu_sti()`
