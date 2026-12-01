; ================================================================
; PROYECTO UNIDAD 2 - LENGUAJES DE INTERFAZ
; Sistema de ventas e inventario "Perfumes de Disenador"
; MASM x86 de 32 bits + Irvine32
;
; NOTA: El proyecto usa un archivo binario de longitud fija. El
; inventario guarda: cantidad, codigos[10][8], nombres[10][26],
; precios[10] (centavos DWORD) y existencias[10] (DWORD).
; ================================================================

.386
.model flat, stdcall
.stack 4096

INCLUDE Irvine32.inc

MAX_PRODUCTOS EQU 10
COD_LEN       EQU 8
NOMBRE_LEN    EQU 26
ARCH_SIZE     EQU 424       ; 4 + 80 + 260 + 40 + 40
INVALID_HANDLE_VALUE EQU -1

.data
; Catálogo en memoria
codigos       BYTE MAX_PRODUCTOS*COD_LEN DUP(0)
nombres       BYTE MAX_PRODUCTOS*NOMBRE_LEN DUP(0)
precios       DWORD MAX_PRODUCTOS DUP(0) ; centavos enteros
existencias   DWORD MAX_PRODUCTOS DUP(0)
numProductos  DWORD 0
ingresos      DWORD 0
cambios       DWORD 0

; Captura y conversiones
entrada       BYTE 128 DUP(0)
codigoTmp     BYTE COD_LEN DUP(0)
nombreTmp     BYTE NOMBRE_LEN DUP(0)
archivo       BYTE "inventario_perfumes.dat",0
mensaje       BYTE 128 DUP(0)
numeroTexto   BYTE 16 DUP(0)
precioTexto   BYTE 32 DUP(0)
centavosTmp   DWORD 0
unidadesTmp   DWORD 0
indiceTmp     DWORD 0
importeTmp    DWORD 0

; Buffer temporal para guardar/cargar sin reemplazar el catálogo
bufferArchivo BYTE ARCH_SIZE DUP(0)

; Mensajes
saludo        BYTE 13,10,"===== PERFUMES DE DISENADOR | VENTAS E INVENTARIO =====",13,10,0
menuTexto     BYTE 13,10,"1. Registrar producto",13,10,
                   "2. Mostrar inventario",13,10,
                   "3. Buscar por codigo",13,10,
                   "4. Recibir mercancia",13,10,
                   "5. Vender",13,10,
                   "6. Resumen",13,10,
                   "7. Guardar inventario",13,10,
                   "8. Cargar inventario",13,10,
                   "9. Salir",13,10,
                   "Seleccione una opcion: ",0
msgCodigo     BYTE "Codigo (ABC-123): ",0
msgNombre     BYTE "Nombre (1 a 25 caracteres): ",0
msgPrecio     BYTE "Precio MXN (ej. 185.50): ",0
msgExist      BYTE "Existencia inicial (0 a 100): ",0
msgCantidad   BYTE "Cantidad entera mayor que cero: ",0
msgBuscar     BYTE "Codigo a buscar: ",0
msgNoExiste   BYTE "No se encontro el producto.",13,10,0
msgDuplicado  BYTE "Ese codigo ya esta registrado.",13,10,0
msgCapacidad  BYTE "El inventario ya tiene 10 productos.",13,10,0
msgCodigoMal BYTE "Codigo invalido. Use tres letras, guion y tres digitos.",13,10,0
msgPrecioMal BYTE "Precio invalido. Rango 0.01 a 9999.99 MXN.",13,10,0
msgCantidadMal BYTE "Cantidad invalida o fuera del rango permitido.",13,10,0
msgNombreMal BYTE "El nombre no puede estar vacio ni superar 25 caracteres.",13,10,0
msgStockMal  BYTE "No hay existencias suficientes o se supera el limite de 100.",13,10,0
msgGuardado  BYTE "Inventario guardado correctamente.",13,10,0
msgCargado   BYTE "Inventario recuperado correctamente.",13,10,0
msgArchivoMal BYTE "No se pudo cargar: archivo ausente, incompleto o invalido.",13,10,0
msgCambios   BYTE "Hay cambios sin guardar. Guardar antes de salir? (S/N): ",0
msgRegla     BYTE "ALERTA: existencia minima (5 unidades o menos).",13,10,0
msgVacio     BYTE "No hay productos registrados.",13,10,0
msgTotalUnid BYTE "Unidades disponibles: ",0
msgValorInv  BYTE "Valor del inventario: $",0
msgIngresos  BYTE "Ingresos de la sesion: $",0
msgImporte   BYTE "Importe de la venta: $",0
msgMXN       BYTE " MXN",13,10,0
msgOK        BYTE "Operacion realizada correctamente.",13,10,0
msgAdios     BYTE "Hasta luego.",13,10,0
msgOpcion    BYTE "Opcion no valida.",13,10,0
msgSeparador BYTE " | ",0
msgGuion     BYTE "-",0
msgPunto     BYTE ".",0
msgCero      BYTE "0",0
msgDosPuntos BYTE ": ",0

