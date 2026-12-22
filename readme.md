# smips-tools

Pequeñas utilidades relacionadas con el proyecto de arquitectura de
computadoras. Por ahora solo cuenta con:

* Un simulador (funcional aunque preferiría testearlo un poco más)
* Un ensamblador MUY Básico capaz de ensamblar solo cosas sencillitas

Aunque no tengo mucho pronosticado estaría interesante añadir:

* Permitir hacer un "depurador" en el simulador, id est: que permita correr paso
a paso las instrucciones, y modificar registros/memoria a voluntad del usuario,
quizá añadir soporte para puntos de ruptura y demás cositas chulas.
* Añadirle algunas syscalls adicionales, como leer del teclado, escribir
en un socket o, incluso, permitirle leer y escribir ficheros.
* Un compilador de B o de C (C89)

El simulador diría que está actualmente en un 80%, le falta correr muchos
casos de prueba y comparar los resultados con los de Mars, al igual que en
el proyecto de AC. Y el ensamblador falta añadir soporte para pseudoinstrucciones,
al menos "li" y "la", algunas directivas como "ascii", "asciiz", y permitir
más de un valor en "word". Hay algunas cosas que, por como esta implementado
todo actualmente requerirán un cambio no tan trivial (o al menos no tan bonito),
por ejemplo, "asciiz" puede que obtenga un argumento "picado a la mitad", si
es que la cadena especificada contiene un caracter de almohadilla.

El analizador sintáctico es un asco, simple y llanamente, rehacerlo de cero
creo que es la única solución.

Bueno, sin punto final.

# Cómo utilizar

```sh
make all

# Para correr una imagen
./smips-sim ARCHIVO.hex

# Para ensamblar y correr un archivo de ensamblador
./smips-asm -o imagen.hex ARCHIVO.asm
./smips-sim ARCHIVO.asm

# Para correr solo 10 instrucciones
./smips-sim -i 10 ARCHIVO.hex

# Para ensamblar y correr un programa dado, con el segmento
# de texto en la dirección 0x1000, el segmento de dato en la
# dirección 0xf000 y con 16 MiB de memoria, ahh y el puntero
# de pila en 0xfffffc y el global en 0xf0000
./smips-asm -o imagen.hex -t 0x1000 -d 0xf000 ARCHIVO.asm
./smips-sim -p 0x1000 -m 0x1000000 -s 0xffffffc -g 0xf0000 imagen.hex
```


Características planeadas (en lo cerca):

* En el ensamblador, soporte para directivas `.byte`, `.half`, y `.space`

* En el simulador, soporte para syscall `1` (Imprimir entero), `4` (Imprimir cadena terminada
en cero), `8` (leer cadena), `32` (hacer sleep), `40` (Poner la semilla para...), `41`
(entero aleatorio).

Características NO planeadas:

* En el ensamblador, soporte para ninguna de las ya implementadas o mencionadas
arriba. Ni ninguna instrucción que esté fuera de S-MIPS (ya todas están implementadas)


Bugs conocidos:

* Si una etiqueta se encuentra en una dirección mayor a 16535 (en bytes)
entonces la pseudoinstrucción `la` genera una instrucción inválida.


> Para una lista con programas de ejemplo, revisar el directorio
`examples` (nota: todavía no lo he añadido :p)

## Repertorio de S-MIPS

S-MIPS es un conjunto de instrucciones (el cual le tuvimos que diseñar un micro
capaz de interpretarlo como proyecto de la asignatura arquitectura de computadoras)
que es muy simple y regular, leer las instrucciones tanto en ensamblador como sus
traducciones al binario es bastante divertido y cómodo, a diferencia de algunos como
X86.

Es más correcto verlo como lo que es, un subconjunto del ISA de MIPS, limitado a las
siguientes instrucciones:

<table>
  <thead>
    <tr>
      <th>Instrucción</th>
      <th>Tipo</th>
      <th>Ensamblador</th>
      <th>Significado</th>
    </tr>
  </thead>
  <tbody>
    <tr>
      <td rowspan=4>Instrucciones aritméticas o lógicas inmediatas</td>
    </tr>
    <tr>
      <td>`addi`</td>
      <td>I</td>
      <td>`addi $rt, $rs, imm`</td>
      <td></td>
    </tr>
    <tr>
      <td>`slti`</td>
      <td>I</td>
      <td>`slti $rt, $rs, imm`</td>
      <td></td>
    </tr>
    <tr>
      <td>`andi`</td>
      <td>I</td>
      <td>`andi $rt, $rs, imm`</td>
      <td></td>
    </tr>
    <tr>
      <td>`ori`</td>
      <td>I</td>
      <td>`andi $rt, $rs, imm`</td>
      <td></td>
    </tr>
    <tr>
      <td>`lui`</td>
      <td>I</td>
      <td>`lui $rt, imm`</td>
      <td></td>
    </tr>
  </tbody>
</table>

TODO: Completar la tabla y añadir una referencia completa de la arquitectura. :p
