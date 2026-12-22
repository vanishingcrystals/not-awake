! Ambience for the first set of places, and most of the sound effects.
! gfortran -O2 dsp.f90 dreamsynth.f90 -o dreamsynth ; ./dreamsynth <outdir>
program dreamsynth
  use dsp
  implicit none
  character(len=400) :: od
  real, allocatable :: x(:), y(:), lp(:)
  integer :: i, k, n, sr
  real :: t, f, e, z1, z2, z3, z4, s
  real :: bell_r(8) = [0.5, 1.0, 1.183, 1.506, 2.0, 2.514, 2.662, 3.011]
  real :: bell_a(8) = [0.5, 1.0, 0.6, 0.45, 0.55, 0.3, 0.25, 0.2]
  real :: bell_d(8) = [3.0, 2.2, 1.6, 1.3, 1.0, 0.7, 0.6, 0.5]
  real :: bar_r(4) = [1.0, 2.756, 5.404, 8.933]       ! free-free bar
  real :: bar_a(4) = [1.0, 0.5, 0.25, 0.12]
  real :: bar_d(4) = [0.4, 0.18, 0.09, 0.05]
  real :: formants(3, 5)
  real :: bell_root(4) = [1.0, 1.335, 0.749, 1.5]
  call get_command_argument(1, od)
  if (len_trim(od) == 0) od = '.'
  ! vowel formants (Hz): a e i o u
  formants = reshape([730., 1090., 2440.,  530., 1840., 2480.,  270., 2290., 3010., &
                      570., 840., 2410.,  300., 870., 2240.], [3, 5])

  ! amb_na
  ! flat: fridge hum, room tone, traffic
  sr = 11025; n = 12 * sr
  allocate (x(n + 2 * sr)); x = 0
  do i = 1, size(x)
     t = real(i) / sr
     x(i) = 0.18 * sin(2 * PI * 50.0 * t) + 0.07 * sin(2 * PI * 100.3 * t) + 0.04 * sin(2 * PI * 150.0 * t)
     x(i) = x(i) * (0.75 + 0.25 * sin(2 * PI * 0.21 * t))
     x(i) = x(i) + 0.5 * noise() * (0.35 + 0.65 * (0.5 + 0.5 * sin(2 * PI * 0.083 * t + 1.0))**3)
  end do
  call biquad_run(x, 'lp', 420.0, 0.7, real(sr))
  ! kitchen clock, uneven tick
  t = 0.4
  do while (t < 13.5)
     call modal_add(x, t, 2100.0, bar_r, bar_a, bar_d * 0.15, real(sr), 0.05)
     t = t + 1.0 + 0.11 * noise()
  end do
  call reverb(x, real(sr), 0.9, 0.25)
  call make_loop(x, n, real(sr), 1.5, y); call normalise(y, 0.55)
  call write_wav(trim(od) // '/amb_na.wav', y, sr); deallocate (x, y)

  ! amb_back
  ! strip lights at 100 Hz plus harmonics, air handling
  sr = 11025; n = 10 * sr
  allocate (x(n + 2 * sr)); x = 0
  do i = 1, size(x)
     t = real(i) / sr
     s = sin(2 * PI * 100.0 * t)
     x(i) = 0.22 * s + 0.12 * sign(abs(s)**0.25, s) * 0.5 + 0.05 * sin(2 * PI * 300.0 * t) + 0.03 * sin(2 * PI * 500.0 * t)
     x(i) = x(i) * (1.0 + 0.12 * sin(2 * PI * 0.7 * t) * sin(2 * PI * 0.13 * t))
     x(i) = x(i) + 0.22 * noise()
  end do
  call biquad_run(x, 'lp', 1800.0, 0.7, real(sr))
  allocate (lp(size(x)))
  do i = 1, size(lp)
     t = real(i) / sr
     lp(i) = noise() * (0.6 + 0.4 * sin(2 * PI * 0.9 * t)**2)
  end do
  call biquad_run(lp, 'bp', 140.0, 2.0, real(sr))
  x = x + 0.6 * lp; deallocate (lp)
  call reverb(x, real(sr), 1.3, 0.3)
  call make_loop(x, n, real(sr), 1.0, y); call normalise(y, 0.5)
  call write_wav(trim(od) // '/amb_back.wav', y, sr); deallocate (x, y)

  ! amb_name
  ! gallery: noise through vowel formant filters
  sr = 11025; n = 14 * sr
  allocate (x(n + 2 * sr), y(n + 2 * sr)); x = 0
  do k = 1, 7
     z1 = 0; z2 = 0; z3 = 0; z4 = 0
     f = 1.0 + 0.6 * frand()
     do i = 1, size(x)
        t = real(i) / sr
        e = max(0.0, sin(2 * PI * (0.09 + 0.05 * k / 7.0) * t + k * 1.3))**4
        if (e < 1e-4) cycle
        s = noise()
        associate (v => 1 + mod(int(t * f + k), 5))
          x(i) = x(i) + e * (bp_step(s, formants(1, v), 9.0, real(sr), z1, z2) + &
                             0.6 * bp_step(s, formants(2, v), 12.0, real(sr), z3, z4))
        end associate
     end do
  end do
  ! a held low choir underneath
  do i = 1, size(x)
     t = real(i) / sr
     x(i) = x(i) + 0.06 * (sin(2 * PI * 110.0 * t + 0.4 * sin(2 * PI * 5.1 * t)) + &
            sin(2 * PI * 164.8 * t + 0.4 * sin(2 * PI * 4.7 * t)) + 0.7 * sin(2 * PI * 220.5 * t))
  end do
  call reverb(x, real(sr), 2.2, 0.55)
  call make_loop(x, n, real(sr), 2.0, y); call normalise(y, 0.6)
  call write_wav(trim(od) // '/amb_name.wav', y, sr); deallocate (x, y)

  ! amb_div
  ! causeway: wind and distant bells
  sr = 11025; n = 16 * sr
  allocate (x(n + 2 * sr)); x = 0
  z1 = 0; z2 = 0
  do i = 1, size(x)
     t = real(i) / sr
     f = 380.0 + 260.0 * sin(2 * PI * 0.07 * t) + 120.0 * sin(2 * PI * 0.19 * t)
     x(i) = 0.8 * bp_step(noise(), f, 3.5, real(sr), z1, z2) * (0.5 + 0.5 * sin(2 * PI * 0.05 * t)**2)
  end do
  do k = 0, 3
     call modal_add(x, 1.2 + k * 3.9, 196.0 * bell_root(k + 1), bell_r, bell_a, bell_d * 1.6, real(sr), 0.06)
  end do
  call reverb(x, real(sr), 2.6, 0.6)
  call make_loop(x, n, real(sr), 2.0, y); call normalise(y, 0.55)
  call write_wav(trim(od) // '/amb_div.wav', y, sr); deallocate (x, y)

  ! amb_val
  ! garden: crickets (FM), fountain, reversed birds
  sr = 11025; n = 12 * sr
  allocate (x(n + 2 * sr)); x = 0
  do i = 1, size(x)
     t = real(i) / sr
     e = max(0.0, sin(2 * PI * 28.0 * t))**8 * max(0.0, sin(2 * PI * 0.62 * t))**2
     x(i) = 0.1 * e * sin(2 * PI * 4300.0 * t + 2.0 * sin(2 * PI * 120.0 * t))
     x(i) = x(i) + 0.25 * noise() * (0.6 + 0.4 * frand())
  end do
  allocate (lp(size(x))); lp = 0
  do k = 0, 7
     ! reversed bird: rising glide, hard stop
     t = 0.7 + k * 1.43 + 0.3 * frand()
     do i = 1, int(0.32 * sr)
        e = (real(i) / (0.32 * sr))**2
        f = 1800.0 + 1600.0 * e
        if (int(t * sr) + i <= size(lp)) lp(int(t * sr) + i) = lp(int(t * sr) + i) + 0.22 * e * sin(2 * PI * f * real(i) / sr)
     end do
  end do
  call biquad_run(x, 'bp', 1400.0, 0.6, real(sr))
  x = x + lp; deallocate (lp)
  call reverb(x, real(sr), 1.4, 0.35)
  call make_loop(x, n, real(sr), 1.2, y); call normalise(y, 0.5)
  call write_wav(trim(od) // '/amb_val.wav', y, sr); deallocate (x, y)

  ! amb_null
  ! paralysis: low rumble, tinnitus, heartbeat at 52 bpm
  sr = 16000; n = 12 * sr
  allocate (x(n + 2 * sr)); x = 0
  do i = 1, size(x)
     t = real(i) / sr
     x(i) = 0.35 * noise() * (0.5 + 0.5 * sin(2 * PI * 0.11 * t)**2)
  end do
  call biquad_run(x, 'lp', 90.0, 0.9, real(sr))
  do i = 1, size(x)
     t = real(i) / sr
     x(i) = x(i) + 0.018 * sin(2 * PI * 6230.0 * t) * (0.7 + 0.3 * sin(2 * PI * 0.31 * t))
     x(i) = x(i) + 0.25 * sin(2 * PI * 38.0 * t) * 0.3
  end do
  t = 0.3
  do while (t < 13.5)
     call modal_add(x, t, 48.0, [1.0, 1.6], [1.0, 0.4], [0.09, 0.05], real(sr), 0.9)
     call modal_add(x, t + 0.24, 44.0, [1.0, 1.6], [0.7, 0.3], [0.08, 0.05], real(sr), 0.6)
     t = t + 60.0 / 52.0
  end do
  call make_loop(x, n, real(sr), 0.8, y); call normalise(y, 0.7)
  call write_wav(trim(od) // '/amb_null.wav', y, sr); deallocate (x, y)

  ! sfx (22.05 kHz)
  sr = 22050
  ! footstep: a heel on a floor: noise burst + low modal thump
  allocate (x(int(0.35 * sr))); x = 0
  do i = 1, size(x)
     t = real(i) / sr
     x(i) = noise() * exp(-t / 0.018)
  end do
  call biquad_run(x, 'lp', 1400.0, 0.8, real(sr))
  call modal_add(x, 0.0, 92.0, [1.0, 2.3], [1.0, 0.4], [0.05, 0.02], real(sr), 0.9)
  call normalise(x, 0.7)
  call fade_tail(x, real(sr), 0.3)
  call write_wav(trim(od) // '/sfx_step.wav', x, sr); deallocate (x)

  ! link: plucked strings sliding up
  allocate (x(int(2.6 * sr))); x = 0
  do k = 0, 9
     call pluck_add(x, k * 0.055, 220.0 * 2.0**(k * 4.0 / 12.0), real(sr), 0.22, 0.996)
  end do
  call reverb(x, real(sr), 2.0, 0.5)
  call normalise(x, 0.75)
  call fade_tail(x, real(sr), 0.3)
  call write_wav(trim(od) // '/sfx_link.wav', x, sr); deallocate (x)

  ! reality check: tick ... tock
  allocate (x(int(1.2 * sr))); x = 0
  call modal_add(x, 0.02, 2600.0, bar_r, bar_a, bar_d * 0.12, real(sr), 0.5)
  call modal_add(x, 0.55, 2100.0, bar_r, bar_a, bar_d * 0.12, real(sr), 0.5)
  call normalise(x, 0.6)
  call write_wav(trim(od) // '/sfx_check.wav', x, sr); deallocate (x)

  ! breath: in through the nose, out through the mouth
  allocate (x(int(2.8 * sr))); x = 0
  z1 = 0; z2 = 0
  do i = 1, size(x)
     t = real(i) / sr
     if (t < 1.2) then
        e = sin(PI * t / 1.2)**2; f = 900.0 + 500.0 * t
     else if (t > 1.45) then
        e = 0.8 * sin(PI * (t - 1.45) / 1.35)**2; f = 700.0 - 200.0 * (t - 1.45)
     else
        e = 0; f = 800.0
     end if
     x(i) = e * bp_step(noise(), f, 1.2, real(sr), z1, z2)
  end do
  call normalise(x, 0.55)
  call write_wav(trim(od) // '/sfx_breath.wav', x, sr); deallocate (x)

  ! sfx_driver: reversed swell
  allocate (x(int(2.2 * sr)), y(int(2.2 * sr))); x = 0
  do k = 1, 5
     call modal_add(x, 0.0, 87.0 * (1.0 + 0.013 * k), bell_r, bell_a, bell_d, real(sr), 0.2)
  end do
  do i = 1, size(x)
     y(i) = x(size(x) - i + 1)
  end do
  call reverb(y, real(sr), 1.8, 0.3)
  call normalise(y, 0.8)
  call fade_tail(y, real(sr), 0.3)
  call write_wav(trim(od) // '/sfx_grey.wav', y, sr); deallocate (x, y)

  ! stairwell chimes: right (fifth) and wrong (minor second)
  allocate (x(int(2.4 * sr))); x = 0
  call modal_add(x, 0.0, 659.3, bell_r, bell_a, bell_d * 0.6, real(sr), 0.4)
  call modal_add(x, 0.42, 987.8, bell_r, bell_a, bell_d * 0.6, real(sr), 0.4)
  call reverb(x, real(sr), 1.5, 0.35); call normalise(x, 0.6)
  call fade_tail(x, real(sr), 0.3)
  call write_wav(trim(od) // '/sfx_ok.wav', x, sr); deallocate (x)
  allocate (x(int(2.0 * sr))); x = 0
  call modal_add(x, 0.0, 659.3, bell_r, bell_a, bell_d * 0.3, real(sr), 0.4)
  call modal_add(x, 0.18, 698.5, bell_r, bell_a, bell_d * 0.3, real(sr), 0.4)
  call reverb(x, real(sr), 1.5, 0.35); call normalise(x, 0.6)
  call fade_tail(x, real(sr), 0.3)
  call write_wav(trim(od) // '/sfx_bad.wav', x, sr); deallocate (x)

  ! waking: plucked major chord
  allocate (x(int(3.0 * sr))); x = 0
  call pluck_add(x, 0.00, 261.6, real(sr), 0.3, 0.998)
  call pluck_add(x, 0.09, 329.6, real(sr), 0.3, 0.998)
  call pluck_add(x, 0.18, 392.0, real(sr), 0.3, 0.998)
  call pluck_add(x, 0.30, 523.3, real(sr), 0.25, 0.998)
  call reverb(x, real(sr), 1.6, 0.4); call normalise(x, 0.6)
  call fade_tail(x, real(sr), 0.3)
  call write_wav(trim(od) // '/sfx_wake.wav', x, sr); deallocate (x)

  ! falling: wind rising in pitch
  allocate (x(int(2.4 * sr))); x = 0
  z1 = 0; z2 = 0
  do i = 1, size(x)
     t = real(i) / sr
     x(i) = bp_step(noise(), 200.0 + 2400.0 * (t / 2.4)**2, 4.0, real(sr), z1, z2) * min(1.0, t * 3) * (1 - t / 2.4)
  end do
  call normalise(x, 0.7)
  call write_wav(trim(od) // '/sfx_fall.wav', x, sr); deallocate (x)

  ! turning: cloth noise
  allocate (x(int(0.4 * sr))); x = 0
  do i = 1, size(x)
     t = real(i) / sr
     x(i) = noise() * sin(PI * t / 0.4)**2
  end do
  call biquad_run(x, 'bp', 2400.0, 0.8, real(sr))
  call normalise(x, 0.35)
  call write_wav(trim(od) // '/sfx_turn.wav', x, sr); deallocate (x)
end program dreamsynth
