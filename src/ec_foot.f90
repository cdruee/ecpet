!**********************************************************************

! Code converted using TO_F90 by Alan Miller
! Date: 2016-03-22  Time: 17:18:19

module ec_foot
use ec_common, only: kappa
use nswc_routines

contains
!----------------------------------------------------------------------
! Footprint integration

SUBROUTINE int_phi(nsrc,xp,yp,np,dd,z,sigv,u,ust,lst,in,xmax)

IMPLICIT NONE
REAL, intent(in)::xp(:,:),yp(:,:),dd
INTEGER, intent(in)::np(:),nsrc
REAL, intent(in)::z,sigv,u,ust,lst
REAL, intent(out)::in(nsrc),xmax
REAL :: x,y,xr(nsrc,maxval(np(1:nsrc))),yr(nsrc,maxval(np(1:nsrc)))
REAL :: alpha,x0,y0,dx,phi,level

INTEGER :: verb=1
INTEGER :: i,j,l,m,ix,iy,is,ex,ey,nx,ny,nd
DOUBLE PRECISION :: id(nsrc),ic,vd
REAL, PARAMETER :: pi=3.141593,deg2rad=3.141593/180.
! rotate polygons
alpha=deg2rad*(-dd)
xr=0.
yr=0.
DO is=1,nsrc
  DO i=1,np(is)
    xr(is,i)= COS(alpha)*yp(is,i)+SIN(alpha)*xp(is,i)
    yr(is,i)=-SIN(alpha)*yp(is,i)+COS(alpha)*xp(is,i)
    IF (verb >= 5) WRITE(*,*) xr(is,i),yr(is,i),' rot'
  END DO
END DO
! call model to find out maximum position
CALL phi_km(0.,0.,z,sigv,u,ust,lst,phi,xmax)
IF (verb >= 4) WRITE(*,*) 'xmax',xmax
! intagrate over at most 99% of the footprint
level=0.99
! limit to 1000 integration intervals
nd=9999
! 1/6th of the xmax distance was the minimal step
! that alays reached 99% for the test dataset
dx=xmax*(1./6.)
IF (verb >= 5) WRITE(*,*) 'dx=',dx
ix=0
x0=0.
ex=nd
nx=ex-ix
! reset integrals
id=0.d0
ic=0.d0
DO i=1,nx
! laterally integrate only within +/- 3 sigma
  ey=ceiling(3.*REAL(i)*sigv/u)
! limit width to twice the lenght of the integration area
  ey=MIN(ex,ey)
  iy=-ey
  y0=dx*REAL(iy)+dx/2.
  ny=ey-iy
! verbosity removed for speed

!        if (verb.ge.5) then
! debug output always.
!          write(0,*) "row ",i,ny
!          call flush()
!        else if (verb.ge.4) then
! debug output at 1,2,3,...,10,20,30,...
!          if (mod(i,10**int(log10(float(i)))).eq.0) then
!            write(0,*) "row ",i,ny
!            call flush()
!          endif
!        endif

  DO j=1,ny
! calculate position
    x=x0+dx*FLOAT(i-1)
    y=y0+dx*FLOAT(j-1)
! call model everywhere to integrate complete footprint
    CALL phi_km(x,y,z,sigv,u,ust,lst,phi,xmax)
! verbosity removed for speed
!          if (verb.ge.5) then
!            write(*,*) i,j,x,y,"phi_km=",phi
!            call flush()
!          endif
    vd=DBLE(phi)*DBLE(dx**2)
! loop sources
    DO is=1,nsrc
      CALL locpt (x,y,xr(is,1:np(is)),yr(is,1:np(is)),np(is),l,m)
      IF (l >= 0) THEN
! integrate id inside polygon
        id(is)=id(is)+vd
! verbosity removed for speed
!              if (verb.ge.5) write(*,*) x,y,real(vd),' foot',real(id)
      ELSE
! verbosity removed for speed
!              if (verb.ge.5) write(*,*) x,y,'O.',' mask'
      END IF
    END DO
! integrate ic everywhere
    ic=ic+vd
  END DO
! exit loop if we are outside the polygon
! or ...% of the footprint have been integrated
  IF (x > maxval(xr).OR.ic >= level) EXIT
END DO
in=REAL(id)
IF (verb >= 5) THEN
  WRITE(*,*) i,ic,id
! verbosity removed for speed
!        call flush()
END IF
END SUBROUTINE int_phi

!----------------------------------------------------------------------
! Footprint Model by Korman & Meixner

SUBROUTINE phi_km(x,y,z,sigv,u,ust,lst,phi,xmax)
IMPLICIT NONE
REAL, intent(in)::x,y,z,sigv,u,ust,lst
REAL, intent(out)::phi,xmax
DOUBLE PRECISION :: phi_c,phi_m,kk,m,n,r,mu,ka,uu,xi,fxz,dy
DOUBLE PRECISION :: gamma,sigma
DOUBLE PRECISION, PARAMETER :: pi=3.141593
IF (lst >= 0.) THEN
  phi_c=1.+5.0*(z/lst)
  phi_m=1.+5.0*(z/lst)
ELSE
  phi_c=(1.-16.0*(z/lst))**(-1./2.)
  phi_m=(1.-16.0*(z/lst))**(-1./4.)
END IF
kk=kappa*ust*z/phi_c
m=(ust*phi_m)/(kappa)
IF (lst >= 0.) THEN
  n=1./(1.+5.0*(z/lst))
ELSE
  n=(1.-24.0*(z/lst))/(1.-16.0*(z/lst))
END IF
r=2.+m-n
mu=(1.+m)/r
ka=kk/(z**n)
uu=u/(z**m)
xi=uu*(z**r)/((r**2)*ka)
IF (x > 0) THEN
  gamma=EXP(DBLE(lngamma(REAL(mu))))
  fxz=(1./gamma)*((xi**mu)/(x**(1+mu)))*EXP(-xi/x)
  sigma=sigv*x/u
  dy=(1./(SQRT(2.*pi)*sigma))*EXP(-(y**2)/(2.*(sigma**2)))
ELSE
  fxz=0.
  dy=0.
END IF
phi=REAL(fxz*dy)
xmax=REAL(r*xi/(2.*r+1))
END SUBROUTINE
!----------------------------------------------------------------------
REAL FUNCTION lngamma(z)
IMPLICIT NONE
REAL, intent (in) :: z
INTEGER :: i
DOUBLE PRECISION :: bracket,fac,zz
DOUBLE PRECISION, PARAMETER :: coef(6)= (/76.18009172947146D0,  &
    -86.50532032941677D0, 24.01409824083091D0,  &
    -1.231739572450155D0, .1208650973866179D-2,  &
    -.5395239384953D-5/), sqrt2pi=  2.5066282746310005D0,  &
    y=        5.0D0
!     formula and coefficients are taken from the book
!     "Numerical recipes in Fortran 77"
zz=z-1.
fac=zz+y+0.5D0
bracket=1.000000000190015D0
DO i=1,6
  bracket=bracket+coef(i)/(zz+DBLE(i))
END DO
lngamma=REAL((zz+0.5D0)*LOG(fac)-fac+LOG(sqrt2pi*bracket))
END FUNCTION lngamma
!----------------------------------------------------------------------
END module ec_foot
