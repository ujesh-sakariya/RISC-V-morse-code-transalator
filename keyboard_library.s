;---------------------------------------------------------
;                   keyboard_library
;                   Ujesh Sakariya
;                   Version 1.0
;                   March 25th 2026
;
; This library contains functions to get keyboard inputs 
; Last modified 27/3/26
; known bugs: None
;---------------------------------------------------------




;=========================================================
; name:        get_keypress
; description: get the ascii value of the key being pressed
; parameters:  none
; returns:     a0: ascii value or -1 if none
;=========================================================
get_keypress:
    li      a7,     ECALL_get_key_inp      
    ecall
    ret