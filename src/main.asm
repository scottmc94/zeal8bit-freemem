; ============================================================================
; freemem.bin - Physical Memory & MMU Page Utility for Zeal 8-bit OS
; ============================================================================
; Co-authored by Scott and Gemini (Google AI)
;
; Probes available 16 KB physical RAM pages via the Zeal 8-bit OS MMU
; syscalls (PALLOC / PFREE) and reads KERNEL_CONFIG to report total, used,
; and free RAM, with optional 24-bit physical page address output (-v).
; ============================================================================

    INCLUDE "zos_sys.asm"

    SECTION TEXT
    PUBLIC _main

_main:
    ; Parse command-line arguments in DE (length BC)
    call parse_args

    ; Check if -h or --help was requested
    ld a, (help_flag)
    or a
    jp nz, show_help_exit

    ; 1. Print title line
    ld de, title_msg
    ld bc, title_msg_end - title_msg
    call print_str

    ; 2. Read KERNEL_CONFIG (zos_config_t)
    KERNEL_CONFIG hl        ; HL = address of zos_config_t
    ld a, (hl)              ; Offset 0: c_target
    ld (target_id), a
    inc hl
    ld a, (hl)              ; Offset 1: c_mmu
    or a
    jp z, no_mmu_exit

    ; 3. Determine Total RAM pages
    ld a, (target_id)
    cp 1                    ; Target 1 = Zeal 8-bit Computer (512 KB = 32 pages)
    jr z, target_zeal8bit
    ld a, 32
    jr store_total

target_zeal8bit:
    ld a, 32
store_total:
    ld (total_pages), a

    ; 4. Count Free 16 KB pages via PALLOC()
    ld hl, pages_buf
    ld c, 0                 ; C = free page counter

alloc_loop:
    push hl
    push bc
    PALLOC()                ; Returns A = ERR_SUCCESS (0), B = allocated page index
    ld d, b
    pop bc
    pop hl
    or a
    jr nz, free_pages

    ld (hl), d
    inc hl
    inc c
    jr alloc_loop

free_pages:
    ld a, c
    ld (free_pages_cnt), a
    or a
    jr z, calc_stats
    ld b, a
    ld hl, pages_buf

free_loop:
    ld a, (hl)
    inc hl
    push bc
    push hl
    ld b, a
    PFREE()
    pop hl
    pop bc
    djnz free_loop

calc_stats:
    ld a, (total_pages)
    ld b, a
    ld a, (free_pages_cnt)
    ld c, a
    ld a, b
    sub c
    ld (used_pages_cnt), a

    ; 5. Print Total RAM
    ld de, total_msg
    ld bc, total_msg_end - total_msg
    call print_str
    ld a, (total_pages)
    call print_pages_and_kb

    ; 6. Print Used RAM
    ld de, used_msg
    ld bc, used_msg_end - used_msg
    call print_str
    ld a, (used_pages_cnt)
    call print_pages_and_kb

    ; 7. Print Free RAM
    ld de, free_msg
    ld bc, free_msg_end - free_msg
    call print_str
    ld a, (free_pages_cnt)
    call print_pages_and_kb

    ; 8. If -v flag was passed, list each free 24-bit physical page address
    ld a, (verbose_flag)
    or a
    jr z, exit_ok
    call print_verbose_pages

exit_ok:
    ld h, 0
    EXIT()

show_help_exit:
    ld de, help_msg
    ld bc, help_msg_end - help_msg
    call print_str
    ld h, 0
    EXIT()

no_mmu_exit:
    ld de, nommu_msg
    ld bc, nommu_msg_end - nommu_msg
    call print_str
    ld h, 1
    EXIT()

; --- Helper: Parse argument string in DE for "-v", "-h", or "--help" ---
parse_args:
    xor a
    ld (verbose_flag), a
    ld (help_flag), a
    ld a, d
    or e
    ret z                   ; DE == 0 (no arguments)
    ld a, b
    or c
    ret z                   ; BC == 0 (empty argument string)

    ld h, d
    ld l, e
scan_arg_loop:
    ld a, (hl)
    or a
    ret z                   ; End of string
    cp '-'
    jr nz, next_char

    inc hl
    ld a, (hl)
    or a
    ret z

    ; Check "-v"
    cp 'v'
    jr z, check_v_end

    ; Check "-h"
    cp 'h'
    jr z, check_h_end

    ; Check "--help"
    cp '-'
    jr z, check_long_help

    jr scan_arg_loop

check_v_end:
    inc hl
    call is_delimiter
    jr nz, scan_arg_loop
    ld a, 1
    ld (verbose_flag), a
    jr scan_arg_loop

check_h_end:
    inc hl
    call is_delimiter
    jr nz, scan_arg_loop
    ld a, 1
    ld (help_flag), a
    jr scan_arg_loop

check_long_help:
    inc hl
    ld a, (hl)
    cp 'h'
    jr nz, scan_arg_loop
    inc hl
    ld a, (hl)
    cp 'e'
    jr nz, scan_arg_loop
    inc hl
    ld a, (hl)
    cp 'l'
    jr nz, scan_arg_loop
    inc hl
    ld a, (hl)
    cp 'p'
    jr nz, scan_arg_loop
    inc hl
    call is_delimiter
    jr nz, scan_arg_loop
    ld a, 1
    ld (help_flag), a
    jr scan_arg_loop

next_char:
    inc hl
    jr scan_arg_loop

; --- Helper: Returns Z flag set if (HL) is NULL, space, or tab ---
is_delimiter:
    ld a, (hl)
    or a
    ret z
    cp ' '
    ret z
    cp 9                    ; Tab
    ret

