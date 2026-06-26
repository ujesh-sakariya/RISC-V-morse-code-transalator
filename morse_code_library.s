;---------------------------------------------------------
;                   morse_code_library
;                   Ujesh Sakariya
;                   Version 1.0
;                   April 30th 2026
;
; This library contains the function to light up an LED in
; morse code 
; Last modified 27/3/26
; known bugs: None
;---------------------------------------------------------




;=========================================================
; name:        transalate_char_to_morse
; description: takes a character A-F and converts it to morse
;               and pushes it onto the show morse code 
;               queue
; parameters:  a0: the character to be transalated to morse code
; returns:     nothing
;=========================================================
transalate_char_to_morse:
    li      a7,     ECALL_transalate_char_to_morse
    ecall
    ret

;=========================================================
; name:        play_morse
; description: plays the morse code on the buzzer
; parameters: none
; returns:     nothing
;=========================================================
play_morse:
    li      a7,     ECALL_play_morse
    ecall
    ret