; Macro: imprime el separador de columnas. No contiene etiquetas internas.
WRITE_SEPARATOR MACRO
    mov edx, OFFSET msgSeparador
    call WriteString
ENDM

.code


; ----------------------------------------------------------------
; ReadLine: captura texto con ReadString.
; Entrada: ninguna. Salida: entrada contiene la cadena y EAX su longitud.
; Registros modificados: EAX, EDX, ECX.
; ----------------------------------------------------------------
ReadLine PROC
    mov edx, OFFSET entrada
    mov ecx, SIZEOF entrada-1
    call ReadString
    ret
ReadLine ENDP

; ----------------------------------------------------------------
; PrintUInt: convierte EAX a decimal y lo muestra con WriteString.
; Entrada: EAX = entero sin signo. Salida: texto mostrado.
; Registros modificados: EAX, EBX, ECX, EDX, EDI.
; ----------------------------------------------------------------
PrintUInt PROC USES ebx ecx edx edi
    mov edi, OFFSET numeroTexto
    add edi, 15
    mov BYTE PTR [edi], 0
    mov ebx, 10
    cmp eax, 0
    jne pu_loop
    dec edi
    mov BYTE PTR [edi], '0'
    jmp pu_show
pu_loop:
    xor edx, edx
    div ebx
    add dl, '0'
    dec edi
    mov [edi], dl
    test eax, eax
    jnz pu_loop
pu_show:
    mov edx, edi
    call WriteString
    ret
PrintUInt ENDP

; ----------------------------------------------------------------
; PrintMoney: muestra EAX centavos como pesos con dos decimales y MXN.
; Entrada: EAX = centavos. Salida: importe mostrado.
; Registros modificados: EAX, EDX, EBX.
; ----------------------------------------------------------------
PrintMoney PROC USES ebx edx
    xor edx, edx
    mov ebx, 100
    div ebx                 ; EAX pesos, EDX centavos
    push edx
    call PrintUInt
    mov edx, OFFSET msgPunto
    call WriteString
    pop eax                 ; centavos
    cmp eax, 10
    jae pm_two
    push eax
    mov edx, OFFSET msgCero
    call WriteString
    pop eax
pm_two:
    call PrintUInt
    mov edx, OFFSET msgMXN
    call WriteString
    ret
PrintMoney ENDP

; ----------------------------------------------------------------
; ParseUInt: convierte entrada a entero decimal sin signo.
; Entrada: entrada. Salida: EAX valor; CF=1 si hay caracteres invalidos.
; Registros modificados: EAX, EBX, ECX, EDX, ESI.
; ----------------------------------------------------------------
ParseUInt PROC USES ebx ecx edx esi
    mov esi, OFFSET entrada
    xor eax, eax
    xor ecx, ecx
