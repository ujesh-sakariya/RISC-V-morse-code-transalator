;---------------------------------------------------------
;                   trap_handler
;                   Ujesh Sakariya
;                   Version 1.0
;                   February 19th 2026
;
; This program contains the trap handler code. It routes
; traps/interrupts using MCAUSE via a trap table, and
; handles ECALLs via an ECALL jump table.
;
; Last modified 5/3/26
; Known bugs: None
;---------------------------------------------------------


;===== VARIABLES =========================================
KEYBOARD_BUTTONS                defw    0, 0, 0, 0
KEYBOARD_PREV_STATES            defw    0, 0, 0, 0

KEYBOARD_QUEUE_START            defs    96
KEYBOARD_QUEUE_END  
KEYBOARD_QUEUE_HEAD             defw    KEYBOARD_QUEUE_START
KEYBOARD_QUEUE_TAIL             defw    KEYBOARD_QUEUE_START

;===== MORSE CODE VARIABLES ==============================
MORSE_QUEUE_START            defs    96
MORSE_QUEUE_END
                            
MORSE_QUEUE_HEAD             defw    MORSE_QUEUE_START
MORSE_QUEUE_TAIL             defw    MORSE_QUEUE_START

CURRENT_STATE                defw    0
CURRENT_WORD                 defw    0
CURRENT_INDEX                defw    0
CURRENT_TICKS                defw    0

TRANSLATE_READY              defw    0
TRANSLATE_END_TAIL           defw    MORSE_QUEUE_START


TIMER_VALUE                     equ     0


;===== DEFINITIONS =======================================
SW1_MASK                        equ     0b0000_0001
SW2_MASK                        equ     0b0000_0010
SW3_MASK                        equ     0b0000_0100

SET_MOD_MASK                    equ     0x0000_0002
TERMINAL_BIT_MASK               equ     0x8000_0000
TIMER_ENABLE_BIT_MASK           equ     0x0000_0001
TIMER_INTERRUPT_BIT_MASK        equ     0x0000_0008
MSTATUS_MPIE_BIT_MASK           equ     0x0000_0080
EIC_TIMER_BIT_MASK              equ     0x0000_0010
NEG_EIC_TIMER_BIT_MASK          equ     0xffff_ffef
MIE_EXTERNAL_BIT_MASK           equ     0x0000_0800

BYTE_MASK                       equ     0x0000_00FF                

ECALL_GET_STATUS                equ     2
ECALL_get_key_inp               equ     4 
ECALL_PRINT_CHAR                equ     0
ECALL_CLEAR_SCREEN              equ     3
ECALL_transalate_char_to_morse       equ     1
ECALL_play_morse                equ     5


;===== PIO KEYBOARD DEFINITIONS ==========================
PIO_ROW_BASE                    equ     0x0000_0100
PIO_COLUMN_BASE                 equ     0x0000_1000
PIO_NUM_ROWS                    equ     4
PIO_NUM_COLS                    equ     4
MAX_BOUNCE_PERIOD               equ     0x08
NUM_BUTTONS                     equ     15      ; 0 indexed


;===== KEYBOARD CHARACTER MAPPING ========================
CHAR_SET:                                       ; keyboard buttons to character mapping
        DEFB    'F', 'E', 'D', 'C'
        DEFB    '3', '6', '9', 'B'
        DEFB    '2', '5', '8', '0'
        DEFB    '1', '4', '7', 'A'


;==== MORSE CODE CHARACTER MAPPING =======================
MORSE_SET:
        DEFW    0x00000201 ;A
        DEFW    0x01010102 ;B
        DEFW    0x01020102 ;C
        DEFW    0x00010102 ;D
        DEFW    0x00000001 ;E
        DEFW    0x01010201 ;F
        DEFW    0xFFFFFFFF ;empty
        DEFW    0xFFFFFFFF ;empty
        DEFW    0xFFFFFFFF ;empty
        DEFW    0xFFFFFFFF ;empty
        DEFW    0xFFFFFFFF ;empty
        DEFW    0xFFFFFFFF ;empty
        DEFW    0xFFFFFFFF ;empty
        DEFW    0xFFFFFFFF ;empty
        DEFW    0xFFFFFFFF ;empty
        DEFW    0xFFFFFFFF ;empty


;==== MORSE CODE DEFINITIONS =============================

