// MyOS Kernel entry point written in your custom language (KLang).

extern fn serial_init() -> void;
extern fn serial_puts(str_ptr: u64) -> void;
extern fn serial_put_hex(val: u64) -> void;
extern fn store_u32(addr: u64, val: u64) -> void;
extern fn cpu_cli() -> void;
extern fn cpu_halt() -> void;

fn fb_hline(fb: u64, pitch: u64, x: u64, y: u64, width: u64, color: u64) -> void {
    let col: u64 = 0;
    let row_base: u64 = fb + y * pitch + x * 4;
    while col < width {
        store_u32(row_base + col * 4, color);
        col = col + 1;
    }
}

fn fb_rect(fb: u64, pitch: u64, x: u64, y: u64, w: u64, h: u64) -> void {
    // Draws a sleek 3-layer status card using 32-bit XRGB pixels
    let row: u64 = 0;
    while row < h {
        let color: u64 = 0x001E293B; // Slate background
        if row < 4 || row >= h - 4 {
            color = 0x0038BDF8;      // Cyan top/bottom border
        }
        fb_hline(fb, pitch, x, y + row, w, color);
        row = row + 1;
    }

    // Accent bar inside card
    let bar_row: u64 = 0;
    while bar_row < 16 {
        fb_hline(fb, pitch, x + 24, y + 48 + bar_row, w - 48, 0x0022C55E);
        bar_row = bar_row + 1;
    }
}

export fn kmain(fb_addr: u64, fb_width: u64, fb_height: u64, fb_pitch: u64) -> void {
    serial_init();
    serial_puts("\r\n==================================================\r\n");
    serial_puts("[MyOS] 64-bit Kernel booted via Limine!\r\n");
    serial_puts("[MyOS] Written in KLang (custom compiler backend)\r\n");
    serial_puts("==================================================\r\n");

    serial_puts("[MyOS] Framebuffer address: ");
    serial_put_hex(fb_addr);
    serial_puts("\r\n[MyOS] Framebuffer width:   ");
    serial_put_hex(fb_width);
    serial_puts("\r\n[MyOS] Framebuffer height:  ");
    serial_put_hex(fb_height);
    serial_puts("\r\n");

    if fb_addr != 0 && fb_width >= 400 && fb_height >= 200 {
        fb_rect(fb_addr, fb_pitch, 48, 48, 360, 120);
        serial_puts("[MyOS] Drew test banner to linear framebuffer.\r\n");
    }

    serial_puts("[MyOS] Kernel init complete. Entering halt loop.\r\n");
    while true {
        cpu_cli();
        cpu_halt();
    }
}
