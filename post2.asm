; ============================================================
; post2.asm - Post-Contenido 2, Unidad 8
; Arquitectura de Computadores - UFPS 2026
; Estudiante: Juan David Kher  |  Codigo: 1152430
;
; Contenido:
;   Paso 1 - Suma  de 32 bits con ADC  (0x0001FFFF + 0x00010001)
;   Paso 2 - Resta de 32 bits con SBB  (0x00030000 - 0x00010001)
;   Paso 3 - Suma BCD empaquetada con DAA (47 + 38 = 85)
;   Paso 4 - Resta BCD empaquetada con DAS (73 - 28 = 45)
;   Paso 5 - Mini calculadora MUL/DIV con conversion ASCII
;
; Ensamblado:   nasm -f bin post2.asm -o post2.com
; Ejecucion:    post2.com
; ============================================================

ORG 100h

; ────────────────────────────────────────────────────────────
; CONSTANTES
; ────────────────────────────────────────────────────────────
CR      EQU 0Dh
LF      EQU 0Ah
DOLLAR  EQU '$'

; ────────────────────────────────────────────────────────────
section .data
; --- Paso 1: operandos 32 bits ---
; A = 0x0001FFFF = 131071 decimal
; B = 0x00010001 =  65537 decimal
; Esperado A+B = 0x00030000 = 196608 decimal
aLo     dw  0FFFFh          ; parte baja  de A
aHi     dw  0001h           ; parte alta  de A
bLo     dw  0001h           ; parte baja  de B
bHi     dw  0001h           ; parte alta  de B
resLo   dw  0               ; resultado parte baja
resHi   dw  0               ; resultado parte alta

; --- Paso 2: operandos para SBB ---
; A = 0x00030000, B = 0x00010001
; Esperado A-B = 0x0001FFFF
sbbALo  dw  0000h
sbbAHi  dw  0003h
sbbBLo  dw  0001h
sbbBHi  dw  0001h

; --- Paso 3/4: operandos BCD ---
BCD1    EQU 47h             ; BCD "47"
BCD2    EQU 38h             ; BCD "38"
BCD3    EQU 73h             ; BCD "73"
BCD4    EQU 28h             ; BCD "28"
bcdRes  db  0               ; almacena resultado BCD

; --- Mensajes Paso 1 ---
msgSep      db  '============================================', CR, LF, DOLLAR
msgP1       db  '  PASO 1: Suma 32 bits con ADC', CR, LF, DOLLAR
msgSumaOK   db  '  Suma OK: DX:AX = 0003:0000  (196608)', CR, LF, DOLLAR
msgSumaErr  db  '  ERROR en suma ADC.', CR, LF, DOLLAR

; --- Mensajes Paso 2 ---
msgP2       db  '  PASO 2: Resta 32 bits con SBB', CR, LF, DOLLAR
msgRestaOK  db  '  Resta OK: DX:AX = 0001:FFFF  (131071)', CR, LF, DOLLAR
msgRestaErr db  '  ERROR en resta SBB.', CR, LF, DOLLAR

; --- Mensajes Paso 3 ---
msgP3       db  '  PASO 3: Suma BCD con DAA (47+38)', CR, LF, DOLLAR
msgBCDpre   db  '  Sin DAA: AL = 7Fh  (invalido)', CR, LF, DOLLAR
msgBCDpost  db  '  Con DAA: BCD suma = $'
msgBCDok    db  '  -> Resultado correcto: 85', CR, LF, DOLLAR

; --- Mensajes Paso 4 ---
msgP4       db  '  PASO 4: Resta BCD con DAS (73-28)', CR, LF, DOLLAR
msgDASok    db  '  DAS OK: 45', CR, LF, DOLLAR
msgDASok2   db  '  DAS OK: 19  (caso prestamo 20-01)', CR, LF, DOLLAR
msgDASErr   db  '  ERROR en DAS.', CR, LF, DOLLAR

; --- Mensajes Paso 5 calculadora ---
msgP5       db  '  PASO 5: Mini Calculadora MUL/DIV', CR, LF, DOLLAR
msgOpA      db  '  Primer  operando (0-9): $'
msgOpB      db  CR, LF, '  Segundo operando (0-9): $'
msgOper     db  CR, LF, '  Operacion (* o /): $'
msgRes      db  CR, LF, '  Resultado: $'
msgDivCero  db  CR, LF, '  Division por cero.', CR, LF, DOLLAR
msgOpInv    db  CR, LF, '  Operacion no reconocida.', CR, LF, DOLLAR
crlf        db  CR, LF, DOLLAR

; ────────────────────────────────────────────────────────────
section .text
start:
    ; Inicializar DS con segmento de datos (@data en .com = CS)
    mov  ax, cs
    mov  ds, ax