; --- Helper: Print all free page 24-bit physical addresses ---
print_verbose_pages:
    ld de, verb_hdr_msg
    ld bc, verb_hdr_msg_end - verb_hdr_msg
    call print_str

    ld a, (free_pages_cnt)
    or a
    ret z

    ld b, a                 ; Loop counter = number of free pages
    ld hl, pages_buf
    ld c, 0                 ; Column counter (4 addresses per row)

verb_loop:
    push bc
    push hl

    ld a, (hl)              ; Load raw page index (e.g. 0x27)
    call format_phys_addr   ; Formats "0x09C000 " (9 chars) into hex_buf

    ld de, hex_buf
    ld bc, 9                ; "0xXXXXXX " = 9 chars
    call print_str

    pop hl
    pop bc
    inc hl

    inc c
    ld a, c
    cp 4                    ; Wrap line every 4 addresses (36 chars wide)
    jr nz, verb_next
    ld c, 0
    push bc
    push hl
    ld de, nl_msg
    ld bc, 1
    call print_str
    pop hl
    pop bc

verb_next:
    djnz verb_loop

    ; Print trailing newline if last row wasn't full
    ld a, c
    or a
    ret z
    ld de, nl_msg
    ld bc, 1
    call print_str
    ret

; --- Helper: Convert 8-bit page index in A to "0xXXXXXX " in hex_buf ---
; 24-bit physical address = A << 14
format_phys_addr:
    ld c, a                 ; Save original page index in C
    ld hl, hex_buf
    ld (hl), '0'
    inc hl
    ld (hl), 'x'
    inc hl

    ; Bits 23..16 = C >> 2
    ld a, c
    srl a
    srl a
    call write_hex_byte     ; Writes 2 hex chars to (HL++)

    ; Bits 15..12 = (C & 0x03) << 2 (0, 4, 8, or C)
    ld a, c
    and 0x03
    add a, a
    add a, a
    call write_hex_nibble   ; Writes 1 hex char to (HL++)

    ; Bits 11..0 are always "000" (16 KB aligned)
    ld (hl), '0'
    inc hl
    ld (hl), '0'
    inc hl
    ld (hl), '0'
    inc hl
    ld (hl), ' '
    ret

; --- Helper: Write byte in A as 2 uppercase hex chars to (HL++) ---
write_hex_byte:
    push af
    rrca
    rrca
    rrca
    rrca
    call write_hex_nibble
    pop af
    ; Fall through to write low nibble

; --- Helper: Write low 4 bits of A as uppercase hex char to (HL++) ---
write_hex_nibble:
    and 0x0F
    cp 10
    jr c, hex_digit
    add a, 'A' - 10
    ld (hl), a
    inc hl
    ret
hex_digit:
    add a, '0'
    ld (hl), a
    inc hl
    ret

; --- Helper: Given page count in A, prints "<A*16> KB (<A> pages)\n" ---
print_pages_and_kb:
    push af
    ld l, a
    ld h, 0
    add hl, hl
    add hl, hl
    add hl, hl
    add hl, hl
    call print_u16

    ld de, mid_msg
    ld bc, mid_msg_end - mid_msg
    call print_str

    pop af
    ld l, a
    ld h, 0
    call print_u16

    ld de, end_msg
    ld bc, end_msg_end - end_msg
    call print_str
    ret

; --- Helper: Print string in DE of length BC to DEV_STDOUT ---
print_str:
    ld h, DEV_STDOUT
    WRITE()
    ret

; --- Helper: Print 16-bit unsigned integer in HL ---
print_u16:
    ld de, num_buf + 5
    ld b, 0
div_loop:
    push de
    push bc
    call div16
    pop bc
    pop de
    add a, '0'
    dec de
    ld (de), a
    inc b
    ld a, h
    or l
    jr nz, div_loop

    ld c, b
    ld b, 0
    call print_str
    ret

; --- Helper: HL = HL / 10, returns remainder in A ---
div16:
    ld de, 0
    ld b, 16
div16_bit:
    add hl, hl
    ld a, e
    rla
    ld e, a
    cp 10
    jr c, div16_next
    sub 10
    ld e, a
    inc hl
div16_next:
    djnz div16_bit
    ld a, e
    ret

    SECTION RODATA
title_msg:      DEFM "=== Zeal 8-bit Memory Stats ==="
                DEFB 10
title_msg_end:

total_msg:      DEFM "Total RAM: "
total_msg_end:

used_msg:       DEFM "Used RAM:  "
used_msg_end:

free_msg:       DEFM "Free RAM:  "
free_msg_end:

mid_msg:        DEFM " KB ("
mid_msg_end:

end_msg:        DEFM " pages)"
                DEFB 10
end_msg_end:

verb_hdr_msg:   DEFB 10
                DEFM "Free Physical Pages (16 KB each):"
                DEFB 10
verb_hdr_msg_end:

help_msg:       DEFM "Usage: freemem.bin [-v] [-h|--help]"
                DEFB 10
                DEFM "Displays total, used, and free physical RAM on Zeal 8-bit OS."
                DEFB 10
                DEFM "  -v          Show 24-bit physical addresses of all free pages"
                DEFB 10
                DEFM "  -h, --help  Show this help message"
                DEFB 10
help_msg_end:

nl_msg:         DEFB 10

nommu_msg:      DEFM "Error: MMU not enabled in kernel."
                DEFB 10
nommu_msg_end:

    SECTION BSS
verbose_flag:   DEFS 1
help_flag:      DEFS 1
target_id:      DEFS 1
total_pages:    DEFS 1
free_pages_cnt: DEFS 1
used_pages_cnt: DEFS 1
hex_buf:        DEFS 12
num_buf:        DEFS 6
pages_buf:      DEFS 256