DOT_TICKS       EQU     20
DASH_TICKS      EQU     60
SYMBOL_GAP_TICKS        EQU     20
CHAR_GAP_TICKS          EQU     60
DOT             equ     1
DASH            equ     2
LIGHT_ON        equ     0b0000_0001     ; red light on 
LIGHT_OFF       equ     0b0000_0000     ; red light off

;=== MORSE CODE STATES ===================================

S0      equ    0
S1      equ    1
S2      equ    2
S3      equ    3
S4      equ    4
S5      equ    5


MORSE_CODE_STATES:

    DEFW    S0_IDLE
    DEFW    S1_LOAD_WORD
    DEFW    S2_LOAD_SYMBOL
    DEFW    S3_LED_ON 
    DEFW    S4_LED_OFF_GAP
    DEFW    S5_CHAR_GAP
    DEFW    S6
    DEFW    S7




;=========================================================
; name:        mhandler
; description: machine-mode trap handler entry point.
;              Saves user SP to MSCRATCH, switches to
;              machine SP, saves registers, then dispatches
;              based on MCAUSE using trap_table or interrupt
;              table.
; parameters:  none
; returns:     returns to interrupted code via mret
;=========================================================
mhandler:
        csrrw   sp,     MSCRATCH, sp              ; save user SP, get machine SP
        subi    sp,     sp,     40
        sw      s2,     36[sp]                    ; push working registers
        sw      s1,     32[sp]
        sw      t6,     28[sp]
        sw      t5,     24[sp]
        sw      t4,     20[sp]
        sw      t3,     16[sp]
        sw      t2,     12[sp]
        sw      t1,     8[sp]
        sw      t0,     4[sp]
        sw      ra,     [sp]

        csrr    t0,     MCAUSE                    ; read why we came here
        bgtz    t0,     not_interrupt

        andi    t0,     t0,     0xF               ; guarantees in range
        la      t1,     interrupt_table           ; pointer to interrupt table
        slli    t0,     t0,     2                 ; multiply cause to word offset
        add     t1,     t0,     t1                ; index into table
        lw      t1,     [t1]                      ; get handler address
        jalr    t1                                ; jump to specific handler and link ra
        j       restore_registers_mhandler

not_interrupt:
        CALL    trap_handler_routine              ; if not an interrupt call the trap handler code

restore_registers_mhandler:
        lw      ra,     [sp]                      ; restore registers
        lw      t0,     4[sp]
        lw      t1,     8[sp]
        lw      t2,     12[sp]
        lw      t3,     16[sp]
        lw      t4,     20[sp]
        lw      t5,     24[sp]
        lw      t6,     28[sp]
        lw      s1,     32[sp]
        lw      s2,     36[sp]

        addi    sp,     sp,     40
        csrrw   sp,     MSCRATCH, sp              ; save machine SP, get user SP
        mret


;===== INTERRUPT TABLE ===================================
interrupt_table:
        defw    interrupt_handler_0
        defw    interrupt_handler_1
        defw    interrupt_handler_2
        defw    interrupt_handler_3
        defw    interrupt_handler_4
        defw    interrupt_handler_5
        defw    interrupt_handler_6
        defw    interrupt_handler_7
        defw    interrupt_handler_8
        defw    interrupt_handler_9
        defw    interrupt_handler_10
        defw    machine_external_interrupt
        defw    interrupt_handler_12
        defw    interrupt_handler_13
        defw    interrupt_handler_14
        defw    interrupt_handler_15


;===== DEFAULT INTERRUPT HANDLERS ========================
interrupt_handler_0:
interrupt_handler_1:
interrupt_handler_2:
interrupt_handler_3:
interrupt_handler_4:
interrupt_handler_5:
interrupt_handler_6:
interrupt_handler_7:
interrupt_handler_8:
interrupt_handler_9:
interrupt_handler_10:
interrupt_handler_12:
interrupt_handler_13:
interrupt_handler_14:
interrupt_handler_15:
        RET                                       ; placeholder: just return


;=========================================================
; name:        machine_external_interrupt
; description: handles any machine interrupts
; parameters:  none
; returns:     none
;=========================================================
machine_external_interrupt:
        subi    sp,     sp,     4
        sw      ra,     [sp]

        ; check if timer has called the interrupt
        li      t0,     EXTERNAL_INTERRUPT_CONTROLLER
        lw      t1,     [t0]
        andi    t1,     t1,     EIC_TIMER_BIT_MASK     ; check if the timer called the interrupt
        beqz    t1,     no_external_interrupt

        CALL    timer_interrupt_handler

