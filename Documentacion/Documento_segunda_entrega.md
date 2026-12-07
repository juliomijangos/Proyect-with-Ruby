---
title: "Generador de concordancias en Racket con Ruby: segunda entrega"
---

La aplicación lee un archivo de código Racket y genera la concordancia de sus funciones. Para cada nombre definido con `(define (nombre ...) ...)` muestra, en orden alfabético, cuántas veces aparece y en qué líneas. Está escrita en Ruby y usa un árbol binario de búsqueda.

| Dato | Valor |
| --- | --- |
| Materia | Teoría de Lenguajes de Programación |
| Actividad | Proyecto Lenguaje de Programación, segunda entrega |
| Lenguaje asignado | Ruby |
| Aplicación | Generador de concordancias en códigos Racket |
| Equipo | Por completar: nombres de los integrantes |
| Repositorio | Proyect-with-Ruby (archivo principal `p2.rb`) |

## Implementación del lenguaje Ruby

Ruby se ejecuta con una implementación **híbrida**: primero compila el programa a un código intermedio y después una máquina virtual lo interpreta. Usamos la implementación oficial, llamada CRuby o MRI (Matz's Ruby Interpreter). Desde la versión 1.9 incluye la máquina virtual YARV (Yet Another Ruby VM).

Al ejecutar `ruby p2.rb archivo.rkt` pasa lo siguiente:

1. **Análisis léxico y sintáctico.** El texto de `p2.rb` se convierte en un árbol de sintaxis abstracta (AST). Si hay un error de sintaxis, el programa no llega a ejecutarse.
2. **Compilación a bytecode.** El AST se traduce a instrucciones de la máquina virtual YARV, que funciona con una pila. Este bytecode vive en memoria y no se guarda en un archivo, a diferencia de los `.class` de Java.
3. **Interpretación.** La máquina virtual ejecuta esas instrucciones una por una. Desde Ruby 3.1 existe además YJIT, un compilador *just-in-time* opcional (se activa con `--yjit`). YJIT convierte a código máquina las partes que se ejecutan muchas veces.

Para quien usa el programa, Ruby se comporta como un lenguaje interpretado. No hay un paso de compilación separado ni se genera un ejecutable, y el mismo archivo `.rb` corre en Windows, Linux y macOS.

Otras características de Ruby que influyen en el programa:

- **Tipado dinámico.** Las variables no declaran tipo; el tipo lo tiene cada objeto y se revisa al ejecutar.
- **Todo es un objeto.** Hasta los números y `nil` lo son, así que `linea.to_s` o `nodo.lineas.size` son llamadas a métodos.
- **Recolector de basura.** La memoria de los nodos del árbol y de los tokens se libera sola; no hace falta un `free` como en C.
- **Bloques e iteradores.** Funciones como `each` reciben un bloque de código. Así se recorre el árbol en orden alfabético.

## Ambiente de programación

La aplicación se programó y se probó desde la terminal, con el intérprete oficial de Ruby y sin bibliotecas externas: solo usa la biblioteca estándar.

| Elemento | Qué usamos |
| --- | --- |
| Intérprete | CRuby 3.3.6 (funciona desde Ruby 2.7) |
| Editor | Por completar: el que usó el equipo, por ejemplo Visual Studio Code |
| Sistema operativo | Por completar: Windows, Linux o macOS |
| Control de versiones | Git y GitHub (repositorio Proyect-with-Ruby, una rama por integrante y pull requests) |
| Ejecución | Terminal: `ruby p2.rb archivo.rkt` |
| Pruebas | Archivos `.rkt` de la carpeta `ejemplos/`: funciones normales, recursivas, anidadas y *curried*, más comentarios, cadenas y caracteres que deben ignorarse |

Para comprobar la instalación basta con `ruby -v`. Una revisión rápida de sintaxis, sin ejecutar el programa, se hace con `ruby -c p2.rb`.

## Organización de la aplicación

El programa está orientado a objetos: cada etapa del proceso es una clase con una sola responsabilidad. Todo el código está en el archivo `p2.rb`.

| Componente | Tipo | Responsabilidad |
| --- | --- | --- |
| `Token` | `Struct` | Representa una pieza del código Racket: su tipo, su texto y su línea. |
| `Lexer` | Clase | Recorre el texto carácter por carácter y devuelve la lista de tokens. Lleva la cuenta de las líneas y salta comentarios (`;` y comentarios de bloque anidados), cadenas, caracteres literales (`#\a`) y prefijos de cita. |
| `Nodo` | Clase | Nodo del árbol: guarda un símbolo, la lista de líneas de sus ocurrencias y sus dos hijos. El método `frecuencia` devuelve cuántas líneas tiene la lista. |
| `ArbolBusqueda` | Clase | Árbol binario de búsqueda. `insertar` agrega una ocurrencia y `each` recorre el árbol en inorden, es decir, en orden alfabético. Incluye el módulo `Enumerable`, que le da métodos como `map` y `sum`. |
| `Concordancia` | Clase | Coordina el análisis: quita las expresiones comentadas con `#;`, detecta las funciones definidas y llena el árbol. |
| `mostrar` | Función | Imprime la tabla final con el símbolo, la frecuencia y las líneas, además de los totales. |
| Programa principal | Bloque `if __FILE__ == $PROGRAM_NAME` | Obtiene el nombre del archivo (como argumento o por teclado), lo lee, atiende los errores y llama a las demás partes. |

Una ejecución sigue estos pasos en orden:

1. **Lectura.** El programa principal lee el archivo como texto UTF-8 y avisa si no existe, si es una carpeta o si no hay permiso para leerlo.
2. **Análisis léxico.** `Lexer#tokens` convierte el texto en tokens `:abre`, `:cierra`, `:simbolo` y `:omitir_dato`.
3. **Limpieza.** `Concordancia` elimina cada token `#;` junto con la expresión completa que le sigue, porque es código comentado.
4. **Primera pasada.** Se buscan los tokens que forman `(` `define` `(` `nombre`. También se acepta la forma *curried* `(define ((nombre a) b) ...)`. En cambio, `(define x 5)` no cuenta porque no define una función.
5. **Segunda pasada.** Cada token símbolo cuyo texto coincide con un nombre encontrado se inserta en el árbol con su número de línea. Se usan dos pasadas para contar también las llamadas que aparecen antes de la definición.
6. **Salida.** `mostrar` recorre el árbol en inorden e imprime los resultados.

Criterio de conteo: la frecuencia incluye **todas** las apariciones del nombre en el código, tanto la definición como cada llamada. Si un nombre aparece dos veces en la misma línea, esa línea se lista dos veces.

## Estructuras de datos

La estructura central es el árbol binario de búsqueda que pide la actividad. A su alrededor hay estructuras para la entrada, el proceso y la salida.

| Etapa | Estructura | Contenido | Por qué |
| --- | --- | --- | --- |
| Entrada | `String` y arreglo de caracteres (`texto.chars`) | El archivo Racket completo | Un índice sobre el arreglo permite ver el carácter siguiente, por ejemplo para distinguir un comentario de bloque de `#;` y de `#\`. |
| Proceso | Arreglo de `Token` | Paréntesis y símbolos con su línea, en el orden del archivo | Las dos pasadas lo recorren varias veces sin volver a leer el archivo. |
| Proceso | `Hash` usado como conjunto (`nombre => true`) | Nombres de las funciones definidas | Saber si un símbolo es una función definida toma tiempo constante. |
| Proceso y salida | `ArbolBusqueda` formado por objetos `Nodo` | Cada función, con un arreglo de las líneas de sus ocurrencias | Mantiene los nombres en orden alfabético al insertarlos. El recorrido en inorden los entrega ya ordenados. |
| Salida | Texto con formato (`ljust`) | Tabla con el símbolo, la frecuencia y las líneas, más los totales | Las columnas se alinean según el nombre más largo. |

**Árbol binario de búsqueda.** Cada nodo tiene un hijo izquierdo con los nombres alfabéticamente menores y un hijo derecho con los mayores. Al insertar se baja desde la raíz comparando nombres:

- Si el nombre ya existe, solo se agrega la línea a su arreglo `lineas`.
- Si no existe, se crea un nodo nuevo en el lugar vacío donde termina la búsqueda.

La frecuencia no se guarda aparte, porque es el tamaño de `lineas`. Así nunca puede quedar desfasada de la lista.

La comparación primero ignora mayúsculas y minúsculas, para que `Area` y `area` queden juntos. Si dos nombres empatan, decide la comparación exacta, porque Racket sí los distingue y son funciones diferentes. La inserción es iterativa (un ciclo `loop`) y no recursiva, así que un árbol muy desbalanceado no desborda la pila. El recorrido en inorden sí es recursivo.

## Ejemplo de ejecución

Con el archivo de prueba `ejemplos/prueba.rkt` de 31 líneas, el programa encuentra 8 funciones distintas y 17 ocurrencias. El archivo incluye a propósito casos que deben ignorarse: comentarios de línea y de bloque, una expresión comentada con `#;`, una cadena con texto entre paréntesis, el carácter `#\(` y la definición `(define pi 3.1416)`, que no es función.

**Entrada (`prueba.rkt`, con números de línea):**

```racket
 1  #lang racket
 2  ; factorial y fibonacci  (define (comentada x) x)
 3  (define (factorial n)
 4    (if (= n 0)
 5        1
 6        (* n (factorial (- n 1)))))
 7
 8  (define (fib n)
 9    (cond [(< n 2) n]
10          [else (+ (fib (- n 1)) (fib (- n 2)))]))
11
12  (define pi 3.1416)            ; no es función
13  (define (Area r) (* pi r r))
14  (define (area r) (Area r))
15
16  #| comentario de bloque
17     (define (oculta) 1)  #| anidado |# factorial
18  |#
19  (define (saluda nombre)
20    (string-append "Hola (factorial \" fib) " nombre))
21
22  #;(define (descartada) (fib 3))
23  (define (suma-lista lst)
24    (define (aux l acc)          ; función interna
25      (if (null? l) acc (aux (cdr l) (+ acc (car l)))))
26    (aux lst 0))
27
28  (display (factorial 5)) (display #\()
29  (display (suma-lista '(1 2 3)))
30  (define ((sumador a) b) (+ a b))
31  ((sumador 2) 3)
```

**Comando y salida:**

```
$ ruby p2.rb ejemplos/prueba.rkt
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

Qué muestra el resultado:

- `comentada`, `oculta` y `descartada` no aparecen porque solo están dentro de comentarios.
- `factorial` no cuenta en las líneas 17 ni 20, porque ahí está dentro de un comentario de bloque y de una cadena.
- `pi` no aparece porque `(define pi 3.1416)` define un valor y no una función.
- `fib` lista la línea 10 dos veces porque se llama dos veces en esa línea.
- `aux` es una función interna de `suma-lista` y también se registra.

Si el archivo no existe, el programa termina con un mensaje claro:

```
$ ruby p2.rb noexiste.rkt
Error: no existe el archivo 'noexiste.rkt'.
```

**Capturas de pantalla:** por completar. Agreguen aquí las capturas de la terminal tomadas en su computadora al ejecutar los dos comandos anteriores.

## Código fuente

Archivo `p2.rb` completo (362 líneas).

```ruby
# Generador de concordancias para código Racket.
#
# Lee un archivo Racket, detecta los símbolos definidos como función con
# (define (nombre parametros...) ...), guarda cada identificador en un árbol
# binario de búsqueda (orden alfabético) junto con la línea de cada ocurrencia
# y, al final, despliega el nombre, la frecuencia y las líneas.
#
# Uso:  ruby p2.rb archivo.rkt
#       (si no se da el archivo, el programa lo pide por teclado)

# ---------------------------------------------------------------------------
# Estructuras de datos
# ---------------------------------------------------------------------------

# Elemento léxico: tipo (:abre, :cierra, :simbolo, :omitir_dato), texto y
# línea del archivo.
Token = Struct.new(:tipo, :texto, :linea)

# Nodo del árbol: un símbolo, la lista de líneas donde aparece (una entrada por
# ocurrencia, por lo que la frecuencia es lineas.size) y los dos hijos.
class Nodo
  attr_reader :simbolo, :lineas
  attr_accessor :izq, :der

  def initialize(simbolo)
    @simbolo = simbolo
    @lineas  = []
    @izq     = nil
    @der     = nil
  end

  def frecuencia
    @lineas.size
  end
end

# Árbol binario de búsqueda ordenado alfabéticamente por símbolo.
class ArbolBusqueda
  include Enumerable

  def initialize
    @raiz = nil
    @cantidad = 0
  end

  attr_reader :cantidad # número de símbolos distintos

  # Registra una ocurrencia del símbolo en la línea dada. Si el símbolo ya
  # existe solo agrega la línea; si no, crea un nodo nuevo.
  def insertar(simbolo, linea)
    nodo = buscar_o_crear(simbolo)
    nodo.lineas << linea
    nodo
  end

  # Recorrido en inorden: entrega los nodos en orden alfabético.
  def each(&bloque)
    return enum_for(:each) unless block_given?

    inorden(@raiz, &bloque)
  end

  def vacio?
    @raiz.nil?
  end

  private

  # Comparación alfabética: primero sin distinguir mayúsculas y, en caso de
  # empate, respetando mayúsculas (Racket distingue entre ambas).
  def comparar(a, b)
    c = a.downcase <=> b.downcase
    c.zero? ? (a <=> b) : c
  end

  def buscar_o_crear(simbolo)
    if @raiz.nil?
      @cantidad += 1
      return (@raiz = Nodo.new(simbolo))
    end

    actual = @raiz
    loop do
      cmp = comparar(simbolo, actual.simbolo)
      return actual if cmp.zero?

      if cmp < 0
        if actual.izq.nil?
          @cantidad += 1
          return (actual.izq = Nodo.new(simbolo))
        end
        actual = actual.izq
      else
        if actual.der.nil?
          @cantidad += 1
          return (actual.der = Nodo.new(simbolo))
        end
        actual = actual.der
      end
    end
  end

  def inorden(nodo, &bloque)
    return if nodo.nil?

    inorden(nodo.izq, &bloque)
    bloque.call(nodo)
    inorden(nodo.der, &bloque)
  end
end

# ---------------------------------------------------------------------------
# Análisis léxico
# ---------------------------------------------------------------------------

# Convierte el texto de un programa Racket en una lista de tokens, llevando la
# cuenta de líneas. Ignora comentarios (; y #| |#), cadenas y caracteres (#\a).
# El comentario de expresión #; se marca con un token :omitir_dato para que
# después se descarte la expresión que le sigue.
class Lexer
  DELIMITADOR = /[\s()\[\]{}",'`;]/.freeze

  def initialize(texto)
    @c = texto.chars
  end

  def tokens
    res = []
    i = 0
    linea = 1
    n = @c.size

    while i < n
      ch = @c[i]

      if ch == "\n"
        linea += 1
        i += 1
      elsif ch =~ /\s/
        i += 1
      elsif '([{'.include?(ch)
        res << Token.new(:abre, ch, linea)
        i += 1
      elsif ')]}'.include?(ch)
        res << Token.new(:cierra, ch, linea)
        i += 1
      elsif ch == ';'
        # Comentario de línea: se salta hasta el fin de la línea.
        i += 1 while i < n && @c[i] != "\n"
      elsif ch == '"'
        # Cadena de texto: se salta completa (puede ocupar varias líneas).
        i += 1
        while i < n && @c[i] != '"'
          i += 1 if @c[i] == '\\' # carácter escapado, p. ej. \"
          linea += 1 if i < n && @c[i] == "\n"
          i += 1
        end
        i += 1 # comilla de cierre
      elsif ch == '#' && @c[i + 1] == '|'
        # Comentario de bloque #| ... |#, que en Racket puede anidarse.
        i, linea = saltar_comentario_bloque(i, linea)
      elsif ch == '#' && @c[i + 1] == ';'
        # Comentario de expresión: se descarta la siguiente expresión.
        res << Token.new(:omitir_dato, '#;', linea)
        i += 2
      elsif ch == '#' && @c[i + 1] == '\\'
        # Carácter literal: #\a, #\(, #\space ...
        i += 3
        i += 1 while i < n && @c[i] !~ DELIMITADOR
      elsif "'`,".include?(ch)
        # Prefijos de cita (' ` , ,@): no son símbolos.
        i += 1
        i += 1 if ch == ',' && @c[i] == '@'
      else
        texto, i, linea = leer_simbolo(i, linea)
        res << Token.new(:simbolo, texto, linea) unless texto.empty?
      end
    end

    res
  end

  private

  def saltar_comentario_bloque(i, linea)
    nivel = 0
    n = @c.size
    while i < n
      if @c[i] == '#' && @c[i + 1] == '|'
        nivel += 1
        i += 2
      elsif @c[i] == '|' && @c[i + 1] == '#'
        nivel -= 1
        i += 2
        break if nivel.zero?
      else
        linea += 1 if @c[i] == "\n"
        i += 1
      end
    end
    [i, linea]
  end

  # Lee un símbolo (o número, booleano, etc.) hasta encontrar un delimitador.
  # Lo que va entre barras |...| se toma tal cual (Racket permite símbolos
  # como |hola mundo|); las barras no forman parte del nombre.
  def leer_simbolo(i, linea)
    texto = +''
    n = @c.size
    while i < n
      ch = @c[i]
      if ch == '|'
        i += 1
        while i < n && @c[i] != '|'
          linea += 1 if @c[i] == "\n"
          texto << @c[i]
          i += 1
        end
        i += 1
      elsif ch == '\\'
        texto << @c[i + 1].to_s
        i += 2
      elsif ch =~ DELIMITADOR
        break
      else
        texto << ch
        i += 1
      end
    end
    [texto, i, linea]
  end
end

# ---------------------------------------------------------------------------
# Generación de la concordancia
# ---------------------------------------------------------------------------

class Concordancia
  def initialize(texto)
    @tokens = quitar_datos_comentados(Lexer.new(texto).tokens)
  end

  # Construye el árbol con cada ocurrencia de los símbolos que definen
  # funciones. Se hace en dos pasadas para que también cuenten los usos que
  # aparecen antes de la definición.
  def generar
    definidos = nombres_de_funciones
    arbol = ArbolBusqueda.new
    @tokens.each do |t|
      arbol.insertar(t.texto, t.linea) if t.tipo == :simbolo && definidos.key?(t.texto)
    end
    arbol
  end

  private

  # Primera pasada: busca el patrón ( define ( nombre ...
  # También acepta la forma "curried" (define ((nombre a) b) ...).
  # Devuelve un Hash usado como conjunto de nombres.
  def nombres_de_funciones
    nombres = {}
    @tokens.each_with_index do |t, i|
      next unless t.tipo == :abre
      next unless @tokens[i + 1]&.tipo == :simbolo && @tokens[i + 1].texto == 'define'

      j = i + 2
      parentesis = 0
      while @tokens[j]&.tipo == :abre
        parentesis += 1
        j += 1
      end
      next if parentesis.zero? # (define x 5) no es una función

      nombres[@tokens[j].texto] = true if @tokens[j]&.tipo == :simbolo
    end
    nombres
  end

  # Elimina el token #; junto con la expresión completa que le sigue.
  def quitar_datos_comentados(tokens)
    res = []
    i = 0
    while i < tokens.size
      if tokens[i].tipo == :omitir_dato
        i = fin_de_dato(tokens, i + 1)
      else
        res << tokens[i]
        i += 1
      end
    end
    res
  end

  # Devuelve el índice siguiente al final de la expresión que empieza en i.
  def fin_de_dato(tokens, i)
    return i if i >= tokens.size
    return fin_de_dato(tokens, fin_de_dato(tokens, i + 1)) if tokens[i].tipo == :omitir_dato
    return i + 1 unless tokens[i].tipo == :abre

    nivel = 0
    while i < tokens.size
      nivel += 1 if tokens[i].tipo == :abre
      nivel -= 1 if tokens[i].tipo == :cierra
      i += 1
      break if nivel.zero?
    end
    i
  end
end

# ---------------------------------------------------------------------------
# Salida
# ---------------------------------------------------------------------------

def mostrar(arbol, nombre_archivo)
  puts "Concordancia de funciones definidas en: #{nombre_archivo}"
  puts

  if arbol.vacio?
    puts 'No se encontraron funciones definidas con (define (nombre ...) ...).'
    return
  end

  ancho = [arbol.map { |n| n.simbolo.length }.max, 'Símbolo'.length].max + 2
  puts 'Símbolo'.ljust(ancho) + 'Frecuencia'.ljust(12) + 'Líneas'
  puts '-' * (ancho + 12 + 20)
  arbol.each do |nodo|
    puts nodo.simbolo.ljust(ancho) + nodo.frecuencia.to_s.ljust(12) + nodo.lineas.join(', ')
  end
  puts
  total = arbol.sum(&:frecuencia)
  puts "Funciones distintas: #{arbol.cantidad}    Ocurrencias totales: #{total}"
end

# ---------------------------------------------------------------------------
# Programa principal
# ---------------------------------------------------------------------------

if __FILE__ == $PROGRAM_NAME
  ruta = ARGV[0]
  if ruta.nil? || ruta.strip.empty?
    print 'Nombre del archivo Racket: '
    ruta = $stdin.gets.to_s.strip
  end

  begin
    texto = File.read(ruta, encoding: 'bom|utf-8')
    texto = texto.scrub('?') unless texto.valid_encoding?
  rescue Errno::ENOENT
    warn "Error: no existe el archivo '#{ruta}'."
    exit 1
  rescue Errno::EISDIR
    warn "Error: '#{ruta}' es una carpeta, no un archivo."
    exit 1
  rescue Errno::EACCES
    warn "Error: no hay permiso para leer '#{ruta}'."
    exit 1
  end

  arbol = Concordancia.new(texto).generar
  mostrar(arbol, File.basename(ruta))
end
```
