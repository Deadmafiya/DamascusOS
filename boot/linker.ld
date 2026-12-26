OUTPUT_FORMAT(elf64-x86-64)
ENTRY(damascus_start)

/* The TTY links against Pentest 1.3's Limine framebuffer adapter. */
PROVIDE(boot_pixel_rgb = pt_boot_pixel);
PROVIDE(boot_video_info = pt_boot_read);

PHDRS {
  text PT_LOAD FLAGS(5);
  ro   PT_LOAD FLAGS(4);
  rw   PT_LOAD FLAGS(6);
}

SECTIONS {
  . = 0xffffffff80000000;
  .text : {
    KEEP(*(.text.entry))
    *(.text .text.*)
  } :text
  .pt_user ALIGN(4096) : { KEEP(*(.pt_user)) . = ALIGN(4096); } :text
  ASSERT(SIZEOF(.pt_user) <= 4096, "user entry exceeds one page")

  .rodata ALIGN(4096) : { *(.rodata .rodata.*) } :ro

  .data ALIGN(4096) : {
    KEEP(*(.requests_start))
    KEEP(*(.requests))
    KEEP(*(.requests_end))
    *(.data .data.*)
  } :rw

  .bss ALIGN(4096) (NOLOAD) : { *(.bss .bss.* COMMON) } :rw
  .boot_stack ALIGN(4096) (NOLOAD) : {
    damascus_stack_bottom = .;
    . += 64K;
    damascus_stack_top = .;
  } :rw
  ASSERT((damascus_stack_top & 15) == 0, "boot stack must be 16-byte aligned")

  /DISCARD/ : { *(.eh_frame* .note.* .comment) }
}