no_external_interrupt:
        lw      ra,     [sp]
        addi    sp,     sp,     4
        RET

;=========================================================
; name:        timer_interrupt_handler
; description: handles any timer interrupt routines
;             
; parameters:  none
; returns:     none
;=========================================================
timer_interrupt_handler:
        subi    sp,     sp,     4
        sw      ra,     [sp]

        CALL    check_keyboard
        CALL    morse_code_FSM
 
        lw      ra,     [sp]
        addi    sp,     sp,     4


;=========================================================
; name:        check_keyboard
; description: handles any keyboard operations including
;              scanning and adding it to the queue
; parameters:  none
; returns:     none
;=========================================================
check_keyboard:
        subi    sp,     sp,     40                    ; push working registers to the stack
        sw      ra,     36[sp]
        sw      a0,     32[sp]
        sw      t0,     28[sp]
        sw      t1,     24[sp]
        sw      t2,     20[sp]
        sw      t3,     16[sp]
        sw      t4,     12[sp]
        sw      t5,     8[sp]
        sw      t6,     4[sp]
        sw      s1,     [sp]

        sw      zero,   PIO_DATA,       t6          ; initialise to 0 to start off with
        la      t6,     KEYBOARD_BUTTONS            ; keyboard button array
        li      t2,     PIO_ROW_BASE                ; row base value
        li      t4,     PIO_NUM_ROWS                ; load the number of rows

every_keyboard_row:
        beqz    t4,     finished_every_row          ; check if we have gone through every row
        li      t3,     PIO_DATA                    ; load the address of PIO data
        sw      t2,     PIO_SET_OFFSET[t3]          ; activate row
    
        lw      t0,     PIO_DATA                    ; get the value held in current row
        
        sw      t2,     PIO_CLEAR_OFFSET[t3]        ; disable row
        li      t3,     PIO_COLUMN_BASE             ; point to the column base
        li      t5,     PIO_NUM_COLS                ; number of columns to go through

every_keyboard_column:
        beqz    t5,     finished_every_column       ; check if we have gone through all the columns
        and     t1,     t0,     t3                  ; check if the current row and column button has been pressed
        beqz    t1,     not_clicked                 ; check if clicked or not

        lbu     t1,     [t6]                        ; load the current value
        li      s1,     MAX_BOUNCE_PERIOD           ; so we dont increment above this
        beq     t1,     s1,     after_checking
        addi    t1,     t1,     1                   ; increment the count by 1 for the specific position in the array
        j       after_checking

not_clicked:
        lbu     t1,     [t6]                        ; load the current value
        beqz    t1,     after_checking              ; so we dont decrement below
        subi    t1,     t1,     1

after_checking:
        sb      t1,     [t6]

        addi    t6,     t6,     1                   ; point to the next position in the array
        subi    t5,     t5,     1                   ; decrement the counter
        slli    t3,     t3,     1                   ; move the mask so the next bit is being activated
        j       every_keyboard_column

finished_every_column:
        subi    t4,     t4,     1                   ; decrement the counter
        slli    t2,     t2,     1                   ; move to next column mask

        j       every_keyboard_row


        

finished_every_row:
        la      t1,     KEYBOARD_BUTTONS
        la      t2,     KEYBOARD_PREV_STATES
        li      t3,     NUM_BUTTONS

queue_processing:
        bltz    t3,     finish_queue_processing     ; for all the buttons

        lbu     t4,     [t1]                        ; load the value of the button state
        li      t5,     MAX_BOUNCE_PERIOD
        bne     t4,     t5,     assign_prev_state_0 ; check if button is held or not
        lb      t4,     [t2]                        ; load the status
        bnez    t4,     next_element                ; if the button is already pressed do not register
        addi    t4,     t4,     1                   ; set the button to being pressed
        sb      t4,     [t2]

        la      t4,     CHAR_SET                    ; load the look up table
        add     t4,     t3,     t4                  ; index into table
        lb      t4,     [t4]                        ; get ASCII character

        mv      a0,     t4
        CALL    fifo_push_queue                     ; push element to the queue
        j       next_element


assign_prev_state_0:
        bne     t4,     zero,   next_element        ; check if the counter is 0 therefore button released
        sb      zero,   [t2]

next_element:
        addi    t1,     t1,     1
        addi    t2,     t2,     1
        subi    t3,     t3,     1
        j       queue_processing

