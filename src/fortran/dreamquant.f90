! Reduces a render to a fixed palette with 4x4 ordered dither.
!
! Input is a binary PPM. Output is one byte per pixel: 48..103 for the ramp
! palette (palette.txt), 104..207 for a place's own palette, 255 transparent.
! Nearest colour is found in OKLab.
!
! dreamquant in.ppm palette.txt out.idx out_preview.ppm [ramps] [strength] [alpha.pgm]
!   ramps      digits of the ramps allowed, e.g. 0126, or all
!   strength   dither amplitude, 0 = off
!   alpha.pgm  values < 128 become 255
program dreamquant
  implicit none
  integer, parameter :: NMAX = 256
  integer :: npal, base
  character(len=512) :: fin, fpal, fout, fprev, framps, fstr, falpha
  integer :: w, h, maxv, i, j, k, best, nargs, ios, aw, ah, amax
  real    :: pal_rgb(3, NMAX), pal_lab(3, NMAX), strength
  logical :: allowed(NMAX), use_alpha
  integer(kind=1), allocatable :: img(:), alpha(:), outidx(:), prev(:)
  real :: r, g, b, lab(3), off
  integer :: bayer(0:3, 0:3)
  data bayer / 0, 12, 3, 15,   8, 4, 11, 7,   2, 14, 1, 13,   10, 6, 9, 5 /

  nargs = command_argument_count()
  if (nargs < 4) then
     print *, 'usage: dreamquant in.ppm palette.txt out.idx preview.ppm [ramps] [strength] [alpha.pgm]'
     stop 1
  end if
  call get_command_argument(1, fin)
  call get_command_argument(2, fpal)
  call get_command_argument(3, fout)
  call get_command_argument(4, fprev)
  framps = 'all'; strength = 26.0; use_alpha = .false.; base = 48
  if (index(fpal, 'ramps') == 0 .and. index(fpal, 'palette.txt') == 0) base = 104
  if (nargs >= 5) call get_command_argument(5, framps)
  if (nargs >= 6) then
     call get_command_argument(6, fstr); read (fstr, *) strength
  end if
  if (nargs >= 7) then
     call get_command_argument(7, falpha); use_alpha = .true.
  end if

  ! palette
  open (10, file=trim(fpal), status='old', action='read')
  npal = 0
  do k = 1, NMAX
     read (10, *, iostat=ios) pal_rgb(1, k), pal_rgb(2, k), pal_rgb(3, k)
     if (ios /= 0) exit
     npal = k
     call rgb2oklab(pal_rgb(1, k), pal_rgb(2, k), pal_rgb(3, k), pal_lab(:, k))
  end do
  close (10)
  allowed = .true.
  if (trim(framps) /= 'all') then
     allowed = .false.
     do i = 1, len_trim(framps)
        j = ichar(framps(i:i)) - ichar('0')
        if (j >= 0 .and. j <= 6) allowed(j*8 + 1 : j*8 + 8) = .true.
     end do
  end if

  ! image
  call read_pnm(trim(fin), 6, w, h, maxv, img)
  if (use_alpha) then
     call read_pnm(trim(falpha), 5, aw, ah, amax, alpha)
     if (aw /= w .or. ah /= h) then
        print *, 'alpha size mismatch'; stop 2
     end if
  end if
  allocate (outidx(w*h), prev(3*w*h))

  do j = 0, h - 1
     do i = 0, w - 1
        k = j*w + i
        if (use_alpha) then
           if (ubyte(alpha(k + 1)) < 128) then
              outidx(k + 1) = int(-1, 1)           ! 255 as signed byte
              prev(3*k + 1) = 0; prev(3*k + 2) = 0; prev(3*k + 3) = 0
              cycle
           end if
        end if
        off = (real(bayer(mod(i, 4), mod(j, 4))) / 16.0 - 0.46875) * strength
        r = min(255.0, max(0.0, real(ubyte(img(3*k + 1))) * 255.0 / maxv + off))
        g = min(255.0, max(0.0, real(ubyte(img(3*k + 2))) * 255.0 / maxv + off))
        b = min(255.0, max(0.0, real(ubyte(img(3*k + 3))) * 255.0 / maxv + off))
        call rgb2oklab(r, g, b, lab)
        call nearest(lab, best)
        outidx(k + 1) = sbyte(best - 1 + base)
        prev(3*k + 1) = sbyte(nint(pal_rgb(1, best)))
        prev(3*k + 2) = sbyte(nint(pal_rgb(2, best)))
        prev(3*k + 3) = sbyte(nint(pal_rgb(3, best)))
     end do
  end do

  open (20, file=trim(fout), access='stream', form='unformatted', status='replace')
  write (20) outidx
  close (20)
  call write_ppm(trim(fprev), w, h, prev)

