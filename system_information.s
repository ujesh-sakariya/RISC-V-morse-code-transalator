;---------------------------------------------------------
;                   hardware_defines
;                   Ujesh Sakariya
;                   Version 1.0
;                   February 19th 2026
;
; This program defines labels (base addresses + offsets)
; for hardware peripherals used by the system.
;
; Last modified 27/3/26
; known bugs: None
;---------------------------------------------------------


;=====HARDWARE DEFINITIONS================================

;=====LCD REGISTERS=======================================
LCD_DATA                        equ     0x0001_0100
LCD_DATA_CLEAR_OFFSET           equ     8
LCD_DATA_SET_OFFSET             equ     12


;=====TIMER PERIPHERAL====================================
TIMER_BASE                      equ     0x0001_0200
TIMER_LIMIT_OFFSET              equ     0x04
TIMER_STATUS_OFFSET             equ     0x0C
TIMER_DATA_CLEAR_OFFSET         equ     0x10
TIMER_DATA_SET_OFFSET           equ     0x14


;=====LED PERIPHERALS=====================================
LED_BASE                        equ     0x0001_0000
LED_BUTTON_OFFSET               equ     1


;====EXTERNAL INTERRUPT CONTROLLER========================
EXTERNAL_INTERRUPT_CONTROLLER   equ     0x0001_0400
EIC_ENABLE_OFFSET               EQU     0X04
EIC_MODE_OFFSET                 equ     0x0C
;EIC_MODE_SET_OFFSET            equ     0x14
;EIC_MODE_CLEAR_OFFSET          equ     0x10


;==PIO PERIPHERAL=========================================
PIO_DATA                        equ     0x0001_0300
PIO_DIRECTION_OFFSET            equ     0x04
PIO_CLEAR_OFFSET                equ     0x08
PIO_SET_OFFSET                  equ     0x0C     
     

;==LED PERIPHERAL =========================================
LED_BASE                        equ     0x00010000

;==I/O EXPANSION ==========================================
BUZZER                          equ     0x00020000
PIN_FUNCTION                    equ     0x0001_0708