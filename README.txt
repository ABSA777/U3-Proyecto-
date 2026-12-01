PROYECTO UNIDAD 3 - PERFUMES DE DISENADOR
MASM x86 de 32 bits / Irvine32

ARCHIVOS
- Perfumes.asm: código fuente.
- PerfumesMASM.sln: solución de Visual Studio.
- PerfumesMASM.vcxproj: proyecto Win32.
- inventario_perfumes.dat: inventario de prueba.
- INFORME.md: reporte de Unidad 3 con evidencia de compilación.
- TABLA_PRUEBAS.csv: pruebas y resultados comprobados.
- Evidencia_compilacion.jpeg: fotografía de compilación.

REQUISITOS
- Visual Studio con Desktop development with C++.
- MASM x86 (ml.exe), Windows SDK y Irvine32.

CONFIGURACIÓN
El proyecto utiliza IRVINE_HOME, carpeta que contiene Irvine32.inc e Irvine32.lib.
Define IRVINE_HOME con la ruta de tu instalación de Irvine32.
Ejemplo PowerShell: $env:IRVINE_HOME = "C:\Irvine"

COMPILAR
1. Abre PerfumesMASM.sln.
2. Selecciona Debug y Win32.
3. Verifica IRVINE_HOME.
4. Compila la solución.
5. Ejecuta en el directorio que contiene inventario_perfumes.dat.
