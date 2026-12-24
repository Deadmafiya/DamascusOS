// COM1 (0x3F8) UART serial driver written in KLang.

extern fn outb(port: u64, val: u64) -> void;
extern fn inb(port: u64) -> u64;
extern fn load_u8(addr: u64) -> u64;

export fn serial_init() -> void {
    let base: u64 = 0x3F8;
    outb(base + 1, 0x00); // Disable interrupts
    outb(base + 3, 0x80); // Enable DLAB (set baud rate divisor)
    outb(base + 0, 0x03); // Divisor low byte (38400 baud)
    outb(base + 1, 0x00); // Divisor high byte
    outb(base + 3, 0x03); // 8 bits, no parity, one stop bit
    outb(base + 2, 0xC7); // Enable FIFO, clear, 14-byte threshold
    outb(base + 4, 0x0B); // IRQs enabled, RTS/DSR set
}

export fn serial_putc(ch: u64) -> void {
    while (inb(0x3F8 + 5) & 0x20) == 0 {
        // Wait for transmit holding register to be empty
    }
    outb(0x3F8, ch);
}

export fn serial_puts(str_ptr: u64) -> void {
    let i: u64 = 0;
    while true {
        let ch: u64 = load_u8(str_ptr + i);
        if ch == 0 {
            return;
        }
        serial_putc(ch);
        i = i + 1;
    }
}

export fn serial_put_hex(val: u64) -> void {
    let digits: u64 = "0123456789ABCDEF";
    serial_puts("0x");
    let shift: u64 = 60;
    while true {
        let nibble: u64 = (val >> shift) & 0xF;
        serial_putc(load_u8(digits + nibble));
        if shift == 0 {
            break;
        }
        shift = shift - 4;
    }
}
