!****************************************************************

! Code converted using TO_F90 by Alan Miller
! Date: 2016-03-22  Time: 17:18:25

module ec_nan
IMPLICIT NONE
!REAL, PARAMETER::nan=-3.3E30
REAL, PARAMETER::nan=z'7f800001'
REAL, PARAMETER::plus_inf=z'7f800000'
REAL, PARAMETER::minus_inf=z'ff800000'
!REAL, PARAMETER::plus_nanq=z'7fc00000'
!REAL, PARAMETER::minus_nanq=z'ffc00000'

contains
!----------------------------------------------------------------------
!       logical function isnan(value)
!       real value
!       logical resnan
!       if (value.eq.nan) then
!         resnan=.true.
!       else
!         resnan=.false.
!       endif
!       isnan=resnan
!       end function
!----------------------------------------------------------------------

LOGICAL FUNCTION notnan(value)
REAL :: value
LOGICAL :: resnan
resnan=.NOT.isnan(value)
notnan=resnan
END FUNCTION
!----------------------------------------------------------------------
INTEGER FUNCTION numnan(values)
REAL :: values(:)
INTEGER :: i,l,n
l=size(values)
n=0
DO i=1,l
  IF (isnan(values(i))) n=n+1
END DO
numnan=n
END FUNCTION
!----------------------------------------------------------------------
INTEGER FUNCTION numnotnan(values)
REAL :: values(:)
INTEGER :: i,l,n
l=size(values)
n=0
DO i=1,l
  IF (notnan(values(i))) n=n+1
END DO
numnotnan=n
END FUNCTION
!----------------------------------------------------------------------
REAL FUNCTION mean_nan(values)
REAL :: values(:),summ,res
INTEGER :: i,l,n
l=size(values)
n=0
summ=0.
DO i=1,l
  IF (notnan(values(i))) THEN
    summ=summ+values(i)
    n=n+1
  END IF
END DO
IF (n > 1) THEN
  res=summ/REAL(n)
ELSE
  res=nan
END IF
mean_nan=res
END FUNCTION
!----------------------------------------------------------------------
REAL FUNCTION stdv_nan(values)
REAL :: values(:),res
DOUBLE PRECISION :: x,x2
INTEGER :: i,l,n
l=size(values)
n=0
x=DBLE(0.);x2=DBLE(0.)
DO i=1,l
  IF (notnan(values(i))) THEN
    x =x +DBLE(values(i))
    x2=x2+DBLE(values(i))**2
    n=n+1
  END IF
END DO
IF (n > 2) THEN
  res=REAL(SQRT(x2/DBLE(n-1)-(x**2)/(DBLE(n)*DBLE(n-1))))
ELSE
  res=nan
END IF
stdv_nan=res
END FUNCTION
!----------------------------------------------------------------------
END module ec_nan
!**********************************************************************
