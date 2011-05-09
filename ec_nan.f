c****************************************************************
      module ec_nan
      implicit none
!       real,parameter::nan=-3.3E30
      real,parameter::nan=z'7f800001'
      real,parameter::plus_inf=z'7f800000'
      real,parameter::minus_inf=z'ff800000'
!       real,parameter::plus_nanq=z'7fc00000'
!       real,parameter::minus_nanq=z'ffc00000'

      contains
c----------------------------------------------------------------------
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
c----------------------------------------------------------------------
      logical function notnan(value)
      real value
      logical resnan
      if (value.eq.nan) then
        resnan=.false.
      else
        resnan=.true.
      endif
      notnan=resnan
      end function
c----------------------------------------------------------------------
      integer function numnan(values)
      real values(:)
      integer i,l,n
      l=size(values)
      n=0
      do i=1,l
        if (values(i).eq.nan) n=n+1
      enddo
      numnan=n
      end function
c----------------------------------------------------------------------
      integer function numnotnan(values)
      real values(:)
      integer i,l,n
      l=size(values)
      n=0
      do i=1,l
        if (values(i).ne.nan) n=n+1
      enddo
      numnotnan=n
      end function
c----------------------------------------------------------------------
      real function mean_nan(values)
      real values(:),summ,res
      integer i,l,n
      l=size(values)
      n=0
      summ=0.
      do i=1,l
        if (values(i).ne.nan) then
          summ=summ+values(i)
          n=n+1
        endif
      enddo
      if (n.gt.1) then
        res=summ/real(n)
      else
        res=nan
      endif
      mean_nan=res
      end function
c----------------------------------------------------------------------
      real function stdv_nan(values)
      real values(:),res
      double precision x,x2
      integer i,l,n
      l=size(values)
      n=0
      x=dble(0.);x2=dble(0.)
      do i=1,l
        if (values(i).ne.nan) then
          x =x +dble(values(i))
          x2=x2+dble(values(i))**2
          n=n+1
        endif
      enddo
      if (n.gt.2) then
        res=sqrt(x2/dble(n-1)-(x**2)/(dble(n)*dble(n-1)))
      else
        res=nan
      endif
      stdv_nan=res
      end function
c----------------------------------------------------------------------
      end module ec_nan
c**********************************************************************