contains

  integer function ubyte(x)
    integer(kind=1), intent(in) :: x
    ubyte = iand(int(x), 255)
  end function

  integer(kind=1) function sbyte(v)
    integer, intent(in) :: v
    integer :: t
    t = max(0, min(255, v))
    if (t > 127) t = t - 256
    sbyte = int(t, 1)
  end function

  subroutine nearest(lab, best)
    real, intent(in) :: lab(3)
    integer, intent(out) :: best
    integer :: q
    real :: dd, db
    db = huge(1.0); best = 1
    do q = 1, npal
       if (.not. allowed(q)) cycle
       ! OKLab distance; lightness weighted up a little so dark ramps stay separate
       dd = 1.35*(lab(1) - pal_lab(1, q))**2 + (lab(2) - pal_lab(2, q))**2 + (lab(3) - pal_lab(3, q))**2
       if (dd < db) then
          db = dd; best = q
       end if
    end do
  end subroutine

  real function lin(c)
    real, intent(in) :: c
    real :: x
    x = c / 255.0
    if (x <= 0.04045) then
       lin = x / 12.92
    else
       lin = ((x + 0.055) / 1.055)**2.4
    end if
  end function

  subroutine rgb2oklab(r, g, b, lab)
    real, intent(in) :: r, g, b
    real, intent(out) :: lab(3)
    real :: lr, lg, lb, l, m, s
    lr = lin(r); lg = lin(g); lb = lin(b)
    l = 0.4122214708*lr + 0.5363325363*lg + 0.0514459929*lb
    m = 0.2119034982*lr + 0.6806995451*lg + 0.1073969566*lb
    s = 0.0883024619*lr + 0.2817188376*lg + 0.6299787005*lb
    l = sign(abs(l)**(1.0/3.0), l); m = sign(abs(m)**(1.0/3.0), m); s = sign(abs(s)**(1.0/3.0), s)
    lab(1) = 0.2104542553*l + 0.7936177850*m - 0.0040720468*s
    lab(2) = 1.9779984951*l - 2.4285922050*m + 0.4505937099*s
    lab(3) = 0.0259040371*l + 0.7827717662*m - 0.8086757660*s
  end subroutine

  ! Minimal binary PNM reader (P5 / P6, maxval < 256, comments allowed)
  subroutine read_pnm(fname, kind, w, h, maxv, buf)
    character(len=*), intent(in) :: fname
    integer, intent(in) :: kind
    integer, intent(out) :: w, h, maxv
    integer(kind=1), allocatable, intent(out) :: buf(:)
    integer :: u, pos, fsize, vals(3), nv, chans
    integer(kind=1), allocatable :: raw(:)
    character :: c
    open (newunit=u, file=fname, access='stream', form='unformatted', status='old', iostat=ios)
    if (ios /= 0) then
       print *, 'cannot open ', fname; stop 3
    end if
    inquire (unit=u, size=fsize)
    allocate (raw(fsize))
    read (u) raw
    close (u)
    if (achar(raw(1)) /= 'P' .or. ichar(achar(raw(2))) - ichar('0') /= kind) then
       print *, 'not a P', kind, ' file: ', fname; stop 4
    end if
    pos = 3; nv = 0
    do while (nv < 3)
       c = achar(ubyte(raw(pos)))
       if (c == '#') then
          do while (achar(ubyte(raw(pos))) /= achar(10)); pos = pos + 1; end do
       else if (c >= '0' .and. c <= '9') then
          nv = nv + 1; vals(nv) = 0
          do while (achar(ubyte(raw(pos))) >= '0' .and. achar(ubyte(raw(pos))) <= '9')
             vals(nv) = vals(nv)*10 + (ubyte(raw(pos)) - ichar('0')); pos = pos + 1
          end do
          cycle
       end if
       pos = pos + 1
    end do
    pos = pos + 1                          ! single whitespace after maxval
    w = vals(1); h = vals(2); maxv = vals(3)
    if (maxv > 255) then
       print *, "16-bit PNM not supported (use -depth 8): ", fname; stop 5
    end if
    chans = merge(3, 1, kind == 6)
    allocate (buf(w*h*chans))
    buf = raw(pos : pos + w*h*chans - 1)
  end subroutine

  subroutine write_ppm(fname, w, h, buf)
    character(len=*), intent(in) :: fname
    integer, intent(in) :: w, h
    integer(kind=1), intent(in) :: buf(:)
    integer :: u
    character(len=64) :: hdr
    write (hdr, '(A,I0,A,I0,A)') 'P6' // achar(10), w, ' ', h, achar(10) // '255' // achar(10)
    open (newunit=u, file=fname, access='stream', form='unformatted', status='replace')
    write (u) trim(hdr)
    write (u) buf
    close (u)
  end subroutine

end program dreamquant