pu_parse_loop:
    mov bl, [esi]
    cmp bl, 0
    je pu_parse_end
    cmp bl, '0'
    jb pu_parse_bad
    cmp bl, '9'
    ja pu_parse_bad
    imul eax, 10
    jo pu_parse_bad
    movzx edx, bl
    sub edx, '0'
    add eax, edx
    jc pu_parse_bad
    cmp eax, 1000000
    ja pu_parse_bad
    inc esi
    inc ecx
    jmp pu_parse_loop
pu_parse_end:
    cmp ecx, 0
    je pu_parse_bad
    clc
    ret
pu_parse_bad:
    stc
    ret
ParseUInt ENDP

; ----------------------------------------------------------------
; ParsePrice: convierte pesos con 0, 1 o 2 decimales a centavos.
; Entrada: entrada. Salida: EAX centavos; CF=1 si formato/rango invalido.
; Registros modificados: EAX, EBX, ECX, EDX, ESI, EDI.
; ----------------------------------------------------------------
ParsePrice PROC USES ebx ecx edx esi edi ebp
    mov esi, OFFSET entrada
    xor eax, eax            ; pesos
    xor ebx, ebx            ; centavos
    xor ecx, ecx            ; digitos decimales
    xor edi, edi            ; punto visto
    xor ebp, ebp            ; digitos enteros
pp_loop:
    mov dl, [esi]
    cmp dl, 0
    je pp_end
    cmp dl, '.'
    je pp_dot
    cmp dl, '0'
    jb pp_bad
    cmp dl, '9'
    ja pp_bad
    movzx edx, dl
    sub edx, '0'
    cmp edi, 0
    jne pp_decimal
    inc ebp
    imul eax, 10
    jo pp_bad
    add eax, edx
    jc pp_bad
    jmp pp_next
pp_decimal:
    inc ecx
    cmp ecx, 2
    ja pp_bad
    imul ebx, 10
    add ebx, edx
pp_next:
    inc esi
    jmp pp_loop
pp_dot:
    cmp edi, 1
    je pp_bad
    mov edi, 1
    inc esi
    jmp pp_loop
pp_end:
    cmp ebp, 0
    je pp_bad
    cmp edi, 1
    jne pp_integer_ok
    cmp ecx, 0
    je pp_bad
pp_integer_ok:
    cmp eax, 9999
    ja pp_bad
    cmp ecx, 1
    jne pp_pad_check
    imul ebx, 10
pp_pad_check:
    imul eax, 100
    add eax, ebx
    cmp eax, 1
    jb pp_bad
    cmp eax, 999999
    ja pp_bad
    clc
    ret
pp_bad:
    stc
    ret
ParsePrice ENDP

; ----------------------------------------------------------------
; ValidateCode: verifica ABC-123, exactamente siete caracteres.
; Entrada: EDX apunta a cadena. Salida: CF=0 valido, CF=1 invalido.
; Registros modificados: EAX, ECX, ESI.
; ----------------------------------------------------------------
ValidateCode PROC USES eax ecx esi
    mov esi, edx
    mov ecx, 3
vc_letters:
    mov al, [esi]
    cmp al, 'A'
    jb vc_bad
    cmp al, 'Z'
    ja vc_bad
    inc esi
    loop vc_letters
    cmp BYTE PTR [esi], '-'
    jne vc_bad
    inc esi
    mov ecx, 3
vc_digits:
    mov al, [esi]
    cmp al, '0'
    jb vc_bad
    cmp al, '9'
    ja vc_bad
    inc esi
    loop vc_digits
    cmp BYTE PTR [esi], 0
    jne vc_bad
    clc
    ret
vc_bad:
    stc
    ret
ValidateCode ENDP

; ----------------------------------------------------------------
; FindCode: busca el código recibido en el catálogo.
; Entrada: EDX = puntero al código. Salida: EAX índice o -1.
; Registros modificados: EAX, EBX, ECX, ESI, EDI.
; Usa ESI para recorrer los códigos.
; ----------------------------------------------------------------
FindCode PROC USES ebx ecx esi edi
    mov edi, edx
    xor ebx, ebx
    mov esi, OFFSET codigos