; ════════════════════════════════════════════════════════════
; PASO 1 — Suma de 32 bits con ADC
; A (DX:AX) = 0001:FFFF   B (CX:BX) = 0001:0001
; Resultado esperado DX:AX = 0003:0000
; ════════════════════════════════════════════════════════════
    call printSep
    mov  ah, 09h
    mov  dx, msgP1
    int  21h

    mov  ax, [aLo]      ; AX = FFFFh (parte baja A)
    mov  dx, [aHi]      ; DX = 0001h (parte alta A)
    mov  bx, [bLo]      ; BX = 0001h (parte baja B)
    mov  cx, [bHi]      ; CX = 0001h (parte alta B)

    add  ax, bx         ; FFFFh + 0001h = 0000h, CF=1 (acarreo)
    adc  dx, cx         ; 0001h + 0001h + CF(1) = 0003h

    mov  [resLo], ax
    mov  [resHi], dx

    ; Verificar resultado
    cmp  ax, 0000h
    jne  .errSuma
    cmp  dx, 0003h
    jne  .errSuma

    mov  ah, 09h
    mov  dx, msgSumaOK
    int  21h
    jmp  .paso2

.errSuma:
    mov  ah, 09h
    mov  dx, msgSumaErr
    int  21h

; ════════════════════════════════════════════════════════════
; PASO 2 — Resta de 32 bits con SBB
; A = 0003:0000  B = 0001:0001
; Resultado esperado DX:AX = 0001:FFFF
; ════════════════════════════════════════════════════════════
.paso2:
    call printSep
    mov  ah, 09h
    mov  dx, msgP2
    int  21h

    mov  ax, [sbbALo]   ; AX = 0000h (parte baja A)
    mov  dx, [sbbAHi]   ; DX = 0003h (parte alta A)
    mov  bx, [sbbBLo]   ; BX = 0001h (parte baja B)
    mov  cx, [sbbBHi]   ; CX = 0001h (parte alta B)

    sub  ax, bx         ; 0000h - 0001h = FFFFh, CF=1 (prestamo)
    sbb  dx, cx         ; 0003h - 0001h - CF(1) = 0001h

    ; Verificar
    cmp  ax, 0FFFFh
    jne  .errResta
    cmp  dx, 0001h
    jne  .errResta

    mov  ah, 09h
    mov  dx, msgRestaOK
    int  21h
    jmp  .paso3

.errResta:
    mov  ah, 09h
    mov  dx, msgRestaErr
    int  21h

; ════════════════════════════════════════════════════════════
; PASO 3 — Suma BCD empaquetada con DAA
; 47h + 38h = 7Fh (binario) -> DAA -> 85h (BCD correcto)
; ════════════════════════════════════════════════════════════
.paso3:
    call printSep
    mov  ah, 09h
    mov  dx, msgP3
    int  21h

    ; Mostrar resultado sin DAA (para comparacion)
    mov  ah, 09h
    mov  dx, msgBCDpre
    int  21h

    ; Ahora con DAA
    mov  al, BCD1       ; AL = 47h
    add  al, BCD2       ; AL = 47h + 38h = 7Fh  (NO BCD valido)
    daa                 ; DAA ajusta: AL = 85h   (BCD correcto)
    mov  [bcdRes], al

    mov  ah, 09h
    mov  dx, msgBCDpost
    int  21h

    ; Imprimir nibble alto (decenas)
    mov  al, [bcdRes]
    mov  bl, al
    shr  al, 4          ; nibble alto -> decenas
    add  al, 30h        ; a ASCII
    mov  dl, al
    mov  ah, 02h
    int  21h

    ; Imprimir nibble bajo (unidades)
    mov  al, bl
    and  al, 0Fh        ; nibble bajo -> unidades
    add  al, 30h
    mov  dl, al
    mov  ah, 02h
    int  21h

    mov  ah, 09h
    mov  dx, crlf
    int  21h

    ; Verificar resultado
    cmp  byte [bcdRes], 85h
    jne  .errBCD
    mov  ah, 09h
    mov  dx, msgBCDok
    int  21h
    jmp  .paso4

.errBCD:
    ; Si llega aqui el DAA no funciono correctamente
    jmp  .paso4

; ════════════════════════════════════════════════════════════
; PASO 4 — Resta BCD con DAS
; Caso A: 73h - 28h = 4Bh -> DAS -> 45h
; Caso B: 20h - 01h = 1Fh -> DAS -> 19h  (ajuste nibble bajo)
; ════════════════════════════════════════════════════════════
.paso4:
    call printSep
    mov  ah, 09h
    mov  dx, msgP4
    int  21h

    ; Caso A: 73 - 28 = 45
    mov  al, BCD3       ; AL = 73h  BCD "73"
    sub  al, BCD4       ; AL = 73h - 28h = 4Bh  (NO BCD valido)
    das                 ; DAS ajusta: AL = 45h   (correcto)
    cmp  al, 45h
    jne  .errDAS

    mov  ah, 09h
    mov  dx, msgDASok
    int  21h

    ; Caso B: 20 - 01 = 19  (nibble bajo requiere ajuste)
    mov  al, 20h
    sub  al, 01h        ; AL = 1Fh  (nibble bajo = Fh > 9, invalido BCD)
    das                 ; DAS ajusta: AL = 19h, CF=0
    cmp  al, 19h
    jne  .errDAS

    mov  ah, 09h
    mov  dx, msgDASok2
    int  21h
    jmp  .paso5

