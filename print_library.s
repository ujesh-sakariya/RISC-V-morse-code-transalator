;---------------------------------------------------------
;                   print_library
;                   Ujesh Sakariya
;                   Version 1.0
;                   February 19th 2026
;
; This library contains functions to print strings and
; numbers to the LCD via ECALLs, plus a clear screen helper.
;
; Last modified 2/3/26
; known bugs: None
;---------------------------------------------------------


;=====CONSTANTS / TABLES==================================

; decimal printing table (divisors)
decimal_printing_table:
        defw    10000
        defw    1000
        defw    100
        defw    10
        defw    1
        defw    0


;=====DEFINITIONS=========================================

CONVERTING_TO_ASCII           equ     '0'
CLEAR_SCREEN_VALUE            equ     0x01



;=========================================================
; name:        print_string
; description: prints a null-terminated string by ECALLing
;              the character print service for each byte
; parameters:  a0 = pointer to start of string
; returns:     nothing
;=========================================================
print_string:
      

        ; move the parameter to the function variable s1
        mv      s1,     a0

;=========================================================
while_not_null:
        lb      a0,     [s1]                       ; load ASCII char
        beqz    a0,     exit_print_string          ; if 0, exit

        li      a7,     ECALL_PRINT_CHAR           ; ECALL function number (print char)
        ecall

        addi    s1,     s1,     1                  ; next character
        j       while_not_null

;=====RETURN==============================================
exit_print_string:
      
        ret


;=========================================================
; name:        print_number
; description: prints a0 as a 5-digit decimal number using
;              decimal_printing_table.
; parameters:  a0 = number to be printed
; returns:     nothing
;=========================================================
print_number:
        ; move the parameter to the function variable s1
        mv      s1,     a0


        la      s2,     decimal_printing_table

;=====PROCESS ALL DIGITS==================================
all_digits:
        lw      t0,     [s2]                       ; current divisor
        beqz    t0,     finished_printing_numbers

        div     t1,     s1,     t0                 ; quotient digit
        rem     s1,     s1,     t0                 ; remainder for next step

        addi    t1,     t1,     CONVERTING_TO_ASCII
        mv      a0,     t1
        li      a7,     ECALL_PRINT_CHAR           ; ECALL function number (print char)
        ecall

        addi    s2,     s2,     4                  ; next divisor
        j       all_digits

;=====RETURN==============================================
finished_printing_numbers:
        lw      ra,     [sp]
        addi    sp,     sp,     4
        ret


;=========================================================
; name:        clear_screen
; description: clears the LCD screen via ECALL service
; parameters:  none
; returns:     nothing
;=========================================================
clear_screen:
       
        li      a0,     CLEAR_SCREEN_VALUE
        li      a7,     ECALL_CLEAR_SCREEN          ; ECALL function number (clear LCD)
        ecall

        ret

;=========================================================
; name:        print_char
; description: prints character to the screen
; parameters:  a0: the charactger to be printed 
; returns:     nothing
;=========================================================
print_char:
       
        li      a7,     ECALL_PRINT_CHAR         
        ecall
        ret