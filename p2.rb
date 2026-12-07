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