.errDAS:
    mov  ah, 09h
    mov  dx, msgDASErr
    int  21h

; ════════════════════════════════════════════════════════════
; PASO 5 — Mini calculadora MUL / DIV con conversion ASCII
; Lee dos digitos (0-9) y operador (* o /)
; Muestra resultado en decimal
; ════════════════════════════════════════════════════════════
.paso5:
    call printSep
    mov  ah, 09h
    mov  dx, msgP5
    int  21h

    ; Leer operando A
    mov  ah, 09h
    mov  dx, msgOpA
    int  21h
    mov  ah, 01h
    int  21h            ; AL = caracter ASCII '0'-'9'
    sub  al, 30h        ; convertir ASCII -> binario
    mov  bl, al         ; BL = operando A

    ; Leer operando B
    mov  ah, 09h
    mov  dx, msgOpB
    int  21h
    mov  ah, 01h
    int  21h
    sub  al, 30h
    mov  cl, al         ; CL = operando B

    ; Leer operador
    mov  ah, 09h
    mov  dx, msgOper
    int  21h
    mov  ah, 01h
    int  21h            ; AL = '*' (2Ah) o '/' (2Fh)
    mov  bh, al         ; BH = operador

    ; Encabezado resultado
    mov  ah, 09h
    mov  dx, msgRes
    int  21h

    ; Decidir operacion
    cmp  bh, 2Ah        ; '*' = 2Ah
    je   .opMul
    cmp  bh, 2Fh        ; '/' = 2Fh
    je   .opDiv
    mov  ah, 09h
    mov  dx, msgOpInv
    int  21h
    jmp  .fin

.opMul:
    ; MUL: AX = AL * CL  (sin signo, resultado en AX)
    mov  al, bl         ; AL = operando A
    xor  ah, ah         ; AH = 0 (extender a 16 bits)
    mul  cl             ; AX = AL * CL  (maximo 9*9=81)
    call imprimirAX
    jmp  .fin

.opDiv:
    ; Verificar division por cero
    cmp  cl, 0
    je   .divCero

    ; DIV: AL = AX / CL (cociente), AH = resto
    xor  ah, ah         ; AH = 0
    mov  al, bl         ; AL = operando A
    div  cl             ; AL = cociente, AH = resto
    push ax             ; guardar resto en AH
    xor  ah, ah         ; limpiar AH para imprimirAX
    call imprimirAX     ; imprimir cociente
    pop  ax
    ; (el resto queda en AH; podria imprimirse aqui si se desea)
    jmp  .fin

.divCero:
    mov  ah, 09h
    mov  dx, msgDivCero
    int  21h

.fin:
    mov  ah, 09h
    mov  dx, crlf
    int  21h
    call printSep

    ; Terminar programa DOS
    mov  ah, 4Ch
    xor  al, al
    int  21h

; ────────────────────────────────────────────────────────────
; SUBRUTINA imprimirAX
; Convierte AX (valor binario 0-99) a decimal ASCII y lo imprime
; Algoritmo: division sucesiva por 10, apilar digitos, sacar en orden
; ────────────────────────────────────────────────────────────
imprimirAX:
    push bx
    push cx
    push dx
    mov  bx, 10         ; divisor = 10
    xor  cx, cx         ; contador de digitos
.divLoop:
    xor  dx, dx         ; extender AX a DX:AX (DX=0)
    div  bx             ; AX = cociente, DX = digito (resto)
    push dx             ; apilar digito (orden inverso)
    inc  cx             ; contar digito
    test ax, ax         ; cociente = 0?
    jnz  .divLoop       ; si no, seguir dividiendo
.printLoop:
    pop  dx             ; sacar digito del tope
    add  dl, 30h        ; binario -> ASCII
    mov  ah, 02h
    int  21h            ; imprimir caracter
    loop .printLoop
    pop  dx
    pop  cx
    pop  bx
    ret

; ────────────────────────────────────────────────────────────
; SUBRUTINA printSep
; Imprime una linea separadora
; ────────────────────────────────────────────────────────────
printSep:
    push ax
    push dx
    mov  ah, 09h
    mov  dx, msgSep
    int  21h
    pop  dx
    pop  ax
    ret
