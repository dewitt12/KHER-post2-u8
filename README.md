# kher-post2-u8

**Arquitectura de Computadores — Unidad 8: Operaciones con Cadenas y Aritmética**  
**Post-Contenido 2 | Ingeniería de Sistemas — UFPS 2026**  
**Estudiante:** Juan David Kher | **Código:** 1152430

---

## Descripción del laboratorio

Este laboratorio implementa en NASM (modo `.com`, DOS real) tres grupos de operaciones aritméticas avanzadas del procesador x86:

| Paso | Instrucción(es) | Operación |
|------|----------------|-----------|
| 1 | `ADD` + `ADC` | Suma de 32 bits con propagación de acarreo |
| 2 | `SUB` + `SBB` | Resta de 32 bits con propagación de préstamo |
| 3 | `ADD` + `DAA` | Suma BCD empaquetada con ajuste decimal |
| 4 | `SUB` + `DAS` | Resta BCD empaquetada con ajuste decimal |
| 5 | `MUL` / `DIV` | Mini calculadora con conversión ASCII ↔ binario |

Todo el código reside en un único archivo (`post2.asm`) que compila a `post2.com` y se ejecuta en DOSBox.

---

## Estructura del repositorio

```
kher-post2-u8/
├── post2.asm        ← código fuente NASM (todos los pasos)
├── README.md        ← este archivo
└── capturas/
    ├── checkpoint1_suma32.png
    ├── checkpoint2_resta32.png
    ├── checkpoint3_bcd_suma.png
    ├── checkpoint4_bcd_resta.png
    └── checkpoint5_calculadora.png
```

---

## Requisitos

- **DOSBox 0.74** o superior  
- **NASM** disponible dentro de DOSBox (o en la ruta montada)  
- Sistema operativo host: Windows, Linux o macOS

---

## Cómo compilar y ejecutar

### 1. Montar la carpeta en DOSBox

Abre DOSBox y escribe:

```
mount c C:\ruta\a\kher-post2-u8
c:
```

*(En Linux/macOS sustituye la ruta por `/home/usuario/kher-post2-u8`)*

### 2. Ensamblar

```
nasm -f bin post2.asm -o post2.com
```

Si no hay errores, aparece el prompt sin mensajes. Si hay errores, NASM los reporta con número de línea.

### 3. Ejecutar

```
post2.com
```

El programa ejecuta los 5 pasos en secuencia. En el Paso 5 (calculadora) el programa solicita entrada interactiva.

---

## Lógica detallada de cada paso

### Paso 1 — Suma de 32 bits con ADC

En modo real de 16 bits, un número de 32 bits se representa como un par `DX:AX` (parte alta : parte baja). La suma se hace en dos instrucciones:

```nasm
add ax, bx      ; sumar partes bajas → puede generar CF=1
adc dx, cx      ; sumar partes altas + CF (acarreo propagado)
```

**Valores de prueba:**
- A = `0x0001FFFF` → `DX=0001h, AX=FFFFh`
- B = `0x00010001` → `CX=0001h, BX=0001h`
- `ADD`: `FFFFh + 0001h = 0000h`, **CF=1**
- `ADC`: `0001h + 0001h + 1 = 0003h`
- Resultado: `DX:AX = 0003:0000` ✓ (196 608 decimal)

**Checkpoint:** pantalla muestra `Suma OK: DX:AX = 0003:0000`

---

### Paso 2 — Resta de 32 bits con SBB

```nasm
sub ax, bx      ; restar partes bajas → puede generar CF=1 (préstamo)
sbb dx, cx      ; restar partes altas − CF (préstamo propagado)
```

**Valores de prueba:**
- A = `0x00030000` → `DX=0003h, AX=0000h`
- B = `0x00010001` → `CX=0001h, BX=0001h`
- `SUB`: `0000h - 0001h = FFFFh`, **CF=1** (préstamo)
- `SBB`: `0003h - 0001h - 1 = 0001h`
- Resultado: `DX:AX = 0001:FFFF` ✓ (131 071 decimal)

**Checkpoint:** pantalla muestra `Resta OK: DX:AX = 0001:FFFF`

---

### Paso 3 — Suma BCD empaquetada con DAA

El BCD empaquetado almacena **dos dígitos decimales por byte** (un nibble por dígito). La suma binaria puede producir resultados inválidos (nibbles > 9); `DAA` los corrige sumando 6 al nibble correspondiente.

```nasm
mov al, 47h     ; BCD "47"
add al, 38h     ; AL = 7Fh → nibble bajo = Fh (> 9, inválido)
daa             ; +6 al nibble bajo: 7Fh + 06h = 85h → BCD "85" ✓
```

