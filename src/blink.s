    .module blink
    .globl _blink

PB_ODR = 0x5005
PB_DDR = 0x5007
PB_CR1 = 0x5008

    .area CODE
_blink:
    bset PB_DDR, #5
    bset PB_CR1, #5
loop:
    bcpl PB_ODR, #5
    ldw  x, #0xffff
delay:
    decw x
    jrne delay
    jra  loop
