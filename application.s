;---------------------------------------------------------
;                   Application code 
;                   Ujesh Sakariya
;                   Version 1.0
;                   March 27th 2026
;
; This program is a morse coee transalator
;
; Last modified 27/3/26
; known bugs: None
;---------------------------------------------------------




;=====PRIVILEGE MEMORY====================================
        INCLUDE startup.s
        INCLUDE trap_handler.s
        INCLUDE print_character.s

        org     0x0004_0000

; User stack
user_stack_space        DEFS    1000
bottom_of_stack

finish_startup
        j       start


;=====APPLICATION CODE====================================
        INCLUDE system_information.s
        INCLUDE print_library.s
        INCLUDE button_library.s
        INCLUDE keyboard_library.s
        INCLUDE morse_code_library.s


        align

start:
                                                                ; First check if user pressed SW1 to play Morse
        li      a0,     SW1
        CALL    get_status
        bnez    a0,     start_playback

                                                                ; Then check if a keyboard key was typed
        CALL    get_keypress
        bltz    a0,     start

                                                                ; Save char, print it, translate it
        mv      s1,     a0
        CALL    print_char

        mv      a0,     s1
        CALL    transalate_char_to_morse

        j       start

start_playback:
        CALL    clear_screen
        CALL    play_morse
        j       start