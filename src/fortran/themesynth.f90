! Ambience for the later places, more effects, and the title music.
! The title piece is D aeolian at 60 bpm: drone, struck metal, piano, tape hiss.
! gfortran -O2 dsp.f90 themesynth.f90 -o themesynth ; ./themesynth <outdir>
program themesynth
  use dsp
  implicit none
  character(len=400) :: od
  real, allocatable :: x(:), y(:), z(:)
  integer :: i, k, n, sr
  real :: t, f, s, e, z1, z2, z3, z4, w
  real :: plate_r(6) = [1.0, 1.71, 2.53, 3.91, 5.3, 6.81]
  real :: plate_a(6) = [1.0, 0.8, 0.6, 0.45, 0.3, 0.2]
  real :: plate_d(6) = [2.6, 2.0, 1.5, 1.1, 0.8, 0.5]
  real :: bar_r(4) = [1.0, 2.756, 5.404, 8.933]
  real :: bar_a(4) = [1.0, 0.5, 0.25, 0.12]
  real :: bar_d(4) = [0.4, 0.18, 0.09, 0.05]
  real :: formants(3, 5)
  ! the theme's piano line: (beat, midi note, velocity); beat 0 = 16 s into the piece
  integer, parameter :: NM = 34
  real :: mel(3, NM)
  real :: hitf(4) = [62.0, 87.3, 49.0, 73.4]
  real :: van(12) = [0., 4., 7., 12., 7., 4., 0., 4., 7., 4., 0., -5.]
  call get_command_argument(1, od)
  if (len_trim(od) == 0) od = '.'
  formants = reshape([730., 1090., 2440.,  530., 1840., 2480.,  270., 2290., 3010., &
                      570., 840., 2410.,  300., 870., 2240.], [3, 5])

  ! stairwell
  ! light ballast, drip, television through a door
  sr = 11025; n = 12 * sr
  allocate (x(n + 2 * sr)); x = 0
  do i = 1, size(x)
     t = real(i) / sr
     x(i) = 0.10 * sin(2 * PI * 50.0 * t) + 0.04 * sin(2 * PI * 150.0 * t) + 0.18 * noise()
  end do
  call biquad_run(x, 'lp', 300.0, 0.7, real(sr))
  allocate (y(size(x))); y = 0; z1 = 0; z2 = 0; z3 = 0; z4 = 0
  do i = 1, size(x)              ! the telly: vowels and laughter, through a wall
     t = real(i) / sr
     e = max(0.0, sin(2 * PI * 0.31 * t) * sin(2 * PI * 1.7 * t + 0.5))
     k = 1 + mod(int(t * 3.1), 5)
     s = noise()
     y(i) = e * (bp_step(s, formants(1, k), 8.0, real(sr), z1, z2) + 0.5 * bp_step(s, formants(2, k), 10.0, real(sr), z3, z4))
  end do
  call biquad_run(y, 'lp', 600.0, 0.7, real(sr))
  x = x + 0.6 * y; deallocate (y)
  t = 1.3
  do while (t < 13.5)            ! the drip
     call modal_add(x, t, 1450.0 + 120.0 * noise(), bar_r, bar_a, bar_d * 0.35, real(sr), 0.12)
     t = t + 2.3 + 0.6 * frand()
  end do
  call reverb(x, real(sr), 1.6, 0.4)
  call make_loop(x, n, real(sr), 1.5, y); call normalise(y, 0.5)
  call write_wav(trim(od) // '/amb_stair.wav', y, sr); deallocate (x, y)

  ! the shed
  ! wind, tin roof ticking, low rumble
  sr = 11025; n = 12 * sr
  allocate (x(n + 2 * sr)); x = 0
  do i = 1, size(x)
     t = real(i) / sr
     x(i) = noise() * (0.3 + 0.7 * (0.5 + 0.5 * sin(2 * PI * 0.11 * t))**2)
  end do
  call biquad_run(x, 'bp', 380.0, 0.9, real(sr))
  do i = 1, size(x)
     t = real(i) / sr
     x(i) = x(i) + 0.16 * sin(2 * PI * 41.0 * t) * (0.6 + 0.4 * sin(2 * PI * 0.07 * t)) + 0.05 * sin(2 * PI * 41.6 * t)
  end do
  t = 0.7
  do while (t < 13.5)
     call modal_add(x, t, 2600.0 + 400.0 * noise(), plate_r, plate_a, plate_d * 0.04, real(sr), 0.05)
     t = t + 1.3 + 2.0 * frand()
  end do
  call reverb(x, real(sr), 0.7, 0.2)
  call make_loop(x, n, real(sr), 1.5, y); call normalise(y, 0.5)
  call write_wav(trim(od) // '/amb_shed.wav', y, sr); deallocate (x, y)

  ! Hollins Road
  ! clock, distant mower, birds
  sr = 11025; n = 12 * sr
  allocate (x(n + 2 * sr)); x = 0
  do i = 1, size(x)
     t = real(i) / sr
     f = 92.0 + 4.0 * sin(2 * PI * 0.15 * t)
     x(i) = 0.05 * sign(1.0, sin(2 * PI * f * t)) * (0.5 + 0.5 * sin(2 * PI * 0.045 * t)) + 0.04 * noise()
  end do
  call biquad_run(x, 'lp', 700.0, 0.7, real(sr))
  t = 0.25
  do while (t < 13.8)
     call modal_add(x, t, 3100.0, bar_r, bar_a, bar_d * 0.1, real(sr), 0.06)
     t = t + 0.5
  end do
  do k = 1, 9                      ! birds: short falling FM chirps
     t = 0.5 + 1.4 * k + 0.6 * frand()
     do i = int(t * sr), min(size(x), int((t + 0.12) * sr))
        s = real(i) / sr - t
        x(i) = x(i) + 0.07 * sin(2 * PI * (3800.0 - 9000.0 * s) * s) * sin(PI * s / 0.12)
     end do
  end do
  call reverb(x, real(sr), 0.6, 0.15)
  call make_loop(x, n, real(sr), 1.5, y); call normalise(y, 0.45)
  call write_wav(trim(od) // '/amb_front.wav', y, sr); deallocate (x, y)

  ! the Baths
  ! water, drips with reverb, distant voices
  sr = 11025; n = 14 * sr
  allocate (x(n + 2 * sr)); x = 0
  do i = 1, size(x)
     t = real(i) / sr
     x(i) = 0.25 * noise() * (0.5 + 0.5 * sin(2 * PI * 0.4 * t + sin(2 * PI * 0.13 * t)))**3
  end do
  call biquad_run(x, 'bp', 700.0, 1.2, real(sr))
  t = 0.3
  do while (t < 15.5)
     call modal_add(x, t, 900.0 + 700.0 * frand(), bar_r, bar_a, bar_d * 0.5, real(sr), 0.08)
     t = t + 0.8 + 1.6 * frand()
  end do
  allocate (y(size(x))); y = 0; z1 = 0; z2 = 0
  do i = 1, size(x)
     t = real(i) / sr
     e = max(0.0, sin(2 * PI * 0.07 * t + 1.0))**6
     k = 1 + mod(int(t * 2.3), 5)
     y(i) = e * bp_step(noise(), formants(2, k) * 1.4, 10.0, real(sr), z1, z2)
  end do
  x = x + 0.5 * y; deallocate (y)
  call reverb(x, real(sr), 2.6, 0.6)
  call make_loop(x, n, real(sr), 2.0, y); call normalise(y, 0.5)
  call write_wav(trim(od) // '/amb_pool.wav', y, sr); deallocate (x, y)

  ! Green Hill
  ! major seventh pad, water, occasional chime
  sr = 11025; n = 16 * sr
  allocate (x(n + 2 * sr)); x = 0
  do i = 1, size(x)
     t = real(i) / sr
     w = 0.5 + 0.5 * sin(2 * PI * t / 16.0)
     x(i) = 0.10 * (sin(2 * PI * 261.6 * t + 0.6 * sin(2 * PI * 523.2 * t)) + sin(2 * PI * 329.6 * t) + &
            w * sin(2 * PI * 392.0 * t) + (1 - w) * sin(2 * PI * 493.9 * t) + 0.6 * sin(2 * PI * 130.8 * t))
     x(i) = x(i) * (0.85 + 0.15 * sin(2 * PI * 0.25 * t)) + 0.03 * noise()
  end do
  call biquad_run(x, 'lp', 2400.0, 0.7, real(sr))
  t = 1.0
  do while (t < 17.0)
     f = 1046.5 * 2.0**(real(mod(int(t * 7), 5)) * 2.0 / 12.0)
     call modal_add(x, t, f, bar_r, bar_a, bar_d * 4.0, real(sr), 0.05)
     t = t + 2.7 + frand()
  end do
  call reverb(x, real(sr), 1.8, 0.5)
  call make_loop(x, n, real(sr), 2.0, y); call normalise(y, 0.45)
  call write_wav(trim(od) // '/amb_aero.wav', y, sr); deallocate (x, y)

  ! Kasumi-cho
  ! hiss, sign buzz, train horn
  sr = 11025; n = 14 * sr
  allocate (x(n + 2 * sr)); x = 0
  do i = 1, size(x)
     t = real(i) / sr
     x(i) = 0.3 * noise() + 0.05 * sin(2 * PI * 120.0 * t) * (0.5 + 0.5 * sign(1.0, sin(2 * PI * 0.37 * t)))
  end do
  call biquad_run(x, 'lp', 1500.0, 0.7, real(sr))
  do i = int(5.0 * sr), int(9.0 * sr)      ! the horn: two detuned reeds, swelling
     t = real(i) / sr; s = t - 5.0
     e = sin(PI * s / 4.0)**2
     x(i) = x(i) + 0.12 * e * (sign(1.0, sin(2 * PI * 233.1 * t)) + sign(1.0, sin(2 * PI * 277.2 * t)))
  end do
  call biquad_run(x, 'lp', 900.0, 0.7, real(sr))
  call reverb(x, real(sr), 2.0, 0.45)
  call make_loop(x, n, real(sr), 2.0, y); call normalise(y, 0.5)
  call write_wav(trim(od) // '/amb_city.wav', y, sr); deallocate (x, y)

  ! Arcadia Centre
  ! ceiling music: electric piano and bass, four chords,
  ! through small speakers with a lot of reverb
  sr = 11025; n = 16 * sr
  allocate (x(n + 3 * sr)); x = 0
  do k = 0, 7                     ! two bars per chord, 16 s round: Fmaj7 Em7 Dm7 G7sus
     t = k * 2.0
     select case (mod(k / 2, 4))
     case (0); call epiano(x, t, [53, 57, 60, 64], 0.11); call epiano(x, t + 1.0, [57, 60, 64], 0.07); call bass(x, t, 41)
     case (1); call epiano(x, t, [52, 55, 59, 62], 0.11); call epiano(x, t + 1.0, [55, 59, 62], 0.07); call bass(x, t, 40)
     case (2); call epiano(x, t, [50, 53, 57, 60], 0.11); call epiano(x, t + 1.0, [53, 57, 60], 0.07); call bass(x, t, 38)
     case (3); call epiano(x, t, [55, 60, 62, 65], 0.11); call epiano(x, t + 1.0, [60, 62, 65], 0.07); call bass(x, t, 43)
     end select
  end do
  call biquad_run(x, 'hp', 300.0, 0.7, real(sr))    ! ceiling speakers have no bottom end
  call biquad_run(x, 'lp', 3000.0, 0.7, real(sr))
  do i = 1, size(x)                                  ! the fountain and the escalator
     t = real(i) / sr
     x(i) = x(i) + 0.05 * noise() + 0.02 * sin(2 * PI * 60.0 * t)
  end do
  call reverb(x, real(sr), 2.8, 0.6)
  call make_loop(x, n, real(sr), 2.0, y); call normalise(y, 0.45)
  call write_wav(trim(od) // '/amb_mall.wav', y, sr); deallocate (x, y)

  ! the sandpit
  ! wind, distant ice-cream van
  sr = 11025; n = 12 * sr
  allocate (x(n + 2 * sr)); x = 0
  do i = 1, size(x)
     t = real(i) / sr
     x(i) = 0.25 * noise() * (0.4 + 0.6 * (0.5 + 0.5 * sin(2 * PI * 0.17 * t))**2)
  end do
  call biquad_run(x, 'lp', 500.0, 0.7, real(sr))
  allocate (y(size(x))); y = 0
  do k = 0, 11                    ! the van's tune: square waves, wavering
     t = 3.0 + k * 0.32
     f = 440.0 * 2.0**((van(k + 1) - 0.3) / 12.0) * 2.0
     do i = int(t * sr), min(size(y), int((t + 0.28) * sr))
        s = real(i) / sr
        y(i) = y(i) + 0.08 * sign(1.0, sin(2 * PI * f * (1.0 + 0.004 * sin(2 * PI * 5.0 * s)) * s))
     end do
  end do
  call biquad_run(y, 'lp', 1200.0, 0.7, real(sr))
  x = x + y; deallocate (y)
  call reverb(x, real(sr), 1.4, 0.3)
  call make_loop(x, n, real(sr), 1.5, y); call normalise(y, 0.45)
  call write_wav(trim(od) // '/amb_sand.wav', y, sr); deallocate (x, y)

  ! one-shots
  sr = 11025
  ! radio static (looped)
  n = 3 * sr; allocate (x(n + sr)); x = 0
  do i = 1, size(x)
     t = real(i) / sr
     x(i) = noise() * (0.6 + 0.4 * sin(2 * PI * 7.0 * t)**2)
     if (frand() < 0.004) x(i) = x(i) + 3.0 * noise()
  end do
  call biquad_run(x, 'bp', 1800.0, 0.6, real(sr))
  call make_loop(x, n, real(sr), 0.5, y); call normalise(y, 0.6)
  call write_wav(trim(od) // '/sfx_static.wav', y, sr); deallocate (x, y)
  ! lightquake: thump, crackle, hum cutting out
  n = int(2.5 * sr); allocate (x(n)); x = 0
  do i = 1, n
     t = real(i) / sr
     x(i) = 0.8 * sin(2 * PI * (38.0 - 8.0 * t) * t) * exp(-t * 1.8)
     if (frand() < 0.03 * exp(-t * 2.0)) x(i) = x(i) + noise()
  end do
  call fade_tail(x, real(sr), 0.4); call normalise(x, 0.8)
  call write_wav(trim(od) // '/sfx_quake.wav', x, sr); deallocate (x)
  ! a page picked up
  n = int(0.5 * sr); allocate (x(n)); x = 0
  do i = 1, n
     t = real(i) / sr
     x(i) = noise() * (exp(-((t - 0.08) / 0.04)**2) + 0.6 * exp(-((t - 0.25) / 0.06)**2))
  end do
  call biquad_run(x, 'hp', 1500.0, 0.7, real(sr)); call normalise(x, 0.5)
  call write_wav(trim(od) // '/sfx_page.wav', x, sr); deallocate (x)
  ! the car door: a latch and a heavy panel
  n = int(0.9 * sr); allocate (x(n)); x = 0
  call modal_add(x, 0.02, 95.0, plate_r, plate_a, plate_d * 0.12, real(sr), 0.6)
  call modal_add(x, 0.0, 1900.0, bar_r, bar_a, bar_d * 0.2, real(sr), 0.25)
  call fade_tail(x, real(sr), 0.3); call normalise(x, 0.7)
  call write_wav(trim(od) // '/sfx_door.wav', x, sr); deallocate (x)
  ! menu sounds
  n = int(0.08 * sr); allocate (x(n)); x = 0
  do i = 1, n
     t = real(i) / sr; x(i) = 0.4 * sin(2 * PI * 1320.0 * t) * exp(-t * 60.0)
  end do
  call write_wav(trim(od) // '/sfx_menu.wav', x, sr); deallocate (x)
  n = int(0.3 * sr); allocate (x(n)); x = 0
  call modal_add(x, 0.0, 880.0, bar_r, bar_a, bar_d, real(sr), 0.3)
  call modal_add(x, 0.07, 1318.5, bar_r, bar_a, bar_d, real(sr), 0.3)
  call fade_tail(x, real(sr), 0.1); call normalise(x, 0.5)
  call write_wav(trim(od) // '/sfx_select.wav', x, sr); deallocate (x)
  n = int(0.2 * sr); allocate (x(n)); x = 0
  call modal_add(x, 0.0, 440.0, bar_r, bar_a, bar_d, real(sr), 0.3)
  call fade_tail(x, real(sr), 0.08); call normalise(x, 0.45)
  call write_wav(trim(od) // '/sfx_cancel.wav', x, sr); deallocate (x)
  ! announcement chime
  n = int(2.6 * sr); allocate (x(n)); x = 0
  call modal_add(x, 0.0, 659.3, bar_r, bar_a, bar_d * 4, real(sr), 0.4)
  call modal_add(x, 0.45, 523.3, bar_r, bar_a, bar_d * 4, real(sr), 0.4)
  call modal_add(x, 0.9, 392.0, bar_r, bar_a, bar_d * 5, real(sr), 0.4)
  call reverb(x, real(sr), 2.4, 0.5); call fade_tail(x, real(sr), 0.5); call normalise(x, 0.5)
  call write_wav(trim(od) // '/sfx_chime.wav', x, sr); deallocate (x)
  ! lift motor
  n = int(3.0 * sr); allocate (x(n)); x = 0
  do i = 1, n
     t = real(i) / sr
     x(i) = 0.3 * sign(1.0, sin(2 * PI * (55.0 + 30.0 * t) * t)) * min(1.0, t) * exp(-t * 0.4) + 0.05 * noise()
  end do
  call biquad_run(x, 'lp', 500.0, 0.7, real(sr)); call fade_tail(x, real(sr), 0.8); call normalise(x, 0.6)
  call write_wav(trim(od) // '/sfx_lift.wav', x, sr); deallocate (x)

  ! the title music
  ! "Westwinds": 72 s, loops. 16 kHz.
  sr = 16000; n = 72 * sr
  allocate (x(n + 4 * sr)); x = 0
  ! 1. the drone: D1 and A1 as filtered saws that beat slowly against a second D,
  !    with a wind of filtered noise rising and falling over it
  allocate (y(size(x))); y = 0
  do i = 1, size(y)
     t = real(i) / sr
     e = min(1.0, t / 12.0)
     y(i) = e * (saw(36.71 * t) + 0.8 * saw(36.86 * t) + 0.5 * saw(55.0 * t) + 0.3 * saw(73.42 * t + 0.3 * sin(2 * PI * 0.05 * t)))
  end do
  call biquad_run(y, 'lp', 220.0, 1.1, real(sr))
  x = x + 0.22 * y
  y = 0
  do i = 1, size(y)
     t = real(i) / sr
     y(i) = noise() * (0.2 + 0.8 * (0.5 + 0.5 * sin(2 * PI * t / 24.0 - 1.5))**2)
  end do
  call biquad_run(y, 'bp', 520.0, 1.5, real(sr))
  x = x + 0.25 * y; deallocate (y)
  ! 2. struck metal
  t = 3.0
  do while (t < 74.0)
     f = hitf(1 + mod(int(t * 3.0), 4))
     call modal_add(x, t, f * 2.0, plate_r, plate_a, plate_d * 1.6, real(sr), 0.10)
     if (frand() < 0.35) call modal_add(x, t + 0.11, f * 5.33, plate_r, plate_a, plate_d * 0.5, real(sr), 0.04)
     t = t + 4.5 + 5.0 * frand()
  end do
  ! a scrape: noise swept down through a narrow band, twice
  do k = 0, 1
     z1 = 0; z2 = 0
     do i = int((28.0 + 30.0 * k) * sr), int((31.5 + 30.0 * k) * sr)
        s = real(i) / sr - (28.0 + 30.0 * k)
        x(i) = x(i) + 0.18 * sin(PI * s / 3.5) * bp_step(noise(), 2400.0 - 500.0 * s, 25.0, real(sr), z1, z2)
     end do
  end do
  ! 3. piano, two phrases, one beat = 1 s, starting at 16 s
  mel = reshape([ &
     0.0, 62., .70,   2.0, 65., .55,   3.0, 64., .50,   4.0, 57., .65,   8.0, 60., .55, &
     9.0, 58., .50,  10.0, 57., .50,  12.0, 62., .60,  12.0, 50., .35,  16.0, 65., .60, &
    17.0, 64., .50,  18.0, 62., .55,  19.0, 58., .45,  20.0, 57., .60,  23.0, 63., .55, &
    24.0, 62., .65,  24.0, 50., .40,  24.0, 45., .30,                                    &
    32.0, 69., .55,  34.0, 67., .45,  35.0, 65., .45,  36.0, 64., .55,  38.0, 62., .45, &
    40.0, 60., .50,  41.0, 62., .40,  42.0, 63., .55,  44.0, 62., .60,  44.0, 57., .35, &
    48.0, 58., .45,  49.0, 57., .45,  50.0, 55., .40,  52.0, 50., .55,  52.0, 57., .30, &
    52.0, 38., .45], [3, NM])
  do k = 1, NM
     t = 16.0 + mel(1, k) + 0.02 * noise()           ! nobody plays exactly on the beat
     f = 440.0 * 2.0**((mel(2, k) - 69.0) / 12.0)
     call piano(x, t, f, mel(3, k) * 0.32)
  end do
  ! 4. tape: hiss, and a slow wow on everything (a varying read-out delay)
  allocate (y(size(x)))
  do i = 1, size(x)
     t = real(i) / sr
     w = real(i) - (0.0015 * sr) * (1.0 + sin(2 * PI * 0.33 * t))
     k = max(1, int(w))
     s = w - k
     y(i) = x(k) * (1 - s) + x(min(size(x), k + 1)) * s + 0.012 * noise()
  end do
  x = y; deallocate (y)
  call reverb(x, real(sr), 2.6, 0.45)
  call make_loop(x, n, real(sr), 3.0, y); call normalise(y, 0.7)
  call write_wav(trim(od) // '/theme_title.wav', y, sr); deallocate (x, y)

contains

  real function saw(ph)
    real, intent(in) :: ph
    saw = 2.0 * (ph - floor(ph)) - 1.0
  end function

  ! a hammered string: stretched partials, a felt thump at the front
  subroutine piano(x, t0, f, gain)
    real, intent(inout) :: x(:)
    real, intent(in) :: t0, f, gain
    real :: r(7), a(7), d(7), b
    integer :: i, k, n0
    real :: tt
    b = 0.0004
    do k = 1, 7
       r(k) = k * sqrt(1.0 + b * k * k)
       a(k) = 1.0 / k**1.3
       d(k) = 3.2 / (1.0 + 0.45 * (k - 1)) * (220.0 / f)**0.3
    end do
    call modal_add(x, t0, f, r, a, d, real(sr), gain)
    n0 = int(t0 * sr) + 1
    do i = n0, min(size(x), n0 + int(0.03 * sr))
       tt = real(i - n0) / sr
       x(i) = x(i) + gain * 0.3 * noise() * exp(-tt * 200.0)
    end do
  end subroutine

  ! a two-operator FM tine: bright attack that mellows, for a chord of MIDI notes
  subroutine epiano(x, t0, notes, gain)
    real, intent(inout) :: x(:)
    real, intent(in) :: t0, gain
    integer, intent(in) :: notes(:)
    integer :: i, k, n0
    real :: tt, fc, idx
    n0 = int(t0 * sr) + 1
    do k = 1, size(notes)
       fc = 440.0 * 2.0**((notes(k) - 69 - 0.25) / 12.0)       ! a quarter-tone flat, like a tired tape
       do i = n0, min(size(x), n0 + int(2.5 * sr))
          tt = real(i - n0) / sr
          idx = 2.2 * exp(-tt * 5.0) + 0.3
          x(i) = x(i) + gain * exp(-tt * 1.4) * sin(2 * PI * fc * tt + idx * sin(2 * PI * fc * tt))
       end do
    end do
  end subroutine

  subroutine bass(x, t0, note)
    real, intent(inout) :: x(:)
    real, intent(in) :: t0
    integer, intent(in) :: note
    integer :: i, n0
    real :: tt, fb
    fb = 440.0 * 2.0**((note - 69 - 0.25) / 12.0)
    n0 = int(t0 * sr) + 1
    do i = n0, min(size(x), n0 + int(1.9 * sr))
       tt = real(i - n0) / sr
       x(i) = x(i) + 0.18 * exp(-tt * 1.2) * sin(2 * PI * fb * tt + 0.8 * exp(-tt * 3) * sin(2 * PI * fb * tt))
    end do
  end subroutine
end program themesynth