fc_loop:
    cmp ebx, numProductos
    jae fc_not_found
    push esi
    push edi
    mov ecx, 8
    repe cmpsb
    pop edi
    pop esi
    je fc_found
    add esi, COD_LEN
    inc ebx
    jmp fc_loop
fc_found:
    mov eax, ebx
    ret
fc_not_found:
    mov eax, -1
    ret
FindCode ENDP

; ----------------------------------------------------------------
; ReadCode: captura y valida el código en entrada.
; Entrada: ninguna. Salida: entrada válida o CF=1.
; ----------------------------------------------------------------
ReadCode PROC
    call ReadLine
    mov edx, OFFSET entrada
    call ValidateCode
    ret
ReadCode ENDP

; ----------------------------------------------------------------
; PromptFindProduct: solicita un codigo, lo valida y busca el catalogo.
; Entrada: catalogo global. Salida: EAX = indice o -1.
;           CF=1 si el formato del codigo es invalido.
; Registros conservados: EDX mediante USES; EAX/CF entregan el resultado.
; ----------------------------------------------------------------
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

; ----------------------------------------------------------------
; RegisterProduct: alta con validación de código, nombre, precio y stock.
; Entrada: catálogo global. Salida: producto agregado o rechazo sin cambios.
; Registros modificados: varios; cada llamada interna documentada.
; ----------------------------------------------------------------
RegisterProduct PROC USES eax ebx ecx edx esi edi
    mov eax, numProductos
    cmp eax, MAX_PRODUCTOS
    jb rp_code
    mov edx, OFFSET msgCapacidad
    call WriteString
    ret
rp_code:
    mov edx, OFFSET msgCodigo
    call WriteString
    call ReadCode
    jnc rp_code_valid
    mov edx, OFFSET msgCodigoMal
    call WriteString
    ret
rp_code_valid:
    ; Conservar el codigo porque las siguientes capturas reutilizan entrada.
    mov esi, OFFSET entrada
    mov edi, OFFSET codigoTmp
    mov ecx, COD_LEN
    rep movsb
    mov edx, OFFSET codigoTmp
    call FindCode
    cmp eax, -1
    je rp_name
    mov edx, OFFSET msgDuplicado
    call WriteString
    ret
rp_name:
    mov edx, OFFSET msgNombre
    call WriteString
    call ReadLine
    cmp eax, 1
    jb rp_bad_name
    cmp eax, 25
    ja rp_bad_name
    ; Conservar nombre para copiarlo al catálogo después de validar todo.
    mov esi, OFFSET entrada
    mov edi, OFFSET nombreTmp
    mov ecx, NOMBRE_LEN
    rep movsb
    mov edx, OFFSET msgPrecio
    call WriteString
    call ReadLine
    call ParsePrice
    jc rp_bad_price
    mov centavosTmp, eax
    mov edx, OFFSET msgExist
    call WriteString
    call ReadLine
    call ParseUInt
    jc rp_bad_qty
    cmp eax, 100
    ja rp_bad_qty
    mov indiceTmp, eax

    ; Confirmados todos los datos: ahora se modifica el catálogo.
    mov eax, numProductos
    mov ebx, COD_LEN
    mul ebx
    mov edi, OFFSET codigos
    add edi, eax
    mov esi, OFFSET codigoTmp
    mov ecx, COD_LEN
    rep movsb

    ; Copiar el nombre previamente validado.
    mov eax, numProductos
    mov ebx, NOMBRE_LEN
    mul ebx
    mov edi, OFFSET nombres
    add edi, eax
    mov esi, OFFSET nombreTmp
    mov ecx, NOMBRE_LEN
    rep movsb

    mov eax, numProductos
    mov ebx, 4
    mul ebx
    mov ebx, centavosTmp
    mov precios[eax], ebx
    mov ebx, indiceTmp
    mov existencias[eax], ebx
    inc numProductos
    mov cambios, 1
    mov edx, OFFSET msgOK
    call WriteString
    ret