finish_queue_processing:
        li      t0,     TIMER_BASE
        li      t1,     TERMINAL_BIT_MASK
        sw      t1,     TIMER_DATA_CLEAR_OFFSET[t0]

        lw      ra,     36[sp]
        lw      a0,     32[sp]
        lw      t0,     28[sp]
        lw      t1,     24[sp]
        lw      t2,     20[sp]
        lw      t3,     16[sp]
        lw      t4,     12[sp]
        lw      t5,     8[sp]
        lw      t6,     4[sp]
        lw      s1,     [sp]

        addi    sp,     sp,     40
        RET


;=========================================================
; name:        fifo_push_queue
; description: pushes an element to the queue. The queue tail
;              always points to the next available memory location.
;              Logic enforces that the tail == head when the queue
;              is empty. When it is full, the tail will point to the
;              memory location before the head, and the character being
;              attempted to be pushed is ignored.
; parameters:  a0: the character to be pushed to the queue
; returns:     none
;=========================================================
fifo_push_queue:
        subi    sp,     sp,     16
        sw      t4,     12[sp]                     ; push working registers
        sw      t3,     8[sp]
        sw      t2,     4[sp]
        sw      t1,     [sp]

        la      t4,     KEYBOARD_QUEUE_END         ; load the end of the queue
        lw      t1,     KEYBOARD_QUEUE_TAIL        ; get the address of the tail
        lw      t2,     KEYBOARD_QUEUE_HEAD        ; get the address of the head
        mv      t3,     t1                         ; make a copy of the tail pointer

        addi    t3,     t3,     1                  ; increment the copy of the tail pointer
        bne     t1,     t4,     check_if_full      ; check if the tail is at the end of the queue

        la      t3,     KEYBOARD_QUEUE_START       ; load address of the keyboard start into tail

check_if_full:
        beq     t3,     t2,     ignore_character   ; ignore the character if queue is full
        sb      a0,     [t1]                       ; store the character at the tail
        sw      t3,     KEYBOARD_QUEUE_TAIL, t1    ; store the new tail

ignore_character:
        lw      t1,     [sp]                       ; pop old registers
        lw      t2,     4[sp]
        lw      t3,     8[sp]
        lw      t4,     12[sp]
        addi    sp,     sp,     16
        RET



;;=========================================================
; name:        fifo_pop_queue
; description: pop an element off the queue if not empty
; parameters:  none
; returns:     a0: the ascii character being popped. if none
;              return -1
;=========================================================
fifo_pop_queue:
        subi    sp,     sp,     8
        sw      t1,     4[sp]
        sw      t0,     [sp]

        lw      t0,     KEYBOARD_QUEUE_HEAD
        lw      t1,     KEYBOARD_QUEUE_TAIL
        li      a0,     -1
        beq     t0,     t1,     queue_empty        ; check if the queue is empty or not

        lb      a0,     [t0]                       ; pop character
        addi    t0,     t0,     1                  ; increment head

        la      t1,     KEYBOARD_QUEUE_END
        bne     t0,     t1,     no_wrapping_needed ; checking if wrapping logic is needed
        la      t0,     KEYBOARD_QUEUE_START

no_wrapping_needed:
        sw      t0,     KEYBOARD_QUEUE_HEAD, t1

queue_empty:
        lw      t0,     [sp]                       ; pop old registers
        lw      t1,     4[sp]
        addi    sp,     sp,     8
        RET


;=========================================================
; name:        trap_handler_routine
; description: handles trap and returns to mhandler
; parameters:  none
; returns:     to mhandler
;=========================================================
trap_handler_routine:
        subi    sp,     sp,     4
        sw      ra,     [sp]

        andi    t0,     t0,     0xF                ; guarantees in range
        la      t1,     trap_table                 ; pointer to trap_table
        slli    t0,     t0,     2                  ; multiply cause to word offset
        add     t1,     t0,     t1                 ; index into table
        lw      t1,     [t1]                       ; get handler address

        jalr    t1                                 ; jump to specific handler

        lw      ra,     [sp]
        addi    sp,     sp,     4

        csrr    t0,     MEPC                       ; address that called trap handler
        addi    t0,     t0,     4                  ; return to next instruction
        csrw    MEPC,   t0

        RET



