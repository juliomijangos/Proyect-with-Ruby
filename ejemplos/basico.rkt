#lang racket
; Ejemplo básico: funciones sencillas y llamadas entre ellas

(define (cuadrado x)
  (* x x))

(define (suma-cuadrados a b)
  (+ (cuadrado a) (cuadrado b)))

(define (promedio a b)
  (/ (+ a b) 2))

(display (suma-cuadrados 3 4))
(newline)
(display (promedio (cuadrado 2) (cuadrado 4)))