rp_bad_name:
    mov edx, OFFSET msgNombreMal
    call WriteString
    ret
rp_bad_price:
    mov edx, OFFSET msgPrecioMal
    call WriteString
    ret
rp_bad_qty:
    mov edx, OFFSET msgCantidadMal
    call WriteString
    ret
RegisterProduct ENDP

; ----------------------------------------------------------------
; ShowInventory: muestra catálogo, precios y existencias; alerta <=5.
; Entrada: catálogo global. Salida: listado en consola.
; Registros modificados: EAX, EDX, ESI.
; ----------------------------------------------------------------
ShowInventory PROC USES eax edx esi
    cmp numProductos, 0
    jne si_start
    mov edx, OFFSET msgVacio
    call WriteString
    ret
si_start:
    xor esi, esi
si_loop:
    cmp esi, numProductos
    jae si_done
    mov eax, esi
    imul eax, COD_LEN
    mov edx, OFFSET codigos
    add edx, eax
    call WriteString
    WRITE_SEPARATOR
    mov eax, esi
    imul eax, NOMBRE_LEN
    mov edx, OFFSET nombres
    add edx, eax
    call WriteString
    WRITE_SEPARATOR
    mov eax, esi
    shl eax, 2
    mov eax, precios[eax]
    call PrintMoney
    WRITE_SEPARATOR
    mov eax, esi
    shl eax, 2
    mov eax, existencias[eax]
    call PrintUInt
    call Crlf
    mov eax, esi
    shl eax, 2
    cmp existencias[eax], 5
    ja si_next
    mov edx, OFFSET msgRegla
    call WriteString
si_next:
    inc esi
    jmp si_loop
si_done:
    ret
ShowInventory ENDP

; ----------------------------------------------------------------
; SearchProduct: solicita código y muestra el producto encontrado.
; Entrada: catálogo global. Salida: producto o mensaje de no encontrado.
; Registros modificados: EAX, EDX.
; ----------------------------------------------------------------
SearchProduct PROC USES eax edx esi
    call PromptFindProduct
    jc sp_invalid
    cmp eax, -1
    je sp_missing
    mov esi, eax
    call ShowOne
    ret
sp_invalid:
    mov edx, OFFSET msgCodigoMal
    call WriteString
    ret
sp_missing:
    mov edx, OFFSET msgNoExiste
    call WriteString
    ret
SearchProduct ENDP

; ----------------------------------------------------------------
; ShowOne: muestra el producto cuyo índice está en ESI.
; Entrada: ESI índice. Salida: datos en consola.
; Registros modificados: EAX, EDX.
; ----------------------------------------------------------------
ShowOne PROC USES eax edx
    mov eax, esi
    imul eax, COD_LEN
    mov edx, OFFSET codigos
    add edx, eax
    call WriteString
    WRITE_SEPARATOR
    mov eax, esi
    imul eax, NOMBRE_LEN
    mov edx, OFFSET nombres
    add edx, eax
    call WriteString
    WRITE_SEPARATOR
    mov eax, esi
    shl eax, 2
    mov eax, precios[eax]
    call PrintMoney
    WRITE_SEPARATOR
    mov eax, esi
    shl eax, 2
    mov eax, existencias[eax]
    call PrintUInt
    call Crlf
    ret
ShowOne ENDP

; ----------------------------------------------------------------
; ReceiveGoods: suma unidades sin superar 100.
; Entrada: catálogo global. Salida: existencia actualizada o sin cambios.
; Registros modificados: EAX, EDX, ESI.
; ----------------------------------------------------------------
ReceiveGoods PROC USES eax ebx edx esi
    call PromptFindProduct
    jc rg_invalid
    cmp eax, -1
    je rg_missing
    mov esi, eax
    mov edx, OFFSET msgCantidad
    call WriteString
    call ReadLine
    call ParseUInt
    jc rg_bad
    cmp eax, 0
    je rg_bad
    mov ebx, esi
    shl ebx, 2
    mov edx, existencias[ebx]
    add edx, eax
    jc rg_bad
    cmp edx, 100
    ja rg_bad
    mov existencias[ebx], edx
    mov cambios, 1
    mov edx, OFFSET msgOK
    call WriteString
    ret