;===== TRAP TABLE ========================================
trap_table:
        defw    trap_handler_0
        defw    trap_handler_1
        defw    trap_handler_2
        defw    trap_handler_3
        defw    trap_handler_4
        defw    trap_handler_5
        defw    trap_handler_6
        defw    trap_handler_7
        defw    ECALL_handler
        defw    trap_handler_9
        defw    trap_handler_10
        defw    trap_handler_11
        defw    trap_handler_12
        defw    trap_handler_13
        defw    trap_handler_14
        defw    trap_handler_15


;===== DEFAULT TRAP HANDLERS =============================
trap_handler_0:
trap_handler_1:
trap_handler_2:
trap_handler_3:
trap_handler_4:
trap_handler_5:
trap_handler_6:
trap_handler_7:
trap_handler_9:
trap_handler_10:
trap_handler_11:
trap_handler_12:
trap_handler_13:
trap_handler_14:
trap_handler_15:
        RET                                       ; placeholder: just return


;=========================================================
; name:        ECALL_handler
; description: dispatches ECALL based on a7 using ECALL_table
; parameters:  a7 = ECALL index
; returns:     via return_from_ECALL
;=========================================================
ECALL_handler:
        la      t1,     ECALL_table               ; pointer to ECALL_table
        andi    a7,     a7,     0xF               ; guarantees in range
        slli    a7,     a7,     2                 ; multiply index to word offset
        add     t1,     t1,     a7                ; index into table
        lw      t1,     [t1]                      ; get function address

        subi    sp,     sp,     4
        sw      ra,     [sp]

        jalr    t1                                ; call function

        lw      ra,     [sp]
        addi    sp,     sp,     4
        RET


;===== ECALL JUMP TABLE ==================================
ECALL_table:
        defw    print_character_to_LCD            ; 0
        defw    transalate_char_to_morse_call     ; 1
        defw    return_button_status              ; 2
        defw    clear_LCD_screem                  ; 3
        defw    get_keypress_ecall                ; 4
        defw    play_morse_routine                ; 5
        defw    EMPTY2                            ; 6
        defw    EMPTY3                            ; 7
        defw    EMPTY12                           ; 8
        defw    EMPTY13                           ; 9
        defw    EMPTY4                            ; 10
        defw    EMPTY5                            ; 11
        defw    EMPTY6                            ; 12
        defw    EMPTY7                            ; 13
        defw    EMPTY8                            ; 14
        defw    EMPTY9                            ; 15
        defw    EMPTY10                           ; 6

EMPTY1:
EMPTY2:
EMPTY3:
EMPTY4:
EMPTY5:
EMPTY6:
EMPTY7:
EMPTY8:
EMPTY9:
EMPTY10:
EMPTY11:
EMPTY12:
EMPTY13:
        RET


;=========================================================
; name:        print_character_to_LCD
; description: prints ASCII in a0 to LCD
; parameters:  a0 = ASCII to output
; returns:     nothing
;=========================================================
print_character_to_LCD:
        li      a1,     0

        subi    sp,     sp,     4
        sw      ra,     [sp]

        CALL    print_character

        lw      ra,     [sp]
        addi    sp,     sp,     4
        RET


;=========================================================
; name:        clear_LCD_screem
; description: clears the LCD screen (control write)
; parameters:  none
; returns:     nothing
;=========================================================
clear_LCD_screem:
        li      a0,     CLEAR_SCREEN_VALUE        ; clear screen value
        li      a1,     1                         ; mode bit --> clear screen mode

        subi    sp,     sp,     4
        sw      ra,     [sp]

        CALL    print_character

        lw      ra,     [sp]
        addi    sp,     sp,     4
        RET


;=========================================================
; name:        return_button_status
; description: returns SW status in a0 (masked)
; parameters:  a0: the button of interest
; returns:     a0 = SW masked value
;=========================================================
return_button_status:
        li      t0,     LED_BASE
        lb      t1,     LED_BUTTON_OFFSET[t0]

        li      t2,     SW1
        beq     a0,     t2,     SW1_STATUS

        li      t2,     SW2
        beq     a0,     t2,     SW2_STATUS

SW3_STATUS:
        andi    a0,     t1,     SW3_MASK
        RET

SW1_STATUS:
        andi    a0,     t1,     SW1_MASK
        RET

SW2_STATUS:
        andi    a0,     t1,     SW2_MASK
        RET


