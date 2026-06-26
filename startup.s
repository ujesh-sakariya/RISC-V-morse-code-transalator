;---------------------------------------------------------
;                   startup_kernel
;                   Ujesh Sakariya
;                   Version 1.0
;                   February 19th 2026
;
; This program contains the initialisation code (kernel).
; It sets up trap handling, configures privilege mode, sets
; machine/user stacks, and then enters user mode via mret.
; It also calls initialisation code for peripherals used.
;
; Last modified 27/3/26
; Known bugs: None
; TODO:
;---------------------------------------------------------


;===== CSR DEFINITIONS ===================================
; Switching modes definitions
MPP_MASK                        equ     0x0000_1800


;===== PIO DEFINITIONS ===================================
PIO_DIRECTION_SETTING           equ     0x0000_F0FF
PORT_OUT_BUZZER                 equ     0x0000_0040

;===== TIMER DEFINITIONS =================================
five_ms                         equ     4999

;===== MACHINE STACK =====================================
        j       start_init_code

machine_stack_space:
        defs    1000

machine_stack_pointer:
        align


;=========================================================
; name:        startup_kernel
; description: switches from machine mode to user mode.
;              Sets MTVEC to mhandler, stores machine SP in
;              MSCRATCH, sets user SP, and enters user code.
;              Calls initialisation code too.
; parameters:  none
; returns:     enters user mode (does not return here)
;=========================================================

;===== INITIALISATION CODE ===============================
start_init_code:
        la      sp,     machine_stack_pointer      ; set machine stack
        la      ra,     finish_startup             ; return point after mret (user entry)

        li      t0,     MPP_MASK                   ; mask to clear previous privilege
        csrc    MSTATUS, t0                        ; set MPP bits in MSTATUS to user mode

        la      t0,     mhandler                   ; trap handler base
        csrw    MTVEC,  t0                         ; save address in MTVEC

        csrw    MSCRATCH, sp                       ; copy machine SP for handler use

        la      sp,     bottom_of_stack            ; set user stack pointer
        csrw    MEPC,   ra                         ; set return address for mret

        CALL    init_keyboard                      ; init keyboard
        CALL    reset_timer_routine                ; reset the timer
        CALL    init_timer_routine                 ; init code for the timer
        li      a0,     five_ms                    ; set the timer to be 5 ms
        CALL    set_timer_limit
        li      a0,     1
        CALL    toggle_enable_bit                  ; enable timer

        mret                                       ; enter user mode


;=========================================================
; name:        init_keyboard
; description: configures the keyboard so that key presses
;              are enabled and can be read
; parameters:  none
; returns:     none
;=========================================================
init_keyboard:
        li      t0,     PIO_DATA                   ; setting direction for the PIO
        li      t1,     PIO_DIRECTION_SETTING
        sw      t1,     PIO_DIRECTION_OFFSET[t0]

        li      t0,     PIN_FUNCTION              ; allow the I/O expansion to control it
        li      t1,      PORT_OUT_BUZZER
        sw      t1,     [t0]
        RET


;=========================================================
; name:        set_timer_limit
; description: sets timer limit to a0 and sets mod bit
; parameters:  a0 = timer limit value
; returns:     nothing
;=========================================================
set_timer_limit:
        li      t0,     TIMER_BASE
        sw      a0,     TIMER_LIMIT_OFFSET[t0]
        li      t2,     SET_MOD_MASK
        sw      t2,     TIMER_DATA_SET_OFFSET[t0]
        RET


;=========================================================
; name:        reset_timer_routine
; description: disables timer, clears terminal bit, zeros counter
; parameters:  none
; returns:     nothing
;=========================================================
reset_timer_routine:
        li      t0,     TIMER_BASE

        ; disable counter
        li      t1,     TIMER_ENABLE_BIT_MASK
        sw      t1,     TIMER_DATA_CLEAR_OFFSET[t0]

        ; set terminal bit to 0
        li      t1,     TERMINAL_BIT_MASK
        sw      t1,     TIMER_DATA_CLEAR_OFFSET[t0]

        ; set the counter to 0
        sw      zero,   [t0]

        ; set the timer value to 0
        la      t1,     TIMER_VALUE
        sw      zero,   [t1]
        RET


;=========================================================
; name:        init_timer_routine
; description: resets timer, sets IEN high
; parameters:  none
; returns:     none
;=========================================================
init_timer_routine:
        li      t0,     TIMER_BASE

        ; set timer interrupt high
        li      t1,     TIMER_INTERRUPT_BIT_MASK
        sw      t1,     TIMER_DATA_SET_OFFSET[t0]

        ; set global MPIE bit high in MSTATUS
        li      t1,     MSTATUS_MPIE_BIT_MASK      ; therefore when we switch to user mode
        csrs    MSTATUS, t1                        ; interrupts are enabled

        ; set MIE machine external interrupt high  ; allow for external interrupts
        li      t1,     MIE_EXTERNAL_BIT_MASK
        csrs    MIE,    t1

        ; enable external interrupt controller
        li      t0,     EXTERNAL_INTERRUPT_CONTROLLER
        lw      t1,     EIC_ENABLE_OFFSET[t0]
        ori     t1,     t1,     EIC_TIMER_BIT_MASK
        sw      t1,     EIC_ENABLE_OFFSET[t0]

        ; set mode to 0 for EIC
        lw      t1,     EIC_MODE_OFFSET[t0]
        andi    t1,     t1,     NEG_EIC_TIMER_BIT_MASK
        sw      t1,     EIC_MODE_OFFSET[t0]
        RET


;=========================================================
; name:        toggle_enable_bit
; description: sets/clears timer enable bit based on a0
; parameters:  a0 = 0 -> disable, 1 -> enable
; returns:     nothing
;=========================================================
toggle_enable_bit:
        li      t0,     TIMER_BASE
        li      t1,     TIMER_ENABLE_BIT_MASK

        beqz    a0,     turn_off_enable
        sw      t1,     TIMER_DATA_SET_OFFSET[t0]
        RET

turn_off_enable:
        sw      t1,     TIMER_DATA_CLEAR_OFFSET[t0]
        RET