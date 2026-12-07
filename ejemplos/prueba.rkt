#lang racket
; factorial y fibonacci  (define (comentada x) x)
(define (factorial n)
  (if (= n 0)
      1
      (* n (factorial (- n 1)))))

(define (fib n)
  (cond [(< n 2) n]
        [else (+ (fib (- n 1)) (fib (- n 2)))]))

(define pi 3.1416)            ; no es función
(define (Area r) (* pi r r))
(define (area r) (Area r))

#| comentario de bloque
   (define (oculta) 1)  #| anidado |# factorial
|#
(define (saluda nombre)
  (string-append "Hola (factorial \" fib) " nombre))

#;(define (descartada) (fib 3))
(define (suma-lista lst)
  (define (aux l acc)          ; función interna
    (if (null? l) acc (aux (cdr l) (+ acc (car l)))))
  (aux lst 0))

(display (factorial 5)) (display #\()
(display (suma-lista '(1 2 3)))
(define ((sumador a) b) (+ a b))
((sumador 2) 3)
