;---------------------------------------------------------
;                   print_character
;                   Ujesh Sakariya
;                   Version 1.0
;                   February 19th 2026
;
; This function takes an ASCII character and prints it to
; the LCD screen. This is a machine mode service, the
; character is passed and printed to the LCD
;
; Last modified 2/3/26
; known bugs: None
;---------------------------------------------------------


;=====LIBRARY DEFINITIONS=================================
LCD_READ_AND_CONTROL            equ     0b0000_0001
LCD_WRITE_AND_DATA              equ     0b0000_0010
LCD_ENABLE_BUS                  equ     0b0000_0100
LCD_DISABLE_BUS                 equ     0b0000_0000
LCD_STATUS_BYTE_MASK            equ     0b1000_0000
LCD_WRITE_AND_CONTROL           equ     0b0000_0000
LCD_CONTROL_BIT_OFFSET          equ     1


;=====DELAYS==============================================
LCD_ENABLE_PULSE_WIDTH_DELAY    equ     5
LCD_READ_DELAY                  equ     4
LCD_EXTRA_PULSE_WIDTH_DELAY     equ     1
LCD_ENABLE_PULSE_SPACING        equ     12

        align


;=========================================================
; name:        print_character
; description: outputs a character to the LCD screen
; parameters:  a0 = ASCII value to output
;              a1 = 0 -> printing character, 1 -> clearing screen
; returns:     nothing
;=========================================================
print_character:
        li      t2,     LCD_DATA                        ; t2 = LCD_DATA base address

        subi    sp,     sp,     8                       ; allocate stack space
        sw      s1,     4[sp]                            
        sw      ra,     [sp]                             

        mv      s1,     a0                              ; save character/control byte in s1

        li      t1,     LCD_READ_AND_CONTROL            ; set to read and control mode
        sb      t1,     LCD_CONTROL_BIT_OFFSET[t2]      


;=====WAIT UNTIL LCD IS IDLE==============================
while_not_idle:
        li      t1,     LCD_ENABLE_BUS                  ; enable bus high
        addi    t3,     t2,     LCD_DATA_SET_OFFSET         
        sb      t1,     LCD_CONTROL_BIT_OFFSET[t3]          

        li      a0,     LCD_READ_DELAY + LCD_EXTRA_PULSE_WIDTH_DELAY    
        CALL    delay_loop

        lb      t4,     [t2]                            ; read LCD status byte

        li      t1,     LCD_ENABLE_BUS                  ; disable bus (clear enable)
        addi    t3,     t2,     LCD_DATA_CLEAR_OFFSET       
        sb      t1,     LCD_CONTROL_BIT_OFFSET[t3]          

        li      a0,     LCD_ENABLE_PULSE_SPACING        ; spacing between enable pulses
        CALL    delay_loop

        andi    t4,     t4,     LCD_STATUS_BYTE_MASK    ; mask busy bit
        bnez    t4,     while_not_idle                  ; loop until not busy


;=====SELECT WRITE MODE===================================
        bnez    a1,     clear_screen_signals            ; if a1 != 0 -> control write

        li      t1,     LCD_WRITE_AND_DATA              ; normal character write
        j       write_signal

clear_screen_signals:
        li      t1,     LCD_WRITE_AND_CONTROL          

write_signal:
        li      t2,     LCD_DATA                         
        sb      t1,     LCD_CONTROL_BIT_OFFSET[t2]       ; set write mode


;=====WRITE BYTE TO LCD===================================
        li      t6,     LCD_DATA                          
        sb      s1,     [t6]                             ; write the byte to LCD

        li      t1,     LCD_ENABLE_BUS                   ; enable bus high
        addi    t3,     t2,     LCD_DATA_SET_OFFSET        
        sb      t1,     LCD_CONTROL_BIT_OFFSET[t3]       

        li      a0,     LCD_ENABLE_PULSE_WIDTH_DELAY     ; pulse width delay
        CALL    delay_loop

        li      t1,     LCD_ENABLE_BUS                   ; disable bus (clear enable)
        addi    t3,     t2,     LCD_DATA_CLEAR_OFFSET     
        sb      t1,     LCD_CONTROL_BIT_OFFSET[t3]        


;=====RETURN==============================================
        lw      ra,     [sp]                             ; restore return address
        lw      s1,     4[sp]                             
        addi    sp,     sp,     8                         
        ret                                 


;=====DELAY FUNCTION======================================
delay_loop:
        subi    a0,     a0,     1                          
        bgtz    a0,     delay_loop                        
        ret                                                