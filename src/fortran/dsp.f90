! Shared DSP routines: noise, biquads, modal and plucked-string synthesis, reverb, WAV output.
module dsp
  implicit none
  real, parameter :: PI = 3.14159265358979
  integer(kind=8) :: rng_state = 88172645463325252_8
contains
  ! xorshift64: deterministic so every build produces identical audio
  real function frand()
    rng_state = ieor(rng_state, ishft(rng_state, 13))
    rng_state = ieor(rng_state, ishft(rng_state, -7))
    rng_state = ieor(rng_state, ishft(rng_state, 17))
    frand = real(iand(rng_state, 16777215_8)) / 16777215.0
  end function
  real function noise()
    noise = 2.0 * frand() - 1.0
  end function

  ! RBJ cookbook biquad, transposed direct form II
  subroutine biquad_design(kind, f0, q, sr, b, a)
    character(len=*), intent(in) :: kind
    real, intent(in) :: f0, q, sr
    real, intent(out) :: b(3), a(3)
    real :: w, al, cw
    w = 2.0 * PI * f0 / sr; al = sin(w) / (2.0 * q); cw = cos(w)
    select case (kind)
    case ('lp')
       b = [(1 - cw) / 2, 1 - cw, (1 - cw) / 2]; a = [1 + al, -2 * cw, 1 - al]
    case ('hp')
       b = [(1 + cw) / 2, -(1 + cw), (1 + cw) / 2]; a = [1 + al, -2 * cw, 1 - al]
    case default   ! band-pass, constant 0 dB peak
       b = [al, 0.0, -al]; a = [1 + al, -2 * cw, 1 - al]
    end select
    b = b / a(1); a = a / a(1)
  end subroutine

  subroutine biquad_run(x, kind, f0, q, sr)
    real, intent(inout) :: x(:)
    character(len=*), intent(in) :: kind
    real, intent(in) :: f0, q, sr
    real :: b(3), a(3), z1, z2, y
    integer :: i
    call biquad_design(kind, f0, q, sr, b, a)
    z1 = 0; z2 = 0
    do i = 1, size(x)
       y = b(1) * x(i) + z1
       z1 = b(2) * x(i) - a(2) * y + z2
       z2 = b(3) * x(i) - a(3) * y
       x(i) = y
    end do
  end subroutine

  ! time-varying band-pass (one sample at a time), state carried by caller
  real function bp_step(xin, f0, q, sr, z1, z2)
    real, intent(in) :: xin, f0, q, sr
    real, intent(inout) :: z1, z2
    real :: b(3), a(3), y
    call biquad_design('bp', f0, q, sr, b, a)
    y = b(1) * xin + z1
    z1 = b(2) * xin - a(2) * y + z2
    z2 = b(3) * xin - a(3) * y
    bp_step = y
  end function

  ! modal synthesis: a struck object is a sum of exponentially decaying partials
  subroutine modal_add(x, t0, f, ratios, amps, decays, sr, gain)
    real, intent(inout) :: x(:)
    real, intent(in) :: t0, f, ratios(:), amps(:), decays(:), sr, gain
    integer :: i, k, n0
    real :: t
    n0 = int(t0 * sr) + 1
    do i = n0, size(x)
       t = real(i - n0) / sr
       if (t > 8.0) exit
       do k = 1, size(ratios)
          if (f * ratios(k) < sr * 0.45) x(i) = x(i) + gain * amps(k) * exp(-t / decays(k)) * sin(2 * PI * f * ratios(k) * t)
       end do
    end do
  end subroutine

  ! Karplus-Strong plucked string, with a fractional-delay-free damping filter
  subroutine pluck_add(x, t0, f, sr, gain, damp)
    real, intent(inout) :: x(:)
    real, intent(in) :: t0, f, sr, gain, damp
    real, allocatable :: line(:)
    integer :: n, i, p, n0, j
    real :: prev
    n = max(2, nint(sr / f))
    allocate (line(n))
    do i = 1, n
       line(i) = noise()
    end do
    n0 = int(t0 * sr) + 1; p = 1; prev = 0
    do i = n0, min(size(x), n0 + int(4.0 * sr))
       x(i) = x(i) + gain * line(p)
       j = mod(p, n) + 1
       line(p) = damp * 0.5 * (line(p) + line(j))
       p = j
    end do
    deallocate (line)
  end subroutine

  ! Schroeder reverb: 4 parallel combs into 2 series allpasses, mixed wet/dry
  subroutine reverb(x, sr, room, wet)
    real, intent(inout) :: x(:)
    real, intent(in) :: sr, room, wet
    integer, parameter :: NC = 4
    real :: cdel(NC) = [0.0297, 0.0371, 0.0411, 0.0437], adel(2) = [0.005, 0.0017]
    real, allocatable :: y(:), c(:,:), ap(:,:)
    integer :: lens(NC), alen(2), ptr(NC), aptr(2), i, k, nmax
    real :: s, v, g
    nmax = int(0.05 * sr * room) + 2
    allocate (y(size(x)), c(nmax, NC), ap(nmax, 2))
    c = 0; ap = 0; ptr = 1; aptr = 1
    do k = 1, NC
       lens(k) = int(cdel(k) * sr * room)
    end do
    do k = 1, 2
       alen(k) = max(2, int(adel(k) * sr * room))
    end do
    g = 0.84
    do i = 1, size(x)
       s = 0
       do k = 1, NC
          v = c(ptr(k), k)
          c(ptr(k), k) = x(i) + g * v
          ptr(k) = mod(ptr(k), lens(k)) + 1
          s = s + v
       end do
       s = s / NC
       do k = 1, 2
          v = ap(aptr(k), k)
          ap(aptr(k), k) = s + 0.5 * v
          s = v - 0.5 * ap(aptr(k), k)
          aptr(k) = mod(aptr(k), alen(k)) + 1
       end do
       y(i) = (1 - wet) * x(i) + wet * s
    end do
    x = y
  end subroutine

  ! crossfade the last `fade` seconds into the start so the buffer loops
  subroutine make_loop(x, n, sr, fade, out)
    real, intent(in) :: x(:), sr, fade
    integer, intent(in) :: n
    real, allocatable, intent(out) :: out(:)
    integer :: nf, i
    real :: w
    nf = int(fade * sr)
    allocate (out(n))
    out = x(1:n)
    do i = 1, nf
       w = real(i - 1) / real(nf)
       out(i) = x(i) * sqrt(w) + x(n + i) * sqrt(1 - w)
    end do
  end subroutine

  ! raised-cosine fade over the last `secs`
  subroutine fade_tail(x, sr, secs)
    real, intent(inout) :: x(:)
    real, intent(in) :: sr, secs
    integer :: i, nf, n
    n = size(x); nf = min(n, int(secs * sr))
    do i = 1, nf
       x(n - nf + i) = x(n - nf + i) * 0.5 * (1 + cos(PI * real(i) / real(nf)))
    end do
  end subroutine

  subroutine normalise(x, peak)
    real, intent(inout) :: x(:)
    real, intent(in) :: peak
    real :: m
    m = maxval(abs(x))
    if (m > 0) x = x * (peak / m)
  end subroutine

  subroutine write_wav(fname, x, sr)
    character(len=*), intent(in) :: fname
    real, intent(in) :: x(:)
    integer, intent(in) :: sr
    integer :: u, i, n
    integer(kind=2), allocatable :: pcm(:)
    n = size(x)
    allocate (pcm(n))
    do i = 1, n
       pcm(i) = int(max(-32767.0, min(32767.0, x(i) * 32767.0)), 2)
    end do
    open (newunit=u, file=fname, access='stream', form='unformatted', status='replace')
    write (u) 'RIFF', int(36 + 2 * n, 4), 'WAVE', 'fmt ', int(16, 4), int(1, 2), int(1, 2), &
              int(sr, 4), int(sr * 2, 4), int(2, 2), int(16, 2), 'data', int(2 * n, 4)
    write (u) pcm
    close (u)
    print '(A,A,I8,A)', '  ', trim(fname), n, ' samples'
  end subroutine
end module dsp
