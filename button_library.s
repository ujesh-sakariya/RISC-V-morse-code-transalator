;---------------------------------------------------------
;                   button_library
;                   Ujesh Sakariya
;                   Version 1.0
;                   February 19th 2026
;
; This library contains functions to read the status of
; hardware switches via ECALL wrappers.
;
; Last modified 2/3/26
; known bugs: None
;---------------------------------------------------------


;=====DEFINITIONS=========================================


SW1                     equ     1
SW2                     equ     2
SW3                     equ     3

;=========================================================
; name:        get_status
; description: gets the status of a button
; parameters:  a0: the button for which we want the status of
; returns:     a0 = status of the button (masked value from kernel)
;=========================================================
get_status:
        li      a7,     ECALL_GET_STATUS
        ecall
        ret
