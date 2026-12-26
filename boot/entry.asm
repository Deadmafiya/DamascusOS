bits 64
default rel

global damascus_start
extern limine_start
extern damascus_stack_top

section .text.entry
damascus_start:
    cli
    cld
    lea rsp, [rel damascus_stack_top]
    ; The linker aligns the stack top to 16 bytes before this SysV call.
    call limine_start
.halt:
    cli
    hlt
    jmp .halt

section .note.GNU-stack noalloc noexec nowrite progbits