| Etapa | AL | Observación |
|-------|----|-------------|
| Después de ADD | `7Fh` | nibble bajo `Fh` > 9, inválido BCD |
| Después de DAA | `85h` | ambos nibbles ≤ 9, BCD válido |

**Checkpoint:** pantalla muestra `BCD suma = 85`

---

### Paso 4 — Resta BCD con DAS

`DAS` aplica la corrección inversa tras `SUB` restando 6 al nibble que excedió el rango BCD.

```nasm
; Caso A: 73 − 28 = 45
mov al, 73h
sub al, 28h     ; AL = 4Bh → nibble bajo = Bh (> 9, inválido)
das             ; −6 al nibble bajo: 4Bh − 06h = 45h ✓

; Caso B: 20 − 01 = 19  (ajuste por préstamo interno)
mov al, 20h
sub al, 01h     ; AL = 1Fh → nibble bajo = Fh (> 9)
das             ; AL = 19h ✓
```

**Checkpoint:** pantalla muestra `DAS OK: 45` y `DAS OK: 19`

---

### Paso 5 — Mini calculadora con MUL y DIV

La calculadora lee dos dígitos ASCII del teclado, los convierte a binario (`SUB al, 30h`), opera y convierte el resultado de vuelta a ASCII mediante divisiones sucesivas.

**Conversión ASCII → binario:**
```nasm
mov ah, 01h
int 21h         ; AL = '7' = 37h
sub al, 30h     ; AL = 07h (binario)
```

**Multiplicación:**
```nasm
mov al, bl      ; AL = operando A (ej. 7)
mul cl          ; AX = AL × CL (ej. 7×8 = 56d = 38h)
```
`MUL` sin signo produce resultado en `AX`; para dígitos 0–9 el máximo es 81, siempre cabe en AL pero se usa AX por consistencia.

**División:**
```nasm
xor ah, ah      ; extender AL a AX sin signo
div cl          ; AL = cociente, AH = resto
```
Se verifica `CL = 0` antes de `DIV` para evitar la excepción de división por cero (interrupción 0).

**Conversión binario → decimal ASCII (subrutina `imprimirAX`):**  
Divide AX entre 10 repetidamente, apilando cada resto (dígito) hasta que el cociente sea 0. Luego desapila e imprime los dígitos en el orden correcto.

```
AX=56 → 56÷10: cociente=5, resto=6 → push 6
        5÷10:  cociente=0, resto=5 → push 5
pop 5 → '5', pop 6 → '6'  →  imprime "56"
```

**Checkpoint:** `7 * 8 → Resultado: 56` | `9 / 3 → Resultado: 3` | `5 / 0 → Division por cero.`

---

## Casos de prueba para los checkpoints

| Checkpoint | Entrada / Operación | Salida esperada |
|-----------|---------------------|----------------|
| 1 | `0x0001FFFF + 0x00010001` | `Suma OK: DX:AX = 0003:0000` |
| 2 | `0x00030000 - 0x00010001` | `Resta OK: DX:AX = 0001:FFFF` |
| 3 | `47h + 38h` (BCD) | `BCD suma = 85` |
| 4a | `73h - 28h` (BCD) | `DAS OK: 45` |
| 4b | `20h - 01h` (BCD) | `DAS OK: 19` |
| 5a | `7 * 8` | `Resultado: 56` |
| 5b | `9 / 3` | `Resultado: 3` |
| 5c | `5 / 0` | `Division por cero.` |

---

## Historial de commits sugerido

```
git init
git add post2.asm
git commit -m "feat: agregar suma y resta 32 bits con ADC/SBB (pasos 1-2)"

git add post2.asm
git commit -m "feat: agregar suma y resta BCD con DAA/DAS (pasos 3-4)"

git add post2.asm README.md
git commit -m "feat: agregar calculadora MUL/DIV y README completo (paso 5)"

git add capturas/
git commit -m "docs: agregar capturas de los 5 checkpoints en DOSBox"
```

---

## Referencias

- Irvine, K. R. (2014). *Assembly language for x86 processors* (7.a ed.). Pearson.  
- Intel Corporation. (2023). *Intel 64 and IA-32 architectures software developer's manual, Vol. 2: Instruction set reference*. Recuperado de https://www.intel.com/content/www/us/en/developer/articles/technical/intel-sdm.html  
- NASM Development Team. (2023). *NASM — The Netwide Assembler 2.16*. Recuperado de https://www.nasm.us/doc/
