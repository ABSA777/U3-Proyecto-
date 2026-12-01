# Informe — Unidad 3

**Sistema de ventas e inventario: Perfumes de Diseñador**  
**Plataforma:** MASM x86 de 32 bits + Irvine32

![Compilación en Visual Studio](Evidencia_compilacion.jpeg)

## Versión de la Unidad 3

Se retomó el sistema de ventas e inventario de la Unidad 2. Se conservaron las funciones, validaciones y regla de negocio originales. Se reorganizó el código para reutilizar procedimientos, macros y preservar registros mediante `USES`.

### Tabla de antes y después

| Parte | Problema | Cambio | Beneficio |
|---|---|---|---|
| Búsqueda en consulta, entrada y venta | Captura, validación y búsqueda repetidas | Procedimiento `PromptFindProduct` reutilizado | Reduce duplicación y unifica la búsqueda |
| Separadores de salida | Instrucciones de impresión repetidas | Macro `WRITE_SEPARATOR` | Reduce repetición en el código fuente |
| Preservación de registros | Registros de trabajo podían alterarse | `USES` en procedimientos que deben conservar registros | Protege los registros del llamador |
| Validación de código | Mensajes de error mezclados | Se separaron errores de código y cantidad | Mensajes y flujo más claros |

### Procedimiento reutilizado — `Perfumes.asm`

```asm
PromptFindProduct PROC USES edx
    mov edx, OFFSET msgBuscar
    call WriteString
    call ReadCode
    jc pfp_invalid
    mov edx, OFFSET entrada
    call FindCode
    clc
    ret
pfp_invalid:
    mov eax, -1
    stc
    ret
PromptFindProduct ENDP
```

Usos en `SearchProduct`, `ReceiveGoods` y `SellProduct`: `call PromptFindProduct`. Devuelve el índice en `EAX` o `-1`; `CF` indica código inválido. `EDX` se preserva con `USES`.

### Macro y usos — `Perfumes.asm`

```asm
WRITE_SEPARATOR MACRO
    mov edx, OFFSET msgSeparador
    call WriteString
ENDM
```

Se utiliza en `ShowInventory` y `ShowOne`. No contiene etiquetas internas, por lo que no requiere `LOCAL`. MASM expande sus instrucciones en cada uso.

### Procedimiento con `USES` — `Perfumes.asm`

```asm
ShowInventory PROC USES eax edx esi
    ; recorrido y presentación del inventario
    ...
    ret
ShowInventory ENDP
```

`USES` conserva los registros de trabajo al regresar. Los registros que entregan resultados deben excluirse de `USES`, como `EAX` en `PromptFindProduct`.

### Comparación de líneas de código fuente

Conteo de líneas físicas de `Perfumes.asm`, incluyendo comentarios y líneas en blanco: Unidad 2, **973**; Unidad 3, **989**; diferencia, **+16** líneas. El aumento se debe al procedimiento reutilizado, documentación y separación de validaciones. Se eliminaron repeticiones de captura/búsqueda de código y de impresión de separadores. La macro reduce repetición en el fuente, aunque MASM expande sus instrucciones en cada uso.

### Tabla de pruebas

| Prueba | Entrada | Resultado esperado | Resultado obtenido |
|---|---|---|---|
| Registro válido | FRG-004; Armani Code; 1250.00; 10 | Agrega producto | Correcta, comprobada por el usuario |
| Registro duplicado | DIO-001 | Rechaza; catálogo sin cambios | Correcta, comprobada por el usuario |
| Código inválido | DI-001 | Rechaza formato | Correcta, comprobada por el usuario |
| Búsqueda | CHA-002 | Bleu de Chanel, $185.00, 5 unidades | Correcta, comprobada por el usuario |
| Entrada válida | DIO-001; 5 | Stock 8 a 13 | Correcta, comprobada por el usuario |
| Entrada excedida | DIO-001; 93 | Rechaza; no supera 100 | Correcta, comprobada por el usuario |
| Venta aceptada | DIO-001; 2 | Importe $290; stock 8 a 6 | Correcta, comprobada por el usuario |
| Venta rechazada | DIO-001; 9 | Rechaza; stock e ingresos sin cambios | Correcta, comprobada por el usuario |
| Resumen | Opción 6, inventario inicial | 16 unidades; $2,580.00; ingresos $0.00 | Correcta, comprobada por el usuario |
| Regla adicional | Mostrar inventario | Alerta CHA-002 (5) y YSL-003 (3); no DIO-001 (8) | Correcta, comprobada por el usuario |
| Guardado | Opción 7 | Guarda archivo de inventario | Correcta, comprobada por el usuario |
| Carga | Opción 8 | Recupera datos guardados | Correcta, comprobada por el usuario |
| Archivo ausente/inválido | Cargar sin archivo válido | Informa error y no reemplaza catálogo | Correcta, comprobada por el usuario |
