; Batch filters for GIMP 2.10.
; na-bloom-batch  blurs the highlights and screens them back over the render
; na-warp-file    waves and ripple, for the paralysis frames
(define (na-bloom-file filename amount radius lo)
  (let* ((image (car (gimp-file-load RUN-NONINTERACTIVE filename filename)))
         (base (car (gimp-image-get-active-layer image)))
         (glow (car (gimp-layer-copy base FALSE))))
    (gimp-image-insert-layer image glow 0 -1)
    (gimp-drawable-levels glow HISTOGRAM-VALUE lo 1.0 FALSE 1.0 0.0 1.0 FALSE)
    (plug-in-gauss RUN-NONINTERACTIVE image glow radius radius 0)
    (gimp-layer-set-mode glow LAYER-MODE-SCREEN)
    (gimp-layer-set-opacity glow amount)
    (let ((flat (car (gimp-image-flatten image))))
      (gimp-file-save RUN-NONINTERACTIVE image flat filename filename))
    (gimp-image-delete image)))

(define (na-bloom-batch pattern amount radius lo)
  (let loop ((files (cadr (file-glob pattern 1))))
    (if (not (null? files))
        (begin (na-bloom-file (car files) amount radius lo) (loop (cdr files))))))

(define (na-warp-file infile outfile amp wavelength)
  (let* ((image (car (gimp-file-load RUN-NONINTERACTIVE infile infile)))
         (layer (car (gimp-image-get-active-layer image))))
    (plug-in-waves RUN-NONINTERACTIVE image layer amp 0.0 wavelength 0 FALSE)
    (plug-in-ripple RUN-NONINTERACTIVE image layer 18 3 1 0 1 TRUE FALSE)
    (gimp-file-save RUN-NONINTERACTIVE image layer outfile outfile)
    (gimp-image-delete image)))