;=========================================================
; name:        increment_counter
; description: increments the counter by 1
; parameters:  none
; returns:     a0 = 0 (not completed) or 1 (completed)
;=========================================================
increment_counter:
        li      t0,     TIMER_BASE

        la      t1,     TIMER_VALUE               ; get the current timer value
        lw      t2,     [t1]
        addi    t2,     t2,     1                 ; increment the timer value
        sw      t2,     [t1]                      ; store the value back in memory

;===== RESETTING TERMINAL BIT ============================
        li      t3,     TERMINAL_BIT_MASK
        sw      t3,     TIMER_DATA_CLEAR_OFFSET[t0]
        mv      a0,     t2                        ; move the number to be printed to be a param

        subi    sp,     sp,     4
        sw      ra,     [sp]

        CALL    print_num_to_screen

        lw      ra,     [sp]
        addi    sp,     sp,     4
        RET


;=========================================================
; name:        print_num_to_screen
; description: prints the number to the screen
; parameters:  a0 = the number to be printed
; returns:     none
;=========================================================
print_num_to_screen:
        subi    sp,     sp,     4
        sw      ra,     [sp]

;===== PROCESS ALL DIGITS ================================
        mv      s1,     a0                        ; move the number to an s register
        li      a0,     CLEAR_SCREEN_VALUE        ; clear screen value
        li      a1,     1                         ; mode bit --> clear screen mode
        CALL    print_character                   ; clear screen first

        la      s2,     decimal_printing_table    ; the printing table is defined in the timer_library

all_digits_routine:
        lw      t0,     [s2]                      ; current divisor
        beqz    t0,     finished_print

        div     t1,     s1,     t0                ; quotient digit
        rem     s1,     s1,     t0                ; remainder for next step

        addi    t1,     t1,     CONVERTING_TO_ASCII
        mv      a0,     t1                        ; pass the ascii character to be printed
        li      a1,     0                         ; pass the print char mode to the function
        CALL    print_character

        addi    s2,     s2,     4                 ; next divisor
        j       all_digits_routine

finished_print:
        lw      ra,     [sp]
        addi    sp,     sp,     4
        RET


;=========================================================
; name:        get_keypress_ecall
; description: gets the next key from the queue
; parameters:  none
; returns:     a0 = the key pressed or -1 if none
;=========================================================
get_keypress_ecall:
        subi    sp,     sp,     4
        sw      ra,     [sp]

        CALL    fifo_pop_queue

        lw      ra,     [sp]
        addi    sp,     sp,     4
        RET


;=========================================================
; name:        transalate_char_to_morse_call
; description: transalates the chat to morese code and pushes
;              it onto the morse code queue
; parameters:  a0: The character to be pushed 
; returns:     none
;=========================================================
transalate_char_to_morse_call:
        subi    sp,     sp,     4
        sw      ra,     [sp]

        mv      t0,     a0                            
        subi    t0,     t0,     'A'
        bltz    t0,     not_letter
        andi    t0,     t0,     0xF                ;  ensure it is in the trap handler range
        la      t1,     MORSE_SET       ; pointer to morse code table
        slli    t0,     t0,     2                 ; multiply cause to word offset
        add     t1,     t0,     t1                ; index into table
        lw      t1,     [t1]                      ; get the morse code value
      
        mv      a0,     t1
        CALL   fifo_push_morse_queue
not_letter:
        lw      ra,     [sp]
        addi    sp,     sp,     4
        RET




;=========================================================
; name:        fifo_push_morse_queue
; description: pushes morse code to queue. The queue tail
;              always points to the next available memory location.
;              Logic enforces that the tail == head when the queue
;              is empty. When it is full, the tail will point to the
;              memory location before the head, and the character being
;              attempted to be pushed is ignored.
; parameters:  a0: the morse code to be pushed to the queue
; returns:     none
;=========================================================
fifo_push_morse_queue:
        subi    sp,     sp,     24
        sw      t6,     20[sp]                     ; push working registers
        sw      t5,     16[sp]                     
        sw      t4,     12[sp]
        sw      t3,     8[sp]
        sw      t2,     4[sp]
        sw      t1,     [sp]

        la      t4,     MORSE_QUEUE_END         ; load the end of the queue
        lw      t1,     MORSE_QUEUE_TAIL        ; get the address of the tail
        lw      t2,     MORSE_QUEUE_HEAD        ; get the address of the head
        mv      t3,     t1                         ; make a copy of the tail pointer

        addi    t3,     t3,     4                  ; increment the copy of the tail pointer by a word
        bne     t3,     t4,     check_if_morse_full

        la      t3,     MORSE_QUEUE_START       
        
