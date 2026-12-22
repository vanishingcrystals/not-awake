! Music. Every piece uses the eight notes of the title theme: D F E A | C Bb A D
!
!   mus_drift   Undertow     pad (baths, garden)
!   mus_glass   Glasshouse   bells, D lydian (Green Hill, Causeway)
!   mus_hollow  Low Tide     half speed over a drone (shed, city, after 4:30)
!   mus_lull    Music Box    (front rooms, sandpit)
!   mus_end     Morning      piano, last chord major (ending, not looped)
!
! Mono, 11025 Hz.
! gfortran -O2 dsp.f90 musicsynth.f90 -o musicsynth ; ./musicsynth <outdir>
program musicsynth
  use dsp
  implicit none
  character(len=400) :: od
  real, allocatable :: x(:), y(:)
  integer :: i, k, n, j
  integer, parameter :: sr = 11025
  real :: t, f, s, e, z1, z2
  ! the motif, as MIDI notes, and its four chords (root first)
  integer :: motif(8) = [62, 65, 64, 57, 60, 58, 57, 62]
  integer :: chords(5, 4)
  real :: plate_r(6) = [1.0, 1.71, 2.53, 3.91, 5.3, 6.81]
  real :: plate_a(6) = [1.0, 0.8, 0.6, 0.45, 0.3, 0.2]
  real :: plate_d(6) = [2.6, 2.0, 1.5, 1.1, 0.8, 0.5]
  real :: glass_r(4) = [1.0, 2.0, 3.01, 4.03]
  real :: glass_a(4) = [1.0, 0.25, 0.1, 0.05]
  real :: glass_d(4) = [4.0, 2.5, 1.2, 0.8]
  real :: box_r(3) = [1.0, 3.9, 9.6]
  real :: box_a(3) = [1.0, 0.35, 0.12]
  real :: box_d(3) = [1.1, 0.35, 0.12]
  integer :: lyd(7) = [62, 64, 66, 68, 69, 71, 73]          ! D lydian, for the glass
  integer :: gpad(3) = [50, 57, 64], endlo(4) = [38, 50, 54, 57], endhi(4) = [50, 54, 57, 62]
  real :: gstep(4) = [0.75, 0.375, 1.125, 0.75]
  call get_command_argument(1, od)
  if (len_trim(od) == 0) od = '.'
  ! Dm9, Bbmaj7, Gm9, A7sus4: the harmony the motif implies
  chords = reshape([50, 53, 57, 60, 64,   46, 50, 53, 57, 62,   43, 46, 50, 53, 57,   45, 50, 52, 55, 57], [5, 4])

  ! Undertow
  n = 32 * sr
  allocate (x(n + 4 * sr)); x = 0
  do k = 0, 4                                 ! five chords so the loop overlaps cleanly
     j = mod(k, 4) + 1
     do i = 1, 5
        call pad(x, k * 8.0 - 2.0, 12.0, midi(chords(i, j)) * merge(2.0, 1.0, i > 2), 0.05)
     end do
  end do
  t = 3.0
  do while (t < 35.0)                         ! glass harmonics: a motif note, two octaves up
     f = midi(motif(1 + mod(int(t), 8))) * 2.0
     call modal_add(x, t, f, glass_r, glass_a, glass_d, real(sr), 0.035)
     t = t + 5.0 + 3.0 * frand()
  end do
  do k = 0, 3                                 ! a breath of noise swelling into each change
     z1 = 0; z2 = 0
     do i = int((k * 8.0 + 5.0) * sr), int((k * 8.0 + 8.0) * sr)
        s = (real(i) / sr - (k * 8.0 + 5.0)) / 3.0
        x(i) = x(i) + 0.08 * s**2 * bp_step(noise(), 600.0 + 900.0 * s, 3.0, real(sr), z1, z2)
     end do
  end do
  call reverb(x, real(sr), 3.0, 0.62)
  call make_loop(x, n, real(sr), 3.0, y); call normalise(y, 0.5)
  call write_wav(trim(od) // '/mus_drift.wav', y, sr); deallocate (x, y)

  ! Glasshouse
  n = 24 * sr
  allocate (x(n + 4 * sr)); x = 0
  do i = 1, 3
     call pad(x, -2.0, 30.0, midi(gpad(i)) , 0.045)
  end do
  t = 0.5; k = 0
  do while (t < 27.0)
     k = k + 1
     ! every fourth bell is a note of the motif, raised into the brighter mode
     if (mod(k, 4) == 0) then
        f = midi(motif(1 + mod(k / 4, 8)) + 12)
     else
        f = midi(lyd(1 + int(7 * frand())) + 12)
     end if
     call modal_add(x, t, f, glass_r, glass_a, glass_d * 0.8, real(sr), 0.06)
     t = t + gstep(1 + mod(k, 4))
  end do
  call reverb(x, real(sr), 2.4, 0.55)
  call make_loop(x, n, real(sr), 3.0, y); call normalise(y, 0.45)
  call write_wav(trim(od) // '/mus_glass.wav', y, sr); deallocate (x, y)

  ! Low Tide
  n = 32 * sr
  allocate (x(n + 4 * sr)); x = 0
  do i = 1, size(x)                           ! D and E-flat a long way down, beating
     t = real(i) / sr
     x(i) = 0.14 * (sin(2 * PI * 36.7 * t) + 0.7 * sin(2 * PI * 38.9 * t) &
            + 0.4 * sin(2 * PI * 73.6 * t + 0.5 * sin(2 * PI * 0.1 * t)))
  end do
  do k = 1, 8                                 ! the motif at half speed, very far away
     t = 1.0 + (k - 1) * 3.6 + 0.3 * frand()
     call piano(x, t, midi(motif(k)) * 2.0**(-0.15 / 12.0), 0.10)
  end do
  t = 2.0
  do while (t < 35.0)                         ! something metal, in another building
     call modal_add(x, t, 70.0 + 30.0 * frand(), plate_r, plate_a, plate_d * 1.4, real(sr), 0.06)
     t = t + 6.0 + 6.0 * frand()
  end do
  z1 = 0; z2 = 0
  do i = 1, size(x)                           ! breathing
     t = real(i) / sr
     e = max(0.0, sin(2 * PI * t / 5.3))**3
     x(i) = x(i) + 0.15 * e * bp_step(noise(), 480.0, 4.0, real(sr), z1, z2)
  end do
  call biquad_run(x, 'lp', 1400.0, 0.7, real(sr))
  call reverb(x, real(sr), 3.0, 0.6)
  call make_loop(x, n, real(sr), 3.0, y); call normalise(y, 0.5)
  call write_wav(trim(od) // '/mus_hollow.wav', y, sr); deallocate (x, y)

  ! Music Box
  n = 24 * sr
  allocate (x(n + 3 * sr)); x = 0
  do j = 0, 1
     do k = 1, 8
        t = j * 12.0 + (k - 1) * 1.5 + 0.4
        if (k == 6) t = t + 0.18                     ! the comb sticks on the same tooth every time
        call modal_add(x, t, midi(motif(k) + 12), box_r, box_a, box_d, real(sr), 0.22)
        if (mod(k, 2) == 1) call modal_add(x, t, midi(motif(k) - 12 + 12 * j), box_r, box_a, box_d, real(sr), 0.08)
     end do
  end do
  do i = 1, size(x)                                  ! the spring, and dust on the record of it
     t = real(i) / sr
     x(i) = x(i) + 0.006 * noise()
     if (frand() < 0.0008) x(i) = x(i) + 0.15 * noise()
  end do
  call reverb(x, real(sr), 1.2, 0.3)
  call make_loop(x, n, real(sr), 2.0, y); call normalise(y, 0.45)
  call write_wav(trim(od) // '/mus_lull.wav', y, sr); deallocate (x, y)

  ! Morning
  n = 44 * sr
  allocate (x(n)); x = 0
  do k = 1, 8
     t = 2.0 + (k - 1) * 1.6
     call piano(x, t, midi(motif(k)), 0.3)
  end do
  call pad(x, 1.0, 14.0, midi(50), 0.03)
  do k = 1, 8                                        ! the answer: the same notes, F sharp this time
     t = 16.0 + (k - 1) * 1.8
     j = motif(k)
     if (j == 65) j = 66
     if (j == 60) j = 61
     call piano(x, t, midi(j), 0.28)
  end do
  do i = 1, 4                                        ! and D major under the last note
     call piano(x, 30.4, midi(endlo(i)), 0.22)
     call pad(x, 29.0, 14.0, midi(endhi(i)), 0.035)
  end do
  call reverb(x, real(sr), 2.2, 0.45)
  call fade_tail(x, real(sr), 4.0); call normalise(x, 0.6)
  call write_wav(trim(od) // '/mus_end.wav', x, sr); deallocate (x)

contains

  real function midi(m)
    integer, intent(in) :: m
    midi = 440.0 * 2.0**((m - 69) / 12.0)
  end function

  ! a pad voice: three detuned sines and a soft saw, raised-cosine swell in and out
  subroutine pad(x, t0, dur, f, gain)
    real, intent(inout) :: x(:)
    real, intent(in) :: t0, dur, f, gain
    integer :: i, i0, i1
    real :: tt, env, ph
    i0 = max(1, int(t0 * sr) + 1); i1 = min(size(x), int((t0 + dur) * sr))
    do i = i0, i1
       tt = real(i) / sr - t0
       env = sin(PI * tt / dur)**2
       ph = f * tt
       x(i) = x(i) + gain * env * (sin(2 * PI * ph) + 0.7 * sin(2 * PI * ph * 1.003) + 0.7 * sin(2 * PI * ph * 0.997) &
                                   + 0.15 * (2.0 * (ph - floor(ph)) - 1.0))
    end do
  end subroutine

  subroutine piano(x, t0, f, gain)
    real, intent(inout) :: x(:)
    real, intent(in) :: t0, f, gain
    real :: r(7), a(7), d(7)
    integer :: i, k, n0
    do k = 1, 7
       r(k) = k * sqrt(1.0 + 0.0004 * k * k)
       a(k) = 1.0 / k**1.3
       d(k) = 3.2 / (1.0 + 0.45 * (k - 1)) * (220.0 / f)**0.3
    end do
    call modal_add(x, t0, f, r, a, d, real(sr), gain)
    n0 = int(t0 * sr) + 1
    do i = n0, min(size(x), n0 + int(0.03 * sr))
       x(i) = x(i) + gain * 0.3 * noise() * exp(-real(i - n0) / sr * 200.0)
    end do
  end subroutine
end program musicsynth
