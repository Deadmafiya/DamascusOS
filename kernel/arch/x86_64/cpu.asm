; Low-level x86_64 hardware primitives callable from KLang (System V AMD64 ABI).
default rel
bits 64

section .text
global outb
global inb
global load_u8
global store_u8
global load_u32
global store_u32
global load_u64
global store_u64
global cpu_halt
global cpu_cli
global cpu_sti

; void outb(u64 port /* rdi */, u64 val /* rsi */)
outb:
    mov dx, di
    mov al, sil
    out dx, al
    ret

; u64 inb(u64 port /* rdi */)
inb:
    mov dx, di
    xor eax, eax
    in al, dx
    ret

; u64 load_u8(u64 addr /* rdi */)
load_u8:
    movzx eax, byte [rdi]
    ret

; void store_u8(u64 addr /* rdi */, u64 val /* rsi */)
store_u8:
    mov byte [rdi], sil
    ret

; u64 load_u32(u64 addr /* rdi */)
load_u32:
    mov eax, dword [rdi]
    ret

; void store_u32(u64 addr /* rdi */, u64 val /* rsi */)
store_u32:
    mov dword [rdi], esi
    ret

; u64 load_u64(u64 addr /* rdi */)
load_u64:
    mov rax, qword [rdi]
    ret

; void store_u64(u64 addr /* rdi */, u64 val /* rsi */)
store_u64:
    mov qword [rdi], rsi
    ret

; void cpu_halt()
cpu_halt:
    hlt
    ret

; void cpu_cli()
cpu_cli:
    cli
    ret

; void cpu_sti()
cpu_sti:
    sti
    ret
