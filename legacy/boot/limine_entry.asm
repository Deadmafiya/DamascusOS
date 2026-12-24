; Higher-half Limine x86_64 entry stub -> hands off to kmain() written in KLang.
default rel
bits 64

; ---------------------------------------------------------------------------
; Limine Boot Protocol Requests (Base Revision 3)
; ---------------------------------------------------------------------------
section .limine_requests_start progbits alloc noexec write align=8
limine_requests_start_marker:
    dq 0xf6b8f4b39de7d1ae
    dq 0xfab91a6940fcb9cf
    dq 0x785c6ed015d3e316
    dq 0x181e920a7852b9d9

section .limine_requests progbits alloc noexec write align=8
limine_base_revision:
    dq 0xf9562b2d5c95a6c8
    dq 0x6a7b384944536bdc
    dq 3

limine_framebuffer_request:
    dq 0xc7b1dd30df4c8b88       ; LIMINE_COMMON_MAGIC[0]
    dq 0x0a82e883a194f07b       ; LIMINE_COMMON_MAGIC[1]
    dq 0x9d5827dcd881dd75       ; LIMINE_FRAMEBUFFER_REQUEST[2]
    dq 0xa3148604f6fab11b       ; LIMINE_FRAMEBUFFER_REQUEST[3]
    dq 0                        ; revision = 0
    dq 0                        ; response pointer (filled by Limine)

section .limine_requests_end progbits alloc noexec write align=8
limine_requests_end_marker:
    dq 0xadc0e0531bb10d03
    dq 0x9572709f31764c62

; ---------------------------------------------------------------------------
; Dedicated 64 KiB Kernel Stack
; ---------------------------------------------------------------------------
section .bss align=16
kernel_stack_bottom:
    resb 65536
kernel_stack_top:

; ---------------------------------------------------------------------------
; Entry Point (_start)
; ---------------------------------------------------------------------------
section .text
global _start
extern kmain

_start:
    cli
    lea rsp, [rel kernel_stack_top]
    and rsp, -16                ; Enforce 16-byte SysV alignment before CALL

    ; Default framebuffer arguments = 0 (safe fallback if headless)
    xor edi, edi                ; fb_addr
    xor esi, esi                ; fb_width
    xor edx, edx                ; fb_height
    xor ecx, ecx                ; fb_pitch

    ; Read limine_framebuffer_request.response (offset +40)
    mov rax, [rel limine_framebuffer_request + 40]
    test rax, rax
    jz .call_kmain

    ; Check response->framebuffer_count > 0 (offset +8)
    cmp qword [rax + 8], 0
    je .call_kmain

    ; Load response->framebuffers[0] (offset +16 -> array of pointers)
    mov rbx, [rax + 16]
    test rbx, rbx
    jz .call_kmain
    mov rbx, [rbx]
    test rbx, rbx
    jz .call_kmain

    ; Extract struct limine_framebuffer fields
    mov rdi, [rbx + 0]          ; address
    mov rsi, [rbx + 8]          ; width
    mov rdx, [rbx + 16]         ; height
    mov rcx, [rbx + 24]         ; pitch

.call_kmain:
    call kmain

.hang:
    cli
    hlt
    jmp .hang
