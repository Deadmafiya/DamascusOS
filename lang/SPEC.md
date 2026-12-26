# Damascus Phase 2 · Pentest 1.2.0

Damascus uses the official Pentest compiler. Its C++ lexer, parser and
semantic passes feed the hosted C generator or the x86_64-none checker and
C generator. The host C runtime and the freestanding ABI are separate.
The compiler checkout's SPEC.md and docs/guide/kernel.md define the full
language. This page covers the features used by Damascus.

## Linux programs

Use UTF-8 .pent files. Indent blocks after a colon with four spaces.
Start comments with `//`. Declare functions by name with parameters in
parentheses. Top-level statements run in order, including an optional
`main:` block. Bind block locals with `let` and immutable bindings with
`const`. Assign with `=` and compare with `==`. Integer division truncates
toward zero. Quoted strings hold text. Lists are dynamic, zero-indexed
sequences. Classes group named fields on instances.

```pent
total(values):
    let result = 0
    for value in values:
        if value > 0:
            result = result + value
    return result

main:
    print("pages", total([1, 0, 4]))
```

Use `while condition:` for repetition or `for item in sequence:` for traversal.
Hosted values are dynamically typed. The checker validates syntax, names
and imports. Some type errors surface only when a program runs.

## Freestanding x86_64-none

Use explicit fixed-width types such as u8, i64 and usize. A bool is
distinct from an integer. Declare typed functions before a single main
block. Use `record(Message, code=u8, flags=u8)` for a struct with natural
alignment. Verify layout with sizeof and static_assert. Initialize a record
with zeroed(). Use stack_array for fixed storage and literal_bytes for
read-only bytes. Access fields and elements through addr, load and store.

```pent
main:
    let data: array = stack_array(u8, 4)
    let slot: ptr = addr(data, 0)
    store(slot, 68)
    let code: u8 = load(slot)
    x86_out8(233, code)
    while True:
        x86_hlt()
```

Scalar locals support reassignment, checked arithmetic, comparisons and
conditional expressions. Use if/elif/else, while and for over range with
break and continue. Runtime indices in addr and offset are bounded.
Invalid runtime accesses halt. Constant violations fail compilation.

Place packed=True or alignment=16 before record fields. Fields can include
earlier records and fixed scalar arrays. Use alignof and offsetof to check
layout. Kernel storage is volatile. Use x86_in8 and x86_out8 for byte port
I/O, compiler_barrier for compiler ordering and x86_mfence for a CPU fence.
End main with a port write and the halt loop shown above.