rg_invalid:
    mov edx, OFFSET msgCodigoMal
    call WriteString
    ret
rg_bad:
    mov edx, OFFSET msgCantidadMal
    call WriteString
    ret
rg_missing:
    mov edx, OFFSET msgNoExiste
    call WriteString
    ret
ReceiveGoods ENDP

; ----------------------------------------------------------------
; SellProduct: valida existencia, calcula importe y actualiza ingresos.
; Entrada: catálogo global. Salida: venta aceptada o datos intactos.
; Registros modificados: EAX, EBX, EDX, ESI.
; ----------------------------------------------------------------
SellProduct PROC USES eax ebx edx esi
    call PromptFindProduct
    jc sl_invalid
    cmp eax, -1
    je sl_missing
    mov esi, eax
    mov edx, OFFSET msgCantidad
    call WriteString
    call ReadLine
    call ParseUInt
    jc sl_bad
    cmp eax, 0
    je sl_bad
    mov unidadesTmp, eax
    mov ebx, esi
    shl ebx, 2
    mov edx, existencias[ebx]
    cmp eax, edx
    ja sl_stock
    mov eax, esi
    shl eax, 2
    mov eax, precios[eax]
    mul unidadesTmp
    test edx, edx
    jnz sl_bad
    mov importeTmp, eax
    add eax, ingresos
    jc sl_bad
    mov ingresos, eax
    mov eax, esi
    shl eax, 2
    mov edx, existencias[eax]
    sub edx, unidadesTmp
    mov existencias[eax], edx
    mov cambios, 1
    mov edx, OFFSET msgImporte
    call WriteString
    mov eax, importeTmp
    call PrintMoney
    mov edx, OFFSET msgOK
    call WriteString
    ret
sl_invalid:
    mov edx, OFFSET msgCodigoMal
    call WriteString
    ret
sl_bad:
    mov edx, OFFSET msgCantidadMal
    call WriteString
    ret
sl_stock:
    mov edx, OFFSET msgStockMal
    call WriteString
    ret
sl_missing:
    mov edx, OFFSET msgNoExiste
    call WriteString
    ret
SellProduct ENDP

; ----------------------------------------------------------------
; ShowSummary: calcula unidades y valor del inventario e ingresos sesión.
; Entrada: catálogo global. Salida: resumen.
; Registros modificados: EAX, EBX, EDX, ESI.
; ----------------------------------------------------------------
ShowSummary PROC USES eax ebx edx esi edi
    xor esi, esi
    xor ebx, ebx            ; unidades
    xor edi, edi            ; valor inventario
ss_loop:
    cmp esi, numProductos
    jae ss_show
    mov eax, esi
    shl eax, 2
    mov edx, existencias[eax]
    add ebx, edx
    mov eax, precios[eax]
    mul edx
    test edx, edx
    jnz ss_overflow
    add edi, eax
    jc ss_overflow
    inc esi
    jmp ss_loop
ss_show:
    mov edx, OFFSET msgTotalUnid
    call WriteString
    mov eax, ebx
    call PrintUInt
    call Crlf
    mov edx, OFFSET msgValorInv
    call WriteString
    mov eax, edi
    call PrintMoney
    mov edx, OFFSET msgIngresos
    call WriteString
    mov eax, ingresos
    call PrintMoney
    ret
ss_overflow:
    mov edx, OFFSET msgCantidadMal
    call WriteString
    ret
ShowSummary ENDP