check_if_morse_full:                                     ; checking if there is enough space on the queue
        beq     t3,     t2,     ignore_morse_character   ; ignore the input if queue is full
        li      t4,     -1
        beq     a0,     t4,     ignore_morse_character ; ignore if it is not a valid char
        sw      a0,     [t1]
        addi    t1,     t1,     4
        sw      t3,     MORSE_QUEUE_TAIL, t6    ; store the new tail      

ignore_morse_character:
        lw      t1,     [sp]                       ; pop old registers
        lw      t2,     4[sp]
        lw      t3,     8[sp]
        lw      t4,     12[sp]
        lw      t5,     16[sp]
        lw      t6,     20[sp]
        addi    sp,     sp,     24
        RET

;=========================================================
; name:        fifo_pop_morse_queue
; description: pop an element off the queue if not empty
; parameters:  none
; returns:     a0: the morse code word being popped off or
;              return -1 if empty
;=========================================================
fifo_pop_morse_queue:
        subi    sp,     sp,     8
        sw      t1,     4[sp]
        sw      t0,     [sp]

        li      a0,     -1
        
        lw      t0,     MORSE_QUEUE_HEAD
        lw      t1,     MORSE_QUEUE_TAIL
        beq     t0,     t1,     morse_queue_empty        ; check if the queue is empty or not


        lw      a0,     [t0]                       ; pop number
        addi    t0,     t0,     4                  ; increment head

        la      t1,     MORSE_QUEUE_END
        bne     t0,     t1,     no_morse_wrapping_needed ; checking if wrapping logic is needed
        la      t0,     MORSE_QUEUE_START

no_morse_wrapping_needed:
        sw      t0,     MORSE_QUEUE_HEAD, t1

morse_queue_empty:
        lw      t0,     [sp]                       ; pop old registers
        lw      t1,     4[sp]
        addi    sp,     sp,     8
        RET



;=========================================================
; name:        fifo_morse_check_if_empty
; description: check if the queue us empty
; parameters:  none
; returns:     a0: returns -1 if emtpy else 1
;=========================================================
fifo_morse_check_if_empty:
        subi    sp,     sp,     8
        sw      t1,     4[sp]
        sw      t0,     [sp]

        
        lw      t0,     MORSE_QUEUE_HEAD
        lw      t1,     MORSE_QUEUE_TAIL
        beq     t0,     t1,     morse_fifo_empty        ; check if the queue is empty or not
        li      a0,     1                                ; return 1 if not empty
        j return_empty_status

morse_fifo_empty:
        li      a0,     -1

return_empty_status:
        lw      t0,     [sp]                             ; pop old registers
        lw      t1,     4[sp]
        addi    sp,     sp,     8
        RET


;=========================================================
; name:        morse_code_FSM
; description: FSM which flashes the LED in morse code
; parameters:  none
; returns:     none
;=========================================================
morse_code_FSM:

        subi    sp,     sp,     36                    ; push working registers to the stack
        sw      ra,     32[sp]
        sw      a0,     28[sp]
        sw      t0,     24[sp]
        sw      t1,     20[sp]
        sw      t2,     16[sp]
        sw      t3,     12[sp]
        sw      t4,     8[sp]
        sw      t5,     4[sp]
        sw      t6,     [sp]

        lw      t0,     CURRENT_STATE             ; get the current state 
        andi    t0,     t0,     0x7               ;  ensure that it is in range 
        la      t1,     MORSE_CODE_STATES         ; pointer to morse code table
        slli    t0,     t0,     2                 ; multiply cause to word offset
        add     t1,     t0,     t1                ; index into table
        lw      t1,     [t1]                      ; get the morse code value
        jalr    t1                                ; jump to a value held here and store the return address
        
        lw      ra,     32[sp]
        lw      a0,     28[sp]
        lw      t0,     24[sp]
        lw      t1,     20[sp]
        lw      t2,     16[sp]
        lw      t3,     12[sp]
        lw      t4,     8[sp]
        lw      t5,     4[sp]
        lw      t6,     [sp]
        addi    sp,     sp,     36
        RET
        
