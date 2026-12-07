# Proyect-with-Ruby

Proyecto de la materia **Teoría de Lenguajes de Programación** (UADY). El lenguaje asignado es Ruby y la aplicación es un **generador de concordancias para código Racket**.

## ¿Qué hace?

El programa lee un archivo con código Racket y busca las funciones definidas con la forma

```racket
(define (nombreFuncion parametro1 parametro2) ...)
```

Después registra **cada aparición** de esos nombres en el código, contando la definición y cada llamada, junto con el número de línea. Los nombres se guardan en un **árbol binario de búsqueda** para mantenerlos en orden alfabético. Al final se muestra cada función con su frecuencia y las líneas donde aparece.

El programa ignora lo siguiente:

- comentarios de línea (`; ...`)
- comentarios de bloque (`#| ... |#`), incluso anidados
- expresiones comentadas (`#;(...)`)
- cadenas de texto (`"..."`)
- caracteres literales (`#\a`)

Las definiciones que no son funciones, como `(define pi 3.1416)`, no se cuentan.

## Estructura del repositorio

```
Proyect-with-Ruby/
├── p2.rb              ← el programa (mismo nombre de siempre)
├── README.md          ← este archivo
├── ejemplos/          ← archivos Racket para probar y para la demo
│   ├── prueba.rkt         casos especiales: comentarios, cadenas, funciones internas
│   ├── basico.rkt         funciones sencillas que se llaman entre sí
│   └── sin_funciones.rkt  no define funciones; el programa debe avisarlo
├── Documentacion/     ← documento de la segunda entrega
│   ├── Documento_segunda_entrega.docx   para editar y subir a la plataforma
│   └── Documento_segunda_entrega.md     el mismo texto, legible en GitHub
└── Instrucciones/     ← PDF de la actividad
```

## Requisitos

- Ruby 2.7 o más reciente. Para comprobarlo, ejecuta `ruby -v`.
- No necesita gemas ni otras dependencias.

## Cómo ejecutarlo

```bash
ruby p2.rb ejemplos/prueba.rkt
```

Si no se indica el archivo, el programa lo pide por teclado:

```bash
ruby p2.rb
Nombre del archivo Racket: ejemplos/prueba.rkt
```

## Ejemplo de salida

```
Concordancia de funciones definidas en: prueba.rkt

Símbolo     Frecuencia  Líneas
--------------------------------------------
Area        2           13, 14
area        1           14
aux         3           24, 25, 26
factorial   3           3, 6, 28
fib         3           8, 10, 10
saluda      1           19
suma-lista  2           23, 29
sumador     2           30, 31

Funciones distintas: 8    Ocurrencias totales: 17
```

Una línea aparece repetida cuando el símbolo se usa más de una vez en ella. Por ejemplo, `fib` se llama dos veces en la línea 10.

## Organización del código (`p2.rb`)

| Parte | Qué hace |
|---|---|
| `Token` | Guarda una pieza del código (paréntesis o símbolo) con su línea. |
| `Lexer` | Recorre el texto carácter por carácter y produce los tokens. También salta los comentarios, las cadenas y los caracteres literales. |
| `Nodo` y `ArbolBusqueda` | Forman el árbol binario de búsqueda. Cada nodo guarda un símbolo y la lista de líneas de sus ocurrencias. |
| `Concordancia` | Hace dos pasadas sobre los tokens. En la primera busca los `(define (nombre ...))` y en la segunda inserta en el árbol cada ocurrencia de esos nombres. |
| `mostrar` y el programa principal | Leen el archivo, avisan de los errores (archivo inexistente o sin permiso) e imprimen la tabla. |