; ----------------------------------------------------------------
; SaveInventory: serializa el catálogo y escribe todos los bytes.
; Entrada: catálogo global. Salida: archivo actualizado.
; Registros modificados: EAX, EDX, ECX, ESI, EDI.
; ----------------------------------------------------------------
SaveInventory PROC USES eax ebx ecx edx esi edi
    mov eax, numProductos
    mov DWORD PTR bufferArchivo, eax
    mov esi, OFFSET codigos
    mov edi, OFFSET bufferArchivo+4
    mov ecx, MAX_PRODUCTOS*COD_LEN
    rep movsb
    mov esi, OFFSET nombres
    mov ecx, MAX_PRODUCTOS*NOMBRE_LEN
    rep movsb
    mov esi, OFFSET precios
    mov ecx, MAX_PRODUCTOS*4
    rep movsb
    mov esi, OFFSET existencias
    mov ecx, MAX_PRODUCTOS*4
    rep movsb
    mov edx, OFFSET archivo
    call CreateOutputFile
    cmp eax, INVALID_HANDLE_VALUE
    je sv_error
    mov ebx, eax
    mov edx, OFFSET bufferArchivo
    mov ecx, ARCH_SIZE
    mov eax, ebx
    call WriteToFile
    push eax
    mov eax, ebx
    call CloseFile
    pop eax
    cmp eax, ARCH_SIZE
    jne sv_error
    mov cambios, 0
    mov edx, OFFSET msgGuardado
    call WriteString
    ret
sv_error:
    mov edx, OFFSET msgArchivoMal
    call WriteString
    ret
SaveInventory ENDP

; ----------------------------------------------------------------
; LoadInventory: lee en buffer temporal, valida antes de copiar.
; Entrada: archivo binario. Salida: catálogo reemplazado solo si es válido.
; Registros modificados: EAX, EBX, ECX, EDX, ESI, EDI.
; ----------------------------------------------------------------
LoadInventory PROC USES eax ebx ecx edx esi edi
    mov edx, OFFSET archivo
    call OpenInputFile
    cmp eax, INVALID_HANDLE_VALUE
    je ld_error
    mov ebx, eax
    mov edx, OFFSET bufferArchivo
    mov ecx, ARCH_SIZE
    mov eax, ebx
    call ReadFromFile
    push eax
    mov eax, ebx
    call CloseFile
    pop eax
    cmp eax, ARCH_SIZE
    jne ld_error
    mov eax, DWORD PTR bufferArchivo
    cmp eax, MAX_PRODUCTOS
    ja ld_error
    ; Validar códigos y nombres activos dentro del buffer temporal.
    mov ecx, DWORD PTR bufferArchivo
    mov esi, OFFSET bufferArchivo+4
ld_code_validate:
    cmp ecx, 0
    je ld_names_start
    mov edx, esi
    call ValidateCode
    jc ld_error
    add esi, COD_LEN
    dec ecx
    jmp ld_code_validate
ld_names_start:
    mov ecx, DWORD PTR bufferArchivo
    mov esi, OFFSET bufferArchivo+4+MAX_PRODUCTOS*COD_LEN
ld_name_validate:
    cmp ecx, 0
    je ld_price_start
    cmp BYTE PTR [esi], 0
    je ld_error
    push ecx
    mov ecx, NOMBRE_LEN
    xor eax, eax
ld_name_scan:
    cmp BYTE PTR [esi+eax], 0
    je ld_name_ok
    inc eax
    loop ld_name_scan
    pop ecx
    jmp ld_error
ld_name_ok:
    pop ecx
    add esi, NOMBRE_LEN
    dec ecx
    jmp ld_name_validate
ld_price_start:
    ; Validar campos numéricos del buffer antes de reemplazar el catálogo.
    mov ecx, DWORD PTR bufferArchivo
    mov esi, OFFSET bufferArchivo+4+MAX_PRODUCTOS*COD_LEN+MAX_PRODUCTOS*NOMBRE_LEN
    xor edi, edi