S0_IDLE:
                                                ; 1. Has user pressed play?
        lw      t0,     TRANSLATE_READY
        beqz    t0,     S0_done

                                                ; 2. Have we played up to the saved tail?
        lw      t0,     MORSE_QUEUE_HEAD
        lw      t1,     TRANSLATE_END_TAIL
        beq     t0,     t1,     S0_finished_message

                                                ; 3. There is a saved Morse word to play
        li      t0,     S1
        sw      t0,     CURRENT_STATE, t6
        RET

S0_finished_message:
        sw      zero,   TRANSLATE_READY, t6

        ; optional, but tidy
        li      t0,     S0
        sw      t0,     CURRENT_STATE, t6

S0_done:
        RET 

S1_LOAD_WORD:
        subi    sp,     sp,     4
        sw      ra,     [sp]
        CALL    fifo_pop_morse_queue
        lw      ra,     [sp]
        addi    sp,     sp,     4

        sw      a0,     CURRENT_WORD, t6
        sw      zero,   CURRENT_INDEX, t6

        li      t0,     S2
        sw      t0,     CURRENT_STATE, t6
        RET

S2_LOAD_SYMBOL:
        lw   t0,        CURRENT_INDEX              ; get the current index 

        li   t2,        4
        beq  t0,        t2,     finished_char      ; if the index is 4, we have done the entire word

        la      t1,     CURRENT_WORD               ; get the address of the current word
        add     t1,     t1,     t0                 ; get the address of the current byte 
        lbu      t1,     [t1]                       ; load the value at that index
        li      t2,     DOT                          ; checking if it is a dot or a dash
        beq     t1,     t2,     dots
        li      t2,     DASH
        beq     t1,     t2,     dashes

        j       finished_char                  ; if 0 is seen, it means that the word is done

dots:
        li      t2,     DOT_TICKS
        sw      t2,     CURRENT_TICKS,  t6
        j next_S3

dashes:
        li      t2,     DASH_TICKS
        sw      t2,     CURRENT_TICKS,  t6
next_S3: 
        li      t1,      LIGHT_ON
        sb      t1,     BUZZER,       t6
        li      t0,     S3
        sw      t0,     CURRENT_STATE,  t6        ; update the next state to S3  
        RET

finished_char:
        li      t0,     CHAR_GAP_TICKS
        sw      t0,     CURRENT_TICKS,  t6
        li      t0,     S5
        sw      t0,     CURRENT_STATE,  t6        ; update the next state to S5 as the word is done     
        RET

S3_LED_ON:
        lw      t0,     CURRENT_TICKS           ; get the current amount of ticks
        beq     t0,     zero,   finish_ticks                    ; check if it is done or not
        subi   t0,     t0,     1
        sw      t0,     CURRENT_TICKS,  t6
        RET
finish_ticks:
        li      t1,      LIGHT_OFF
        sb      t1,     BUZZER,       t6
        li      t0,     SYMBOL_GAP_TICKS        ; add space between each light 
        sw      t0,     CURRENT_TICKS,  t6           
        li      t0,      S4                     ; move to the next state
        sw      t0,     CURRENT_STATE,  t6
        RET
S4_LED_OFF_GAP:
        lw      t0,     CURRENT_TICKS           ; get the current amount of ticks
        beq     t0,     zero,   finish_gap_ticks                    ; check if it is done or not
        subi   t0,     t0,     1
        sw      t0,     CURRENT_TICKS,  t6
        RET
finish_gap_ticks:
        lw      t0,     CURRENT_INDEX
        addi    t0,     t0,     1               ; move to the next index
        sw      t0,     CURRENT_INDEX,  t6      
        li      t0,      S2                    ; move to the next state
        sw      t0,     CURRENT_STATE,  t6
        RET


S5_CHAR_GAP:
        lw      t0,     CURRENT_TICKS           ; get the current amount of ticks
        beq     t0,     zero,   finish_char_ticks                    ; check if it is done or not
        subi   t0,     t0,     1
        sw      t0,     CURRENT_TICKS,  t6
        RET

finish_char_ticks:                              ; if character done, return back to idle
        li      t0,     S0
        sw      t0,     CURRENT_STATE,  t6
        RET
S6:
S7:
        RET

       




;=========================================================
; name:        play_morse_routine
; description: snapshots current Morse queue tail and starts
;              Morse playback
;=========================================================
play_morse_routine:
        lw      t0,     MORSE_QUEUE_TAIL
        sw      t0,     TRANSLATE_END_TAIL, t6

        li      t1,     1
        sw      t1,     TRANSLATE_READY, t6
        RET