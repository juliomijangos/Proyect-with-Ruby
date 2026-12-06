# Lee un archivo Racket, detecta los símbolos definidos como función con
# (define (nombre parametros...) ...), guarda cada identificador en un árbol
# binario de búsqueda (orden alfabético) junto con la línea de cada ocurrencia
# y, al final, despliega el nombre, la frecuencia y las líneas.

require 'set'

# ---------------------------------------------------------------------------
# Estructuras de datos
# ---------------------------------------------------------------------------

# Elemento léxico: tipo (:abre, :cierra, :simbolo), texto y línea del archivo.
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