ld_validate:
    cmp edi, DWORD PTR bufferArchivo
    jae ld_copy
    mov eax, [esi]
    cmp eax, 1
    jb ld_error
    cmp eax, 999999
    ja ld_error
    add esi, 4
    inc edi
    loop ld_validate
    ; Validar que las existencias de los productos activos no excedan 100.
    mov ecx, DWORD PTR bufferArchivo
    mov esi, OFFSET bufferArchivo+4+MAX_PRODUCTOS*COD_LEN+MAX_PRODUCTOS*NOMBRE_LEN+MAX_PRODUCTOS*4
ld_stock_validate:
    cmp ecx, 0
    je ld_copy
    mov eax, [esi]
    cmp eax, 100
    ja ld_error
    add esi, 4
    dec ecx
    jmp ld_stock_validate
ld_copy:
    mov eax, DWORD PTR bufferArchivo
    mov numProductos, eax
    mov esi, OFFSET bufferArchivo+4
    mov edi, OFFSET codigos
    mov ecx, MAX_PRODUCTOS*COD_LEN
    rep movsb
    mov esi, OFFSET bufferArchivo+4+MAX_PRODUCTOS*COD_LEN
    mov edi, OFFSET nombres
    mov ecx, MAX_PRODUCTOS*NOMBRE_LEN
    rep movsb
    mov esi, OFFSET bufferArchivo+4+MAX_PRODUCTOS*COD_LEN+MAX_PRODUCTOS*NOMBRE_LEN
    mov edi, OFFSET precios
    mov ecx, MAX_PRODUCTOS*4
    rep movsb
    mov esi, OFFSET bufferArchivo+4+MAX_PRODUCTOS*COD_LEN+MAX_PRODUCTOS*NOMBRE_LEN+MAX_PRODUCTOS*4
    mov edi, OFFSET existencias
    mov ecx, MAX_PRODUCTOS*4
    rep movsb
    mov cambios, 0
    mov edx, OFFSET msgCargado
    call WriteString
    ret
ld_error:
    mov edx, OFFSET msgArchivoMal
    call WriteString
    ret
LoadInventory ENDP

; ----------------------------------------------------------------
; Main: menú repetitivo. Comprueba cambios no guardados al salir.
; ----------------------------------------------------------------
main PROC
    mov edx, OFFSET saludo
    call WriteString
menu_loop:
    mov edx, OFFSET menuTexto
    call WriteString
    call ReadLine
    call ParseUInt
    jc menu_bad
    cmp eax, 1
    je menu_register
    cmp eax, 2
    je menu_show
    cmp eax, 3
    je menu_search
    cmp eax, 4
    je menu_receive
    cmp eax, 5
    je menu_sell
    cmp eax, 6
    je menu_summary
    cmp eax, 7
    je menu_save
    cmp eax, 8
    je menu_load
    cmp eax, 9
    je menu_exit
menu_bad:
    mov edx, OFFSET msgOpcion
    call WriteString
    jmp menu_loop
menu_register:
    call RegisterProduct
    jmp menu_loop
menu_show:
    call ShowInventory
    jmp menu_loop
menu_search:
    call SearchProduct
    jmp menu_loop
menu_receive:
    call ReceiveGoods
    jmp menu_loop
menu_sell:
    call SellProduct
    jmp menu_loop
menu_summary:
    call ShowSummary
    jmp menu_loop
menu_save:
    call SaveInventory
    jmp menu_loop
menu_load:
    call LoadInventory
    jmp menu_loop
menu_exit:
    cmp cambios, 0
    je menu_done
    mov edx, OFFSET msgCambios
    call WriteString
    call ReadLine
    cmp BYTE PTR entrada, 'S'
    je menu_save_exit
    cmp BYTE PTR entrada, 's'
    je menu_save_exit
    jmp menu_done
menu_save_exit:
    call SaveInventory
menu_done:
    mov edx, OFFSET msgAdios
    call WriteString
    exit
main ENDP

END main